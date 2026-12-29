const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),assert=require('node:assert/strict');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'index.html'));
const server=http.createServer((req,res)=>{res.writeHead(200,{'content-type':'text/html; charset=utf-8'});res.end(html)});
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
 const lent=await lender.evaluate(async()=>{
  window.l43Sess=()=>({uid:'lender'});
  window.l232Online=()=>true;
  window.l48Need=()=>true;
  window.uiShow=async()=> '20000';
  window.l48Post=async()=>({valor:50000});
  L240.q={enabled:true,loans:[]};
  window.l240Refresh=async()=>L240.q;
  window.l43Tok=async()=>({at:'t',uid:'lender'});
  window.l43Up=async()=>true;
  window.l43Meta=()=>({at:'rev'});
  window.l232Same=()=>true;
  window.l232Patch=(owner,s,snap,r)=>{if(r&&r.outcome&&r.outcome.principal)S.money-=r.outcome.principal;return true};
  window.l43Fetch=async(path,opt)=>{
   const action=opt&&opt.b&&opt.b.p_action;
   if(action==='l240_loan_lend')return {outcome:{principal:opt.b.p_amount,due:Math.round(opt.b.p_amount*1.02)},data:JSON.stringify(S)};
   return {outcome:{},data:JSON.stringify(S)};
  };
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=200000;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  const before=S.money;
  await A.l48Lend('borrower');
  return {before,after:S.money};
 });
 if(!(lent.after<lent.before))throw new Error('lender was not debited by server mock');
 notes.push('loan lender');
 const got=await borrower.evaluate(async()=>{
  window.l43Sess=()=>({uid:'borrower'});
  window.l232Online=()=>true;
  L240.q={enabled:true,loans:[{id:'loan-1',due:51000,borrower:'borrower'}]};
  window.l240Refresh=async()=>L240.q;
  window.uiConfirm=async()=>true;
  window.l43Tok=async()=>({at:'t',uid:'borrower'});
  window.l43Up=async()=>true;
  window.l43Meta=()=>({at:'rev'});
  window.l232Same=()=>true;
  window.l232Patch=(owner,s,snap,r)=>{
   const o=r&&r.outcome||{};
   if(o.paid)S.money-=o.paid;
   if(o.cost)S.money-=o.cost;
   if(o.donated)S.money-=o.donated;
   if(o.fee)S.money-=o.fee;
   if(o.sale)S.money+=o.sale;
   return true;
  };
  window.l43Fetch=async(path,opt)=>{
   const b=opt&&opt.b||{};
   const action=b.p_action;
   let outcome={};
   if(action==='l240_loan_pay')outcome={paid:51000};
   else if(action==='l240_bank_new')outcome={cash:50000000,cost:50000000};
   else if(action==='l240_assoc')outcome={donated:b.p_amount};
   else if(action==='l240_exam')outcome={fee:5000};
   else if(action==='l240_office_new')outcome={cost:3000000,lv:1};
   else if(action==='l240_sell')outcome={sale:4000,paid:8000};
   else if(action==='l240_imv_fixall')outcome={fixed:1,cost:2000};
   return {outcome,data:JSON.stringify(S)};
  };
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=80000000;S.lv=8;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  S.money+=50000;
  const afterLoan=S.money;
  await A.l48Pay('loan-1');
  if(!(S.money<afterLoan))throw new Error('borrower repay missing');
  window.uiPrompt=async(_m,d)=>d||'Banco';
  window.uiConfirm=async()=>true;
  window.uiShow=async()=> '100000';
  const bank0=S.money;
  await A.l39BkNew();
  if(!(S.money<bank0))throw new Error('bank founding missing');
  await A.l48Assoc();
  if(typeof l40Oab==='function'){l40Oab().cart=1}
  await A.l40ExGo();
  await A.l40EscNew();
  if(typeof L12==='function'){L12().mov=L12().mov||{};L12().mov.sofa={d:S.day}}
  await A.movSell('sofa');
  await A.l33AgRef();
  L239.q={enabled:true,catalog:[{k:'kit-per',t:'kit',b:'per',area:30,price:81900,need_lv:1,rent_hour:20475,payback_h:4}],owned:[{id:'kit-per-abcd',k:'kit-per',paid:81900,cond:64,lv:0,sale:57330,rent_hour:20475,occupied:true}],rent_day:0,rent_cap:1000000};
  window.l239Online=()=>true;
  const tab=VW.imv();
  if(/kit-per-abcd/.test(tab))throw new Error('raw id on screen');
  if(!/proporcional/.test(tab))throw new Error('proportional rent missing');
  return {afterLoan,money:S.money};
 });
 notes.push('borrower repay','bank','assoc','exam','office','resale','imobiliaria','rent label');
 assert.ok(got.money>0);
 console.log('PASS browser',JSON.stringify({notes,lent}));
 await browser.close();server.close();
})().catch(e=>{console.error(e);server.close();process.exit(1)});
