const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'index.html'));
const server=http.createServer((req,res)=>{res.writeHead(200,{'content-type':'text/html; charset=utf-8'});res.end(html)});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',headless:'new',args:['--no-sandbox','--disable-gpu']});
 const page=await browser.newPage();
 page.on('dialog',d=>d.accept().catch(()=>{}));
 await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'domcontentloaded',timeout:60000});
 await page.waitForFunction(()=>typeof A!=='undefined'&&typeof newDay==='function',{timeout:30000});
 await page.evaluate(()=>{
  window.l43Sess=()=>({uid:'x'});
  window.l232Online=()=>true;
  if(typeof L238!=='undefined'){L238.uid='x';L238.q={enabled:true,claimed:[],crime_day:0,guitar_day:0}}
  window.l238Enabled=()=>true;
  if(typeof L240!=='undefined')L240.q={enabled:true,offers:[],loans:[],inbox:0,sell:[],entries:[],mint_day:0,mint_cap:400000};
  L241.q={enabled:true,jobs:0,ach:{cr1:500,cr25:2000,lv5:1000,lv10:2500,lv20:4000,lv30:6000,job50:1500}};
  if(typeof L242!=='undefined')L242.q={enabled:true,paid:0,cap:40000};
  const prev=window.l43Fetch;
  window.l43Fetch=async(path,opt)=>{
   if(String(path).includes('l241_status'))return L241.q;
   if(String(path).includes('l242_status'))return L242.q;
   if(String(path).includes('l240_status'))return L240.q;
   if(String(path).includes('l241_transact')||String(path).includes('l240_transact')||String(path).includes('l242_transact'))return {outcome:{skipped:true,money:0},data:JSON.stringify(S),revision:'rev',patch:{},removed:[]};
   return prev?prev(path,opt):{};
  };
  window.uiConfirm=async()=>true;
  window.uiShow=async()=>true;
  window.uiPrompt=async(_m,def)=>def==null?'1000':String(def);
  try{location.reload=function(){}}catch(e){}
  window.cd3Reload=function(){};
  window.__snap=JSON.stringify(S);
 });
 const names=await page.evaluate(()=>Object.keys(A).filter(k=>typeof A[k]==='function').sort());
 const allow=new Set(['eat','sleep','heal','gym','gymBox','gymXp','trainStamina','buyHeatKit','rpgBagExpand','rpgBuyPower','plan','fight','hsBuy','bail']);
 const offenders=[];
 for(const name of names){
  let row=null;
  try{
  row=await page.evaluate(async(name)=>{
   const o=JSON.parse(window.__snap);
   const n=fix(o); S=typeof l224Wrap==='function'?l224Wrap(n):n;
   if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
   S.money=100000;S.bank=100000;
   if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
   if(typeof l231Settle==='function')try{l231Settle()}catch(e){}
   const before=(Number(S.money)||0)+(Number(S.bank)||0);
   try{const r=A[name].call(A,0); if(r&&typeof r.then==='function')await Promise.race([Promise.resolve(r).catch(()=>{}),new Promise(res=>setTimeout(res,20))])}catch(e){}
   if(typeof l231Settle==='function')try{l231Settle()}catch(e){}
   const after=(Number(S.money)||0)+(Number(S.bank)||0);
   if(after<before-0.001)return name+' '+before+' -> '+after;
   return null;
  },name);
  }catch(e){
   await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'domcontentloaded',timeout:60000});
   await page.waitForFunction(()=>typeof A!=='undefined',{timeout:30000});
   continue;
  }
  if(row&&!allow.has(name))offenders.push(row);
 }
 console.log('SWEEP actions', names.length);
 console.log('SWEEP offenders', offenders.length);
 offenders.slice(0,20).forEach(x=>console.log('OFFENDER', x));
 await browser.close(); server.close();
 if(offenders.length) process.exit(2);
 console.log('PASS sweep');
})().catch(e=>{console.error(e);server.close();process.exit(1)});
