const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),assert=require('node:assert/strict');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'index.html'));
const server=http.createServer((req,res)=>{res.writeHead(200,{'content-type':'text/html; charset=utf-8'});res.end(html)});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const port=server.address().port;
 const browser=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',headless:'new',args:['--no-sandbox','--disable-gpu']});
 const page=await browser.newPage();
 const errors=[];
 page.on('pageerror',e=>errors.push(String(e&&e.message||e)));
 await page.goto('http://127.0.0.1:'+port+'/index.html',{waitUntil:'domcontentloaded',timeout:60000});
 await page.waitForFunction(()=>typeof A!=='undefined'&&typeof A.crime==='function'&&typeof check==='function'&&typeof pacRender==='function',{timeout:30000});
 assert.equal(errors.filter(e=>/constant|Assignment/i.test(e)).length,0,'load errors: '+errors.join(' | '));
 const out=await page.evaluate(async()=>{
  const notes=[];
  window.l43Sess=()=>({uid:'x'});
  window.l232Online=()=>true;
  L238.uid='x';L238.q={enabled:true,claimed:[],crime_day:0,guitar_day:0};
  const calls=[];
  window.l238Run=async(action,amount,item)=>{
   calls.push(action+':'+(item||''));
   if(action==='l238_crime')return {ok:true,money:250,fine:0,jail:0,energy:8,xp:16,crime:0};
   if(action==='l238_ach')return {money:2000,ach:item};
   if(action==='l238_pac_start')return {bet:amount};
   if(action==='l238_pac_end')return {money:384.62,cards:amount};
   if(action==='l238_restart')return {restart:true,money:5000};
   if(action==='l238_guitar')return {money:2000};
   return {};
  };
  window.l238Enabled=()=>true;
  S.lv=5;S.pres=3;S.en=100;S.hu=100;S.th=100;S.jail=0;S.hosp=0;S.money=5000;S.ach={};S.st=S.st||{};S.st.cr=0;
  const money0=S.money,en0=S.en;
  A.crime(0);
  await new Promise(r=>setTimeout(r,80));
  if(!calls.some(c=>c.startsWith('l238_crime')))throw new Error('A.crime did not call server');
  if(S.money!==money0)notes.push('money patched only by rpc mock, stayed '+S.money);
  if(!(S.en<en0))throw new Error('crime did not apply server energy');
  notes.push('crime calls '+calls.filter(c=>c.startsWith('l238_crime')).length+' en '+S.en);

  S.lv=5;S.ach={};S.l238q=[];
  check();
  await new Promise(r=>setTimeout(r,80));
  if(!calls.some(c=>c.startsWith('l238_ach')))throw new Error('check did not claim achievement');
  notes.push('ach '+calls.filter(c=>c.startsWith('l238_ach')).join(','));

  if(typeof l118S==='function'){
   l118S().pac=pacNew(1000,1);
   S.l238pac={started:Date.now()-61000,bet:1000};
   L238.pac={started:S.l238pac.started};
   const P=pacG();
   P.fnd=[[0],[1],[2],[3],[4],[5],[6],[7],[8],[9]];
   const shown=l238PacPrize(P);
   notes.push('board prize '+shown);
   if(Math.abs(shown-384.62)>0.01)throw new Error('board prize '+shown);
  }

  L238.q.guitar_day=30000;
  const g0=calls.length;l238GuitarPay(2000);
  if(calls.length!==g0)throw new Error('guitar fired after cap');
  notes.push('guitar capped');

  if(typeof l238ServerRestart!=='function')throw new Error('restart missing');
  notes.push('restart ready');

  window.uiConfirm=async()=>true;
  const I=typeof imvState==='function'?imvState():null;
  if(!I)throw new Error('imvState missing');
  if(!I.market||!I.market.length){if(typeof imvNewMarket==='function')imvNewMarket(I)}
  const buyId=I.market[0]&&I.market[0].id;
  const owned0=(I.owned||[]).length;
  const cash0=S.money,bank0=S.bank||0;
  if(buyId)await A.imvBuy(buyId);
  if(S.money!==cash0||(S.bank||0)!==bank0)throw new Error('rental buy changed balance');
  if((imvState().owned||[]).length!==owned0)throw new Error('rental buy added property');
  notes.push('rental buy blocked');

  const sample=I.market[0]||{id:'own-l238',t:'kit',b:'centro',area:40,cond:40};
  imvState().owned.push(Object.assign({},sample,{id:'own-l238',paid:100000,ten:null,list:false,cond:40}));
  const cash1=S.money,bank1=S.bank||0;
  await A.imvSell('own-l238');
  if(!imvState().owned.some(p=>p.id==='own-l238'))throw new Error('rental sell removed property');
  if(S.money!==cash1||(S.bank||0)!==bank1)throw new Error('rental sell changed balance');
  notes.push('rental sell blocked');

  const cash2=S.money,bank2=S.bank||0;
  for(let d=0;d<5;d++)newDay();
  if(S.money!==cash2||(S.bank||0)!==bank2)throw new Error('5 days changed balance '+cash2+' -> '+S.money+' bank '+bank2+' -> '+S.bank);
  if(!imvState().owned.some(p=>p.id==='own-l238'))throw new Error('property vanished over 5 days');
  notes.push('5 days balance '+S.money);

  const tab=typeof VW.imv==='function'?VW.imv():'';
  if(!/servidor/.test(tab))throw new Error('rental notice missing');
  notes.push('rental notice');

  cd3Reload=function(){};
  const cloud=typeof fix==='function'?fix(JSON.parse(JSON.stringify(S))):JSON.parse(JSON.stringify(S));
  cloud.money=1200;cloud.bank=0;cloud.day=(S.day||1)+3;
  S.money=50000;S.bank=1000;
  if(typeof l37Apply!=='function')throw new Error('l37Apply missing');
  l37Apply(cloud,{at:new Date().toISOString(),day:cloud.day,t:Date.now()});
  if(S.money!==1200)throw new Error('cloud pull restored old balance '+S.money);
  notes.push('cloud pull kept '+S.money);

  S.money=50000;
  window.l43Tok=async()=>({uid:'x',at:'t'});
  window.l43Remote=async()=>({data:JSON.stringify(Object.assign({},cloud,{money:800})),updated_at:new Date().toISOString()});
  window.uiShow=async()=>true;
  L43.paused=1;L43.asked=0;
  await A.l43Now();
  if(S.money!==800)throw new Error('conflict pick cloud restored old balance '+S.money);
  notes.push('conflict cloud kept '+S.money);

  S.money=50000;S.biz=S.biz||{};S.biz.bar=2;
  window.l238Run=async(action)=>{
   if(action==='l238_restart'){
    const seed=typeof def==='function'?def():{money:5000};
    seed.money=5000;seed.biz={bar:0};
    l238ApplyRestart(seed,'rev-restart');
    return {restart:true,money:5000};
   }
   return {};
  };
  await A.reset();
  if(S.money!==5000)throw new Error('restart rolled back to '+S.money);
  if(S.biz&&S.biz.bar)throw new Error('restart kept business');
  notes.push('restart kept 5000');

  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=2000000;S.bank=0;S.pres=0;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  window.l236Refresh=async()=>{L236.q={enabled:true};return L236.q};
  L241.q={enabled:false};
  window.l43Up=async()=>true;
  window.l43Meta=()=>({at:'rev-pres'});
  window.l43Fetch=async()=>({outcome:{ok:true}});
  window.l207SameSession=()=>true;
  await A.pres();
  if(!(S.pres>=1))throw new Error('prestige did not complete, pres '+S.pres+' money '+S.money);
  if(!(S.money<2000000))throw new Error('prestige kept old money '+S.money);
  notes.push('prestige kept '+S.money+' pres '+S.pres);

  S.money=50000;
  if(typeof l51Wipe!=='function')throw new Error('l51Wipe missing');
  l51Wipe('reset-test','x');
  if(!(S.money<50000))throw new Error('world reset rolled back to '+S.money);
  if(S.l51r!=='reset-test')throw new Error('world reset marker missing');
  notes.push('world reset kept '+S.money);

  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=20000;S.bank=0;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  const snap=JSON.parse(JSON.stringify(S));
  if(typeof l232Patch!=='function')throw new Error('l232Patch missing');
  const owner=S;
  const patched=l232Patch(owner,{uid:'x'},snap,{revision:'rev-pay',patch:{money:22000},removed:[],data:Object.assign({},snap,{money:22000})});
  if(!patched||S.money!==22000)throw new Error('server payout patch failed '+S.money);
  const bur=L118_G&&L118_G.bur;
  if(!bur||typeof bur.click!=='function')throw new Error('buraco missing');
  S.cb=1000;
  bur.click('go');
  if(S.money!==22000)throw new Error('buraco charged after server payout, money '+S.money);
  notes.push('buraco refused after payout');

  S.jail=10;S.money=20000;
  A.bail();
  if(S.jail!==0)throw new Error('bail did not free');
  if(!(S.money<20000))throw new Error('bail did not charge');
  notes.push('bail freed');

  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.bank=100000;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  await A.l33AgBuy();
  const toastText=(document.querySelector('#toast')||{}).textContent||'';
  if(/Saldo insuficiente na conta corrente/.test(toastText))throw new Error('imobiliaria showed insufficient balance');
  if(imvAg().buy.on)throw new Error('imobiliaria switch turned on');
  notes.push('imobiliaria notice only');

  S.money=50000;S.stamina=100;S.en=100;S.hu=100;S.th=100;S.jail=0;S.hosp=0;
  const realRandom=Math.random;Math.random=()=>0;
  try{A.fight()}finally{Math.random=realRandom}
  if(S.money!==40000)throw new Error('won fight money '+S.money);
  if(!/sem prêmio em dinheiro/.test(String(S.log&&S.log[0]||'')))throw new Error('fight log '+ (S.log&&S.log[0]));
  notes.push('fight log');
  return {notes,calls:calls.length,loadErrors:0};
 });
 console.log('PASS browser',JSON.stringify(out));
 if(errors.length)console.log('pageerrors',errors.slice(0,5));
 await browser.close();server.close();
})().catch(e=>{console.error(e);server.close();process.exit(1)});
