import {amountOf,hostedUrl,checkout} from "./core.ts";
function check(v:unknown){if(!v)throw new Error("assertion failed");}
async function rejects(f:()=>unknown){let failed=false;try{await f();}catch{failed=true;}check(failed);}
Deno.test("amounts and malicious redirects",async()=>{
 check(amountOf("12.34")==="12.34");check(amountOf("1")==="1.00");
 for(const n of ["0","-1","1e2","500.01","12.345","01",12])await rejects(()=>amountOf(n));
 await rejects(()=>hostedUrl("https://whop.com.evil.example/checkout","whop"));
 await rejects(()=>hostedUrl("https://nowpayments.io@evil.example/","crypto"));
});
const cfg={whopKey:"test",account:"biz_test",cryptoKey:"test"};
Deno.test("Whop creates a one-time checkout",async()=>{
 const stub:typeof fetch=async (_url,init)=>{const b=JSON.parse(String(init?.body));check(b.variant.billing_type==="one_time"&&b.variant.initial_price===12.34&&b.account_id==="biz_test");return Response.json({account_id:"biz_test",mode:"payment",variant:{billing_type:"one_time",initial_price:12.34,currency:"eur"},purchase_url:"https://whop.com/checkout/ch_test"});};
 check((await checkout("whop","12.34",cfg,stub)).amount==="12.34");
});
Deno.test("crypto amount and wrong response",async()=>{
 const stub:typeof fetch=async (_url,init)=>{const b=JSON.parse(String(init?.body));check(b.price_amount===20&&b.price_currency==="eur");return Response.json({price_amount:20,price_currency:"eur",invoice_url:"https://nowpayments.io/payment/?iid=123"});};
 check((await checkout("crypto","20",cfg,stub)).amount==="20.00");
 await rejects(()=>checkout("crypto","20",cfg,async()=>Response.json({price_amount:21,price_currency:"eur",invoice_url:"https://nowpayments.io/payment/?iid=123"})));
});
