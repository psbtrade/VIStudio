import http from 'node:http';
import { createHash, randomUUID } from 'node:crypto';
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
    invites.set(digest(token),{name:user.name,admin:user.admin===true});
  }
  if (!invites.size) throw Error('Configure at least one private invitation.');
  return invites;
}
async function body(req) {
  let n=0; const chunks=[];
  for await (const chunk of req) {
    n+=chunk.length;
    if(n>8192) {req.destroy(); throw Error('Body too large');}
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}
export function createCommunity({invitesRaw, dataFile, now=Date.now}={}) {
  const invites=loadInvites(invitesRaw);
  let messages=[];
  if(dataFile) {
    dataFile=resolve(dataFile);mkdirSync(dirname(dataFile),{recursive:true});
    try {messages=JSON.parse(readFileSync(dataFile,'utf8'));if(!Array.isArray(messages))throw Error('Invalid stored data');messages=messages.slice(-200);}
    catch(e){if(e.code!=='ENOENT')throw e;}
  }
  const limits=new Map();
  function save(next) {
    if(dataFile){const temp=dataFile+'.tmp';writeFileSync(temp,JSON.stringify(next),{mode:0o600});renameSync(temp,dataFile);}
    messages=next;
  }
  const server=http.createServer(async(req,res)=>{
    const send=(status,value)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});res.end(JSON.stringify(value));};
    try {
      if(req.method==='GET' && req.url==='/health')return send(200,{ok:true});
      const header=req.headers.authorization || '';
      const match=/^Bearer ([A-Za-z0-9_-]{32,128})$/.exec(header);
      const key=match?digest(match[1]):'';
      const user=invites.get(key);
      if(!user)return send(401,{error:'Invitation required'});
      const time=now();const prev=limits.get(key)||{since:time,count:0,post:0};
      if(time-prev.since>=60000){prev.since=time;prev.count=0;prev.post=0;}
      prev.count++;limits.set(key,prev);
      if(prev.count>60)return send(429,{error:'Rate limit'});
      if(req.method==='GET' && req.url==='/v1/messages')return send(200,{messages:messages.slice(-100)});
      if(req.method==='POST' && req.url==='/v1/messages'){
        if(++prev.post>10)return send(429,{error:'Rate limit'});
        if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||''))return send(415,{error:'JSON required'});
        let entry;try{entry=validateMessage(await body(req));}catch{return send(400,{error:'Invalid message'});}
        const message={id:randomUUID(),at:new Date(time).toISOString(),name:user.name,...entry};
        save([...messages,message].slice(-200));return send(201,{message});
      }
      const del=/^\/v1\/messages\/([a-f0-9-]{36})$/.exec(req.url);
      if(req.method==='DELETE' && del){
        if(!user.admin)return send(403,{error:'Admin required'});
        save(messages.filter(m=>m.id!==del[1]));return send(200,{ok:true});
      }
      return send(404,{error:'Not found'});
    }catch{if(!res.headersSent&&!res.destroyed)send(500,{error:'Server error'});}
  });
  server.requestTimeout=10000;server.headersTimeout=8000;server.maxHeadersCount=32;
  return server;
}
if(process.argv[1] && import.meta.url===pathToFileURL(resolve(process.argv[1])).href){
 const server=createCommunity({invitesRaw:process.env.COMMUNITY_INVITES,dataFile:process.env.COMMUNITY_DATA_FILE});
 server.listen(Number(process.env.PORT||3000),'0.0.0.0',()=>console.log('VIStudio community ready'));
}
