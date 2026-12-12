import http from 'node:http';
import { createHash, randomUUID, randomBytes, scryptSync, timingSafeEqual } from 'node:crypto';
import { readFileSync, writeFileSync, renameSync, mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const digest = value => createHash('sha256').update(value).digest('hex');
const MODES = new Set(['Series S','Series X']);
const PROFILES = new Set(['Cinema','Ultra HD','Smart Quality','Equilibre','Action','Auto Intelligence']);
export function validateMessage(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input) ||
      Object.keys(input).some(k => !['kind','text'].includes(k)) ||
      typeof input.text !== 'string' || typeof input.kind !== 'string') throw Error('Invalid message');
  let text = input.text.trim();
  if (!text || text.length > 2000 || /[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]/u.test(text)) throw Error('Invalid text');
  const kind = input.kind;
  if (kind === 'profile') {
    const p = JSON.parse(text);
    if (!p || typeof p !== 'object' || Array.isArray(p) ||
        Object.keys(p).some(k => !['schema','kind','engine','console','profile'].includes(k)) ||
        p.schema !== 1 || p.kind !== 'vistudio-profile' || !['minixs','amd','vodka'].includes(p.engine) ||
        !MODES.has(p.console) || (p.engine === 'minixs' ? !PROFILES.has(p.profile) : p.profile !== '' && p.profile !== undefined)) throw Error('Invalid profile');
    text = JSON.stringify({schema:1,kind:'vistudio-profile',engine:p.engine,console:p.console,profile:p.profile || ''});
  } else if (kind === 'mod' || kind === 'engine') {
    const url = new URL(text);
    if (url.protocol !== 'https:' || url.hostname !== 'github.com' || url.port || url.username || url.password || url.search || url.hash ||
        !/^\/[A-Za-z0-9][A-Za-z0-9-]{0,38}\/[A-Za-z0-9_.-]{1,100}(\/releases)?\/?$/u.test(url.pathname) ||
        url.pathname.split('/').includes('..')) throw Error('Share a GitHub repository or releases page only');
    text = url.href;
  } else if (kind !== 'chat') throw Error('Invalid kind');
  return {kind,text};
}
function loadInvites(raw) {
  const values = JSON.parse(raw || '{}');
  if (!values || typeof values !== 'object' || Array.isArray(values)) throw Error('COMMUNITY_INVITES must be an object');
  const invites = new Map();
  for (const [token,user] of Object.entries(values)) {
    if (!/^[A-Za-z0-9_-]{32,128}$/.test(token) || !user || typeof user.name !== 'string' ||
      !/^[\p{L}\p{N} _.-]{1,32}$/u.test(user.name)) throw Error('Invalid invitation configuration');
    invites.set(digest(token),{name:user.name});
  }
  if (!invites.size) throw Error('Configure at least one private invitation.');
  return invites;
}
// Canonical PCM only; no embedded metadata, compression, external URLs or executable media.
export function validateVoice(input) {
  if (!input || typeof input !== 'object' || Object.keys(input).some(k=>k!=='audio') ||
      typeof input.audio!=='string' || input.audio.length>2600000 ||
      !/^[A-Za-z0-9+/]+={0,2}$/.test(input.audio) || input.audio.length%4!==0) throw Error('Invalid audio');
  const b=Buffer.from(input.audio,'base64');
  if(b.length<44||b.length>1920044||b.toString('base64')!==input.audio||
     b.toString('ascii',0,4)!=='RIFF'||b.toString('ascii',8,12)!=='WAVE'||b.readUInt32LE(4)!==b.length-8)throw Error('Invalid WAV');
  let fmt=null,pcm=null;
  for(let offset=12;offset<b.length;){
    if(offset+8>b.length)throw Error('Invalid chunk');
    const id=b.toString('ascii',offset,offset+4),size=b.readUInt32LE(offset+4),start=offset+8,end=start+size;
    if(end+(size%2)>b.length)throw Error('Invalid chunk length');
    if(id==='fmt '){if(fmt||size<16||size>40)throw Error('Invalid format');fmt=b.subarray(start,end);}
    if(id==='data'){if(pcm)throw Error('Duplicate audio');pcm=b.subarray(start,end);}
    offset=end+(size%2);
  }
  if(!fmt||!pcm||!pcm.length||fmt.readUInt16LE(0)!==1||fmt.readUInt16LE(14)!==16)throw Error('PCM 16-bit required');
  const channels=fmt.readUInt16LE(2),rate=fmt.readUInt32LE(4),align=channels*2,bytesPerSec=rate*align;
  if(![1,2].includes(channels)||![16000,22050,44100,48000].includes(rate)||fmt.readUInt16LE(12)!==align||
     fmt.readUInt32LE(8)!==bytesPerSec||pcm.length%align||pcm.length>bytesPerSec*20)throw Error('Audio format or duration unsupported');
  const header=Buffer.alloc(44);
  header.write('RIFF',0);header.writeUInt32LE(pcm.length+36,4);header.write('WAVEfmt ',8);header.writeUInt32LE(16,16);
  header.writeUInt16LE(1,20);header.writeUInt16LE(channels,22);header.writeUInt32LE(rate,24);header.writeUInt32LE(bytesPerSec,28);
  header.writeUInt16LE(align,32);header.writeUInt16LE(16,34);header.write('data',36);header.writeUInt32LE(pcm.length,40);
  return {kind:'voice',text:'Message vocal',duration:Math.ceil(pcm.length/bytesPerSec),audio:Buffer.concat([header,pcm]).toString('base64')};
}
async function body(req, limit=8192) {
  let n=0; const chunks=[];
  for await (const chunk of req) {
    n+=chunk.length;
    if(n>limit) {req.destroy(); throw Error('Body too large');}
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}
export function createCommunity({invitesRaw, dataFile, adminDeviceHash, adminPasswordHash, now=Date.now}={}) {
  if(Boolean(adminDeviceHash)!==Boolean(adminPasswordHash))throw Error('Configure both admin secrets or neither.');
  if(adminDeviceHash&&!/^[a-f0-9]{64}$/.test(adminDeviceHash))throw Error('Invalid admin device hash');
  if(adminPasswordHash&&!/^[a-f0-9]{32}:[a-f0-9]{64}$/.test(adminPasswordHash))throw Error('Invalid admin password hash');
  const same=(a,b)=>a.length===b.length&&timingSafeEqual(Buffer.from(a),Buffer.from(b));
  const sessions=new Map();
  let failures={since:0,count:0};
  const getAdmin=(key,time)=>{const end=sessions.get(key);if(!end||end<=time){sessions.delete(key);return false;}return true;};
  let catalog=[], blocked=[];
  const invites=loadInvites(invitesRaw);
  let messages=[];
  if(dataFile) {
    dataFile=resolve(dataFile);mkdirSync(dirname(dataFile),{recursive:true});
    try {const stored=JSON.parse(readFileSync(dataFile,'utf8'));if(Array.isArray(stored)){messages=stored.slice(-200);}else{if(!Array.isArray(stored.messages)||!Array.isArray(stored.catalog)||!Array.isArray(stored.blocked))throw Error('Invalid stored data');messages=stored.messages.slice(-200);catalog=stored.catalog.slice(0,100);blocked=stored.blocked;}}
    catch(e){if(e.code!=='ENOENT')throw e;}
  }
  const limits=new Map();
  function save(next, nextCatalog=catalog, nextBlocked=blocked) {
    if(dataFile){const temp=dataFile+'.tmp';writeFileSync(temp,JSON.stringify({messages:next,catalog:nextCatalog,blocked:nextBlocked}),{mode:0o600});renameSync(temp,dataFile);}
    messages=next;catalog=nextCatalog;blocked=nextBlocked;
  }
  const visible=m=>({id:m.id,at:m.at,name:m.name,kind:m.kind,text:m.text,...(m.kind==='voice'?{duration:m.duration}:{})});
  const server=http.createServer(async(req,res)=>{
    const send=(status,value)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});res.end(JSON.stringify(value));};
    try {
      if(req.method==='GET' && req.url==='/health')return send(200,{ok:true});
      const header=req.headers.authorization || '';
      const match=/^Bearer ([A-Za-z0-9_-]{32,128})$/.exec(header);
      const key=match?digest(match[1]):'';
      const time=now();
      if(req.method==='POST' && req.url==='/v1/admin/login'){
        if(!adminDeviceHash)return send(503,{error:'Admin not configured'});
        if(time-failures.since>=600000)failures={since:time,count:0};
        const payload=await body(req);
        if(!payload||typeof payload.device!=='string'||!/^[a-f0-9]{64}$/.test(payload.device)||!same(digest(payload.device),adminDeviceHash))return send(403,{error:'Device not authorized'});
        if(failures.count>=5)return send(429,{error:'Try later'});
        failures.count++;
        if(typeof payload.password!=='string'||payload.password.length>256)return send(403,{error:'Invalid credentials'});
        const [salt,expected]=adminPasswordHash.split(':');
        if(!same(scryptSync(payload.password,Buffer.from(salt,'hex'),32).toString('hex'),expected))return send(403,{error:'Invalid credentials'});
        failures={since:time,count:0};sessions.clear();
        const token=randomBytes(32).toString('hex');sessions.set(digest(token),time+15*60000);
        return send(200,{token,expiresIn:900});
      }
      if(req.url.startsWith('/v1/admin/')){
        if(!getAdmin(key,time))return send(403,{error:'Admin session required'});
        if(req.method==='POST'&&req.url==='/v1/admin/logout'){sessions.delete(key);return send(200,{ok:true});}
        if(req.method==='GET'&&req.url==='/v1/admin/state'){
          return send(200,{messages:messages.slice(-100).map(m=>({...visible(m),senderId:m.senderId})),catalog,members:[...invites].map(([id,u])=>({id,name:u.name,blocked:blocked.includes(id)}))});
        }
        if(req.method==='POST'&&req.url==='/v1/admin/catalog'){
          if(catalog.length>=100)return send(409,{error:'Catalog full'});
          const v=await body(req);
          if(!v||typeof v.title!=='string'||!v.title.trim()||v.title.length>80||typeof v.description!=='string'||v.description.length>500||!['mod','engine'].includes(v.kind))return send(400,{error:'Invalid catalog'});
          let link;try{link=validateMessage({kind:v.kind,text:v.url}).text;}catch{return send(400,{error:'Invalid repository'});}
          const item={id:randomUUID(),title:v.title.trim(),description:v.description.trim(),kind:v.kind,url:link,at:new Date(time).toISOString()};
          save(messages,[...catalog,item]);return send(201,{item});
        }
        const item=/^\/v1\/admin\/(messages|catalog)\/([a-f0-9-]{36})$/.exec(req.url);
        if(req.method==='DELETE'&&item){if(item[1]==='messages')save(messages.filter(m=>m.id!==item[2]));else save(messages,catalog.filter(m=>m.id!==item[2]));return send(200,{ok:true});}
        const member=/^\/v1\/admin\/members\/([a-f0-9]{64})$/.exec(req.url);
        if(req.method==='POST'&&member){
          if(!invites.has(member[1]))return send(404,{error:'Unknown member'});
          const v=await body(req);if(typeof v?.blocked!=='boolean')return send(400,{error:'Invalid state'});
          save(messages,catalog,v.blocked?[...new Set([...blocked,member[1]])]:blocked.filter(x=>x!==member[1]));return send(200,{ok:true});
        }
        return send(404,{error:'Not found'});
      }
      const user=invites.get(key);
      if(!user||blocked.includes(key))return send(401,{error:'Invitation required'});const prev=limits.get(key)||{since:time,count:0,post:0};
      if(time-prev.since>=60000){prev.since=time;prev.count=0;prev.post=0;}
      prev.count++;limits.set(key,prev);
      if(prev.count>60)return send(429,{error:'Rate limit'});
      if(req.method==='GET' && req.url==='/v1/messages')return send(200,{messages:messages.slice(-100).map(visible)});
      if(req.method==='GET' && req.url==='/v1/catalog')return send(200,{items:catalog});
      if(req.method==='GET' && req.url==='/v1/me')return send(200,{name:user.name,voice:true});
      const voice=/^\/v1\/voice\/([a-f0-9-]{36})$/.exec(req.url);
      if(req.method==='GET'&&voice){
        const m=messages.find(x=>x.id===voice[1]&&x.kind==='voice');
        return m?send(200,{audio:m.audio,duration:m.duration}):send(404,{error:'Voice not found'});
      }
      if(req.method==='POST'&&req.url==='/v1/voice'){
        if(++prev.post>10)return send(429,{error:'Rate limit'});
        if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||''))return send(415,{error:'JSON required'});
        let entry;try{entry=validateVoice(await body(req,2700000));}catch{return send(400,{error:'Invalid voice'});}
        const message={id:randomUUID(),at:new Date(time).toISOString(),name:user.name,senderId:key,...entry};
        let count=0,total=0;
        const next=[...messages,message].slice(-200).reverse().filter(m=>{
          if(m.kind!=='voice')return true;
          count++;total+=(m.audio||'').length;return count<=12&&total<=12000000;
        }).reverse();
        save(next);return send(201,{message:visible(message)});
      }
      if(req.method==='POST' && req.url==='/v1/messages'){
        if(++prev.post>10)return send(429,{error:'Rate limit'});
        if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||''))return send(415,{error:'JSON required'});
        let entry;try{entry=validateMessage(await body(req));}catch{return send(400,{error:'Invalid message'});}
        const message={id:randomUUID(),at:new Date(time).toISOString(),name:user.name,senderId:key,...entry};
        save([...messages,message].slice(-200));return send(201,{message:visible(message)});
      }
      const del=/^\/v1\/messages\/([a-f0-9-]{36})$/.exec(req.url);
      if(req.method==='DELETE' && del){
        return send(403,{error:'Use device-bound admin session'});
      }
      return send(404,{error:'Not found'});
    }catch{if(!res.headersSent&&!res.destroyed)send(500,{error:'Server error'});}
  });
  server.requestTimeout=10000;server.headersTimeout=8000;server.maxHeadersCount=32;
  return server;
}
if(process.argv[1] && import.meta.url===pathToFileURL(resolve(process.argv[1])).href){
 const server=createCommunity({invitesRaw:process.env.COMMUNITY_INVITES,dataFile:process.env.COMMUNITY_DATA_FILE,adminDeviceHash:process.env.COMMUNITY_ADMIN_DEVICE_HASH,adminPasswordHash:process.env.COMMUNITY_ADMIN_PASSWORD_HASH});
 server.listen(Number(process.env.PORT||3000),'0.0.0.0',()=>console.log('VIStudio community ready'));
}
