const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),assert=require('node:assert/strict');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'index.html'));
const server=http.createServer((req,res)=>{res.writeHead(200,{'content-type':'text/html; charset=utf-8'});res.end(html)});
function mock(uid){
 return `(function(){
  const uid=${JSON.stringify(uid)};
  window.l43Sess=()=>({uid});
  window.l232Online=()=>true;
  window.l43Tok=async()=>({at:'t',uid});
  window.l43Up=async()=>true;
  window.l43Meta=()=>({at:'rev'});
  window.l232Same=()=>true;
  window.uiConfirm=async()=>true;
  window.uiShow=async(_m)=> '20000';
  L240.q={enabled:true,loans:[],offers:[],inbox:0,sell:[{kind:'mov',k:'sofa',price:50000,sale:25000}]};
  window.l240Refresh=async()=>L240.q;
  window.l232Patch=(owner,s,snap,r)=>{
   if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
   const o=r&&r.outcome||{};
   if(o.principal&&o.offer)S.money-=o.principal;
   if(o.paid)S.money-=o.paid;
   if(o.claimed)S.money+=o.claimed;
   if(o.sale)S.money+=o.sale;
   if(o.fee)S.money-=o.fee;
   if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
   return true;
  };
  window.l43Fetch=async(path,opt)=>{
   const b=opt&&opt.b||{};
   const action=b.p_action;
   let outcome={};
   if(action==='l240_loan_offer')outcome={offer:true,principal:b.p_amount,due:Math.round(b.p_amount*1.02)};
   else if(action==='l240_loan_accept')outcome={principal:20000,due:20400};
   else if(action==='l240_inbox')outcome={claimed:20000,slot:1};
   else if(action==='l240_loan_pay')outcome={paid:20400,id:b.p_item};
   else if(action==='l240_exam')outcome={fee:5000,start:true};
   else if(action==='l240_sell')outcome={sale:25000,catalog:50000,pct:50};
   else if(String(path).includes('l240_status'))return L240.q;
   return {outcome,data:JSON.stringify(S)};
  };
 })()`;
}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const port=server.address().port;
 const browser=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',headless:'new',args:['--no-sandbox','--disable-gpu']});
 const lender=await browser.newPage();
 const borrower=await browser.newPage();
 for(const page of [lender,borrower]){
  await page.goto('http://127.0.0.1:'+port+'/index.html',{waitUntil:'domcontentloaded',timeout:60000});
  await page.waitForFunction(()=>typeof A!=='undefined'&&typeof l240Transact==='function',{timeout:30000});
 }
 const notes=[];
 const lent=await lender.evaluate(async(setup)=>{
  eval(setup);
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=200000;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  const before=S.money;
  await A.l48Lend('00000000-0000-4000-8000-00000000024b');
  if(!(S.money<before))throw new Error('lender offer did not debit');
  L240.q.enabled=false;
  const mid=S.money;
  await A.l48Lend('00000000-0000-4000-8000-00000000024b');
  if(S.money!==mid)throw new Error('off switch still moved money');
  return {before,after:mid};
 }, mock('lender'));
 notes.push('loan offer','off switch');
 const got=await borrower.evaluate(async(setup)=>{
  eval(setup);
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=200000;S.lv=8;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  if(typeof l40HasDip==='function'&&!l40HasDip()){}
  await A.l240Accept('offer-from-server');
  await A.l240Transact;
  const out=await l240Transact('l240_inbox',null,'inbox');
  if(!out||!out.claimed)throw new Error('inbox claim missing');
  L240.q.loans=[{id:'11111111-1111-4111-8111-111111111111',due:20400,collected:0,borrower:'borrower'}];
  await A.l240PayLoan('11111111-1111-4111-8111-111111111111');
  if(typeof L12==='function'){L12().mov.sofa={c:100,d:S.day}}
  const saleBefore=S.money;
  await A.movSell('sofa');
  if(!(S.money>saleBefore))throw new Error('catalog sale missing');
  L239.q={enabled:true,catalog:[{k:'kit-per',t:'kit',b:'per',area:30,price:81900,need_lv:1,rent_hour:20475,payback_h:4}],owned:[{id:'kit-per-abcd1234',k:'kit-per',paid:81900,cond:64,lv:0,sale:57330,rent_hour:20475,occupied:true}],rent_day:0,rent_cap:1000000};
  window.l239Online=()=>true;
  const tab=VW.imv();
  if(/<b>[^<]*kit-per-abcd1234/.test(tab))throw new Error('raw id on screen');
  if(!/data-p="kit-per-abcd1234"/.test(tab))throw new Error('sell button lost id');
  if(!/pela conservação/.test(tab))throw new Error('condition rate missing');
  const office=typeof l40Oab==='function'?!!l40Oab().cart:false;
  if(office)throw new Error('office prerequisite was pre-granted');
  return {money:S.money};
 }, mock('borrower'));
 notes.push('accept','inbox','repay','resale','rent buttons');
 console.log('PASS browser',JSON.stringify({notes,lent,got}));
 await browser.close();server.close();
})().catch(e=>{console.error(e);server.close();process.exit(1)});
