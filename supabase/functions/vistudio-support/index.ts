import {createClient} from "npm:@supabase/supabase-js@2";
import {amountOf,checkout} from "./core.ts";
const env=(k:string)=>Deno.env.get(k)||"";
const reply=(status:number,body:unknown)=>new Response(JSON.stringify(body),{status,headers:{"Content-Type":"application/json","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
Deno.serve(async req=>{
  if(req.method!=="POST")return reply(405,{error:"method"});
  if(env("VI_SUPPORT_ENABLED")!=="true")return reply(503,{error:"disabled"});
  try{
    const auth=req.headers.get("Authorization")||"";
    if(!/^Bearer [A-Za-z0-9._-]+$/.test(auth))return reply(401,{error:"auth"});
    const url=env("SUPABASE_URL"),key=env("SUPABASE_SERVICE_ROLE_KEY");
    const db=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});
    const {data,error}=await db.auth.getUser(auth.slice(7));
    if(error||!data.user)return reply(401,{error:"auth"});
    if(!/^application\/json(?:;|$)/i.test(req.headers.get("content-type")||""))return reply(415,{error:"request"});
    if(!req.body)return reply(400,{error:"request"});
    const reader=req.body.getReader(), chunks:Uint8Array[]=[];let size=0;
    while(true){const {done,value}=await reader.read();if(done)break;size+=value.byteLength;if(size>1024){await reader.cancel();return reply(413,{error:"request"});}chunks.push(value);}
    const bytes=new Uint8Array(size);let offset=0;for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
    let input;try{input=JSON.parse(new TextDecoder().decode(bytes));}catch{return reply(400,{error:"request"});}
    if(!input||typeof input!=="object"||Array.isArray(input)||Object.keys(input).some(k=>!["provider","amount"].includes(k))||!["whop","crypto"].includes(input.provider))return reply(400,{error:"request"});
    let amount;try{amount=amountOf(input.amount);}catch{return reply(400,{error:"amount"});}
    const {data:allowed,error:limitError}=await db.rpc("vi_support_reserve",{p_user:data.user.id});
    if(limitError||allowed!==true)return reply(429,{error:"limit"});
    const result=await checkout(input.provider,amount,{whopKey:env("WHOP_API_KEY"),account:env("WHOP_ACCOUNT_ID"),cryptoKey:env("NOWPAYMENTS_API_KEY")});
    return reply(200,result);
  }catch{return reply(502,{error:"checkout_unavailable"});}
});
