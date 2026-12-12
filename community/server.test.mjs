import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash, scryptSync } from 'node:crypto';
import { createCommunity, validateMessage } from './server.mjs';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const member='a'.repeat(40), admin='b'.repeat(40);
const device='c'.repeat(64), password='test-only-long-password', salt='d'.repeat(32);
const config={adminDeviceHash:createHash('sha256').update(device).digest('hex'),adminPasswordHash:salt+':'+scryptSync(password,Buffer.from(salt,'hex'),32).toString('hex')};
const invitesRaw=JSON.stringify({[member]:{name:'Member'},[admin]:{name:'Admin',admin:true}});
test('reject unsafe profiles, URLs and input',()=>{
 assert.throws(()=>validateMessage({kind:'profile',text:'{"schema":1,"kind":"vistudio-profile","engine":"vodka","console":"Series S","path":"bad.exe"}'}));
 assert.throws(()=>validateMessage({kind:'mod',text:'https://github.com.evil.example/a/b'}));
 assert.throws(()=>validateMessage({kind:'mod',text:'https://github.com/a/b/releases/download/x/file.exe'}));
 assert.throws(()=>validateMessage({kind:'chat',text:'x'.repeat(2001)}));
 assert.equal(validateMessage({kind:'engine',text:'https://github.com/example/project/releases'}).kind,'engine');
 assert.equal(JSON.parse(validateMessage({kind:'profile',text:'{"schema":1,"kind":"vistudio-profile","engine":"vodka","console":"Series S"}'}).text).profile,'');
});
test('invite authentication, shared messages, moderation and persistence',async()=>{
 const dir=mkdtempSync(join(tmpdir(),'vi-community-'));const dataFile=join(dir,'messages.json');
 let s=createCommunity({invitesRaw,dataFile,...config});const listen=async()=>{await new Promise(r=>s.listen(0,'127.0.0.1',r));return 'http://127.0.0.1:'+s.address().port;};
 let url=await listen();
 const request=(path,token,method='GET',data)=>fetch(url+path,{method,headers:{...(token?{Authorization:'Bearer '+token}:{}),...(data?{'Content-Type':'application/json'}:{})},body:data?JSON.stringify(data):undefined});
 try{
  assert.equal((await request('/v1/messages')).status,401);
  const post=await request('/v1/messages',member,'POST',{kind:'chat',text:'Bonjour !'});
  assert.equal(post.status,201);const {message}=await post.json();assert.equal(message.name,'Member');
  assert.equal((await request('/v1/messages',admin).then(r=>r.json())).messages.length,1);
  assert.equal((await request('/v1/messages/'+message.id,member,'DELETE')).status,403);
  await new Promise(r=>s.close(r));s=createCommunity({invitesRaw,dataFile,...config});url=await listen();
  assert.equal((await request('/v1/messages',admin).then(r=>r.json())).messages.length,1);
  assert.equal((await request('/v1/messages/'+message.id,admin,'DELETE')).status,403);
  assert.equal((await request('/v1/admin/login',null,'POST',{device:'e'.repeat(64),password})).status,403);
  assert.equal((await request('/v1/admin/login',null,'POST',{device,password:'wrong'})).status,403);
  const login=await request('/v1/admin/login',null,'POST',{device,password});assert.equal(login.status,200);const session=(await login.json()).token;
  assert.equal((await request('/v1/admin/state',member)).status,403);
  assert.equal((await request('/v1/admin/messages/'+message.id,session,'DELETE')).status,200);
  const entry=await request('/v1/admin/catalog',session,'POST',{title:'Engine',description:'Test',kind:'engine',url:'https://github.com/example/project'});assert.equal(entry.status,201);
  const item=(await entry.json()).item;
  assert.equal((await request('/v1/catalog',member).then(r=>r.json())).items.length,1);
  assert.equal((await request('/v1/admin/catalog/'+item.id,session,'DELETE')).status,200);
  const state=await request('/v1/admin/state',session).then(r=>r.json());const memberId=state.members.find(m=>m.name==='Member').id;
  assert.equal((await request('/v1/admin/members/'+memberId,session,'POST',{blocked:true})).status,200);
  assert.equal((await request('/v1/messages',member)).status,401);
  assert.equal((await request('/v1/admin/members/'+memberId,session,'POST',{blocked:false})).status,200);
  assert.equal((await request('/v1/admin/logout',session,'POST')).status,200);
  assert.equal((await request('/v1/admin/state',session)).status,403);
  assert.equal((await request('/v1/messages',member).then(r=>r.json())).messages.length,0);
  for(let i=0;i<10;i++)assert.equal((await request('/v1/messages',member,'POST',{kind:'chat',text:'test'})).status,201);
  assert.equal((await request('/v1/messages',member,'POST',{kind:'chat',text:'spam'})).status,429);
 }finally{await new Promise(r=>s.close(r));rmSync(dir,{recursive:true,force:true});}
});

test('admin session expires and an invite cannot elevate',async()=>{
 let time=Date.now();const s=createCommunity({invitesRaw,...config,now:()=>time});
 await new Promise(r=>s.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+s.address().port;
 try{
  const login=await fetch(base+'/v1/admin/login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({device,password})});assert.equal(login.status,200);const {token}=await login.json();
  const req=(path,token,method='GET',data)=>fetch(base+path,{method,headers:{Authorization:'Bearer '+token,...(data?{'Content-Type':'application/json'}:{})},body:data?JSON.stringify(data):undefined});
  assert.equal((await req('/v1/admin/state',admin)).status,403);
  assert.equal((await req('/v1/admin/catalog',token,'POST',{title:'Bad',description:'bad',kind:'engine',url:'https://example.com/file.exe'})).status,400);
  time+=16*60000;assert.equal((await req('/v1/admin/state',token)).status,403);
 }finally{await new Promise(r=>s.close(r));}
});
