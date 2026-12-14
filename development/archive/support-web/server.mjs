import http from 'node:http';
import {randomUUID} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';

const files = new Map([
  ['/', ['index.html','text/html; charset=utf-8']],
  ['/support', ['index.html','text/html; charset=utf-8']],
  ['/style.css', ['style.css','text/css; charset=utf-8']],
  ['/app.js', ['app.js','text/javascript; charset=utf-8']]
]);
const allowedLang = new Set(['fr','en','es']);
const fail = (status,code) => Object.assign(new Error(code),{status,code});
const json = (res,status,value) => {res.writeHead(status,{'Content-Type':'application/json; charset=utf-8'});res.end(JSON.stringify(value));};
const validAmount = value => {
  if(typeof value !== 'string' || !/^(?:[1-9]\d{0,3})(?:\.\d{1,2})?$/.test(value))throw fail(400,'amount');
  const [whole,fraction='']=value.split('.');
  const cents=Number(whole)*100+Number(fraction.padEnd(2,'0'));
  if(cents<100||cents>50000)throw fail(400,'amount');
  return cents;
};
export function config(env=process.env){
  const origin=env.SUPPORT_ORIGIN||env.RENDER_EXTERNAL_URL||'';
  const base=origin?new URL(origin):null;
  if(base&&(base.protocol!=='https:'||base.origin!==origin||base.username||base.password))throw Error('SUPPORT_ORIGIN must be an HTTPS origin without trailing slash');
  const legal=env.SUPPORT_LEGAL_URL||'';
  if(legal){const u=new URL(legal);if(u.protocol!=='https:'||u.username||u.password)throw Error('Invalid legal URL');}
  const merchant=(env.SUPPORT_MERCHANT||'').trim().slice(0,120);
  const enabled=env.SUPPORT_ENABLED==='true'&&!!base&&!!legal&&!!merchant;
  return {origin,legal,merchant,
    whop:enabled&&!!env.WHOP_API_KEY&&/^biz_[A-Za-z0-9]+$/.test(env.WHOP_ACCOUNT_ID||''),
    crypto:enabled&&!!env.NOWPAYMENTS_API_KEY,
    whopKey:env.WHOP_API_KEY,whopAccount:env.WHOP_ACCOUNT_ID,cryptoKey:env.NOWPAYMENTS_API_KEY};
}
function checkoutUrl(value,provider){
  let u;try{u=new URL(value);}catch{throw fail(502,'provider');}
  const hosts=provider==='whop'?['whop.com','www.whop.com']:['nowpayments.io','www.nowpayments.io','payment.nowpayments.io'];
  if(u.protocol!=='https:'||!hosts.includes(u.hostname)||u.port||u.username||u.password)throw fail(502,'provider');
  return u.href;
}
async function providerJson(fetcher,url,headers,body){
  let response;try{response=await fetcher(url,{method:'POST',headers:{'Content-Type':'application/json','Accept':'application/json',...headers},body:JSON.stringify(body),redirect:'error',signal:AbortSignal.timeout(12000)});}catch{throw fail(502,'provider');}
  if(!response.ok)throw fail(502,'provider');
  try{return await response.json();}catch{throw fail(502,'provider');}
}
export async function makeCheckout(c,input,fetcher=fetch){
  if(!input||typeof input!=='object'||Array.isArray(input)||Object.keys(input).some(k=>!['provider','amount','lang'].includes(k)))throw fail(400,'request');
  const cents=validAmount(input.amount);
  const lang=allowedLang.has(input.lang)?input.lang:'en';
  const provider=input.provider;
  if(!['whop','crypto'].includes(provider))throw fail(400,'request');
  if(!c[provider])throw fail(503,'unavailable');
  const order=randomUUID();
  const amount=cents/100;
  const back=c.origin+'/support?lang='+lang+'&returned=1';
  if(provider==='whop'){
    const data=await providerJson(fetcher,'https://api.whop.com/api/v1/checkout_configurations',
      {Authorization:'Bearer '+c.whopKey,'Idempotency-Key':order,'Api-Version-Date':'2026-08-21-1'},
      {account_id:c.whopAccount,mode:'payment',variant:{billing_type:'one_time',initial_price:amount,currency:'eur'},metadata:{project:'VIStudio',order_id:order,purpose:'voluntary_support'},redirect_url:back});
    // Fail closed on unexpected account, billing mode, currency or amount.
    if(data?.account_id!==c.whopAccount||data?.mode!=='payment'||data?.variant?.billing_type!=='one_time'||data?.variant?.currency!=='eur'||Number(data?.variant?.initial_price)!==amount)throw fail(502,'provider');
    return {url:checkoutUrl(data.purchase_url,provider)};
  }
  const data=await providerJson(fetcher,'https://api.nowpayments.io/v1/invoice',{'x-api-key':c.cryptoKey},
    {price_amount:amount,price_currency:'eur',order_id:order,order_description:'VIStudio - voluntary project support',success_url:back,cancel_url:back});
  if(Number(data?.price_amount)!==amount||String(data?.price_currency).toLowerCase()!=='eur')throw fail(502,'provider');
  return {url:checkoutUrl(data.invoice_url,provider)};
}
async function readJson(req){
  let size=0;const chunks=[];
  for await(const chunk of req){size+=chunk.length;if(size>2048)throw fail(413,'request');chunks.push(chunk);}
  try{return JSON.parse(Buffer.concat(chunks).toString('utf8'));}catch{throw fail(400,'request');}
}
export function createSupportServer(c=config(),fetcher=fetch){
  let global={until:0,count:0};const rate=new Map();let inFlight=0;
  const server=http.createServer(async(req,res)=>{
    res.setHeader('Cache-Control','no-store');
    res.setHeader('X-Content-Type-Options','nosniff');
    res.setHeader('X-Frame-Options','DENY');
    res.setHeader('Referrer-Policy','no-referrer');
    res.setHeader('Permissions-Policy','camera=(), microphone=(), geolocation=()');
    res.setHeader('Content-Security-Policy',"default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src 'self' data:; base-uri 'none'; form-action 'self'; frame-ancestors 'none'");
    try{
      const url=new URL(req.url,'http://localhost');
      if(req.method==='GET'&&url.pathname==='/health')return json(res,200,{ok:true});
      if(req.method==='GET'&&url.pathname==='/api/config')return json(res,200,{whop:!!c.whop,crypto:!!c.crypto,merchant:c.merchant,legal:c.legal,min:1,max:500});
      if(req.method==='GET'&&files.has(url.pathname)){
        const [file,type]=files.get(url.pathname);res.writeHead(200,{'Content-Type':type});return res.end(readFileSync(new URL('./public/'+file,import.meta.url)));
      }
      if(req.method!=='POST'||url.pathname!=='/api/checkout')return json(res,404,{error:'not_found'});
      if(!c.origin||req.headers.origin!==c.origin)return json(res,403,{error:'origin'});
      if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||''))return json(res,415,{error:'request'});
      // Conservative process-wide rate cap also protects against spoofed proxy headers.
      const now=Date.now();if(now>=global.until)global={until:now+60000,count:0};
      if(global.count>=60||inFlight>=4)return json(res,429,{error:'rate'});
      const ip=req.socket.remoteAddress||'unknown';let bucket=rate.get(ip);
      for(const [key,value] of rate)if(now>=value.until)rate.delete(key);
      if(!bucket||now>=bucket.until)bucket={until:now+60000,count:0};
      if(bucket.count>=15)return json(res,429,{error:'rate'});
      bucket.count++;rate.set(ip,bucket);global.count++;
      inFlight++;
      try{const input=await readJson(req);return json(res,200,await makeCheckout(c,input,fetcher));}finally{inFlight--;}
    }catch(error){if(!res.headersSent&&!res.destroyed)json(res,error.status||500,{error:error.code||'unavailable'});}
  });
  server.requestTimeout=18000;server.headersTimeout=8000;server.maxHeadersCount=40;
  return server;
}
if(process.argv[1]&&import.meta.url===pathToFileURL(resolve(process.argv[1])).href){
  createSupportServer().listen(Number(process.env.PORT||3000),'0.0.0.0',()=>console.log('VIStudio support ready'));
}
