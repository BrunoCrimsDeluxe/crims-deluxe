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
 await page.waitForFunction(()=>typeof A!=='undefined'&&typeof l142Faint==='function'&&typeof l30QuizEnd==='function',{timeout:30000});
 const out=await page.evaluate(async()=>{
  const notes=[];
  window.l43Sess=()=>({uid:'x'});
  window.l232Online=()=>true;
  let confirmText='';
  window.uiConfirm=async(msg)=>{confirmText=String(msg||'');return true};
  const owned=[];
  window.l239Refresh=async()=>{L239.q={enabled:true,catalog:[{k:'kit-per',t:'kit',b:'per',area:30,price:81900,need_lv:1,rent_hour:20475,payback_h:4},{k:'mans-jar',t:'mans',b:'jar',area:500,price:13125000,need_lv:8,rent_hour:273437.5,payback_h:48}],owned:owned.slice(),rent_day:0,rent_cap:1000000};return L239.q};
  window.l239Transact=async(action,item)=>{
   if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
   try{
   if(action==='l239_imv_buy'){if(owned.some(p=>p.k===item))throw new Error('second type');owned.push({id:item+'-1',k:item,paid:81900,cond:100,lv:0,sale:57330,rent_hour:20475,occupied:true});S.money-=81900;return {id:item+'-1',paid:81900}}
   if(action==='l239_imv_claim'){S.money+=1000;return {rent:1000}}
   if(action==='l239_imv_sell'){const i=owned.findIndex(p=>p.id===item);if(i>=0)owned.splice(i,1);S.money+=57330;return {sale:57330}}
   if(action==='l239_imv_fix'){return {cost:100}}
   return {};
   }finally{if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--}
  };
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=200000;S.bank=0;S.lv=5;S.hp=0;S.en=100;S.hu=100;S.th=100;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  if(typeof L141!=='undefined'){L141.pl=L141.pl||{x:0,y:0,dir:'u'};L141.cam=L141.cam||{x:0,y:0}}
  if(typeof L142!=='undefined')L142.foes=L142.foes||[];
  l142Faint({T:['Bandido']});
  if(S.hp!==30)throw new Error('faint did not restore hp '+S.hp);
  notes.push('faint hp '+S.hp);
  S.jail=0;S.heat=80;S.money=200000;
  if(typeof L144!=='undefined')L144.pol=L144.pol||[];
  l144Busted();
  if(!(S.heat<80))throw new Error('busted did not lower heat');
  notes.push('busted heat '+S.heat);
  S.hp=1;S.hosp=0;S.money=200000;
  hurt(5);
  if(!(S.hosp>0))throw new Error('hurt did not hospitalize');
  if(!/Hospitalizado|UTI|intern/i.test(String((S.log||[]).slice(0,3).join(' '))))throw new Error('hospital log missing '+(S.log&&S.log[0]));
  notes.push('hospital');
  const en0=S.en;
  S.money=0;
  A.conq((typeof DIS!=='undefined'&&DIS[1]&&DIS[1][0])||'cen');
  if(S.en!==en0)throw new Error('conq spent energy without money check path');
  notes.push('conq energy '+S.en);
  l30Quiz(0.1,'teste');
  l30QuizEnd(false,null);
  await new Promise(r=>setTimeout(r,1700));
  if(document.getElementById('l30-q')||L30_QZ)throw new Error('quiz overlay stuck');
  notes.push('quiz closed');
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=200000;S.lv=5;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  await l239Refresh(true);
  await A.imvBuy('kit-per');
  if(!owned.length)throw new Error('buy did not own');
  if(!/Preço:/.test(confirmText)||!/Aluguel:/.test(confirmText)||!/Retorno efetivo:/.test(confirmText)||!/Teto diário:/.test(confirmText)||!/70%/.test(confirmText))throw new Error('confirm missing fields '+confirmText);
  await A.imvBuy('kit-per');
  if(owned.length!==1)throw new Error('second kitnet bought');
  notes.push('buy');
  const before=S.money;
  await A.l239Claim();
  if(!(S.money>before))throw new Error('rent not credited');
  notes.push('rent');
  owned[0].cond=40;owned[0].occupied=false;
  const vac=S.money;
  await A.l239Claim();
  if(S.money<vac)throw new Error('vacancy reduced wallet');
  notes.push('vacancy');
  await A.imvSell(owned[0]&&owned[0].id||'kit-per-1');
  if(owned.length)throw new Error('sell kept property');
  notes.push('sell');
  const bank=S.bank;
  await A.l33AgBuy();
  if(S.bank!==bank)throw new Error('imobiliaria charged');
  notes.push('imobiliaria hidden');
  const html=VW.imv();
  if(!/retorno em 4 h/.test(html))throw new Error('payback missing');
  if(!/limitado pelo teto/.test(html))throw new Error('cap payback missing');
  if(/data-p="kit-per"/.test(html) && owned.some(p=>p.k==='kit-per'))throw new Error('owned kit still buyable');
  notes.push('payback shown');
  return {notes};
 });
 assert.equal(errors.filter(e=>/constant|Assignment/i.test(e)).length,0,errors.join(' | '));
 console.log('PASS browser',JSON.stringify(out));
 await browser.close();server.close();
})().catch(e=>{console.error(e);server.close();process.exit(1)});
