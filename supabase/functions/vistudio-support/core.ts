export function amountOf(value: unknown): string {
  if(typeof value !== "string" || !/^[1-9][0-9]{0,2}(\.[0-9]{1,2})?$/.test(value)) throw new Error("amount");
  const [whole,fraction=""]=value.split(".");
  const cents=Number(whole)*100+Number(fraction.padEnd(2,"0"));
  if(cents<100||cents>50000)throw new Error("amount");
  return (cents/100).toFixed(2);
}
export function hostedUrl(value: unknown,provider:string): string {
  if(typeof value!=="string")throw new Error("url");
  const u=new URL(value);
  const hosts=provider==="whop"?["whop.com","www.whop.com"]:["nowpayments.io","www.nowpayments.io","payment.nowpayments.io"];
  if(u.protocol!=="https:"||!hosts.includes(u.hostname)||u.port||u.username||u.password)throw new Error("url");
  return u.href;
}
type Config={whopKey:string;account:string;cryptoKey:string};
export async function checkout(provider:string,amount:string,c:Config,fetcher:typeof fetch=fetch){
  const n=Number(amountOf(amount));const id=crypto.randomUUID();
  const whop=provider==="whop";
  if(!whop&&provider!=="crypto")throw new Error("provider");
  if(whop&&(!c.whopKey||!/^biz_[A-Za-z0-9]+$/.test(c.account)))throw new Error("disabled");
  if(!whop&&!c.cryptoKey)throw new Error("disabled");
  const response=await fetcher(whop?"https://api.whop.com/api/v1/checkout_configurations":"https://api.nowpayments.io/v1/invoice",{
    method:"POST",redirect:"error",signal:AbortSignal.timeout(12000),
    headers:whop?{"Authorization":"Bearer "+c.whopKey,"Content-Type":"application/json","Api-Version-Date":"2026-10-27-2","Idempotency-Key":id}:{"x-api-key":c.cryptoKey,"Content-Type":"application/json"},
    body:JSON.stringify(whop?{account_id:c.account,mode:"payment",variant:{billing_type:"one_time",initial_price:n,currency:"eur"},metadata:{project:"VIStudio",order_id:id,purpose:"voluntary_support"}}:{price_amount:n,price_currency:"eur",order_id:id,order_description:"VIStudio - voluntary project support"})
  });
  if(!response.ok)throw new Error("upstream");
  const data=await response.json();
  if(whop){
    if(data?.account_id!==c.account||data?.mode!=="payment"||data?.variant?.billing_type!=="one_time"||data?.variant?.currency!=="eur"||Number(data?.variant?.initial_price)!==n)throw new Error("upstream");
  }else if(Number(data?.price_amount)!==n||String(data?.price_currency).toLowerCase()!=="eur")throw new Error("upstream");
  return {url:hostedUrl(whop?data.purchase_url:data.invoice_url,provider),amount:n.toFixed(2),currency:"eur"};
}
