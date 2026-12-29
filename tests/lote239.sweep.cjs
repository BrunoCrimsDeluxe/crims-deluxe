const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'index.html'));
const server=http.createServer((req,res)=>{res.writeHead(200,{'content-type':'text/html; charset=utf-8'});res.end(html)});
async function boot(page,port){
 await page.goto('http://127.0.0.1:'+port+'/index.html',{waitUntil:'domcontentloaded',timeout:60000});
 await page.waitForFunction(()=>typeof A!=='undefined'&&typeof newDay==='function',{timeout:30000});
 await page.evaluate(()=>{
  window.l43Sess=()=>({uid:'x'});
  window.l232Online=()=>true;
  if(typeof L238!=='undefined'){L238.uid='x';L238.q={enabled:true,claimed:[],crime_day:0,guitar_day:0}}
  window.l238Enabled=()=>true;
  if(typeof L240!=='undefined')L240.q={enabled:true,offers:[],loans:[],inbox:0,sell:[],mint_day:0,mint_cap:400000};
  const prevFetch=window.l43Fetch;
  window.l43Fetch=async(path,opt)=>{
   if(String(path).includes('l240_status'))return L240.q;
   if(String(path).includes('l240_transact'))return {outcome:{skipped:true},data:JSON.stringify(S)};
   return prevFetch?prevFetch(path,opt):{};
  };
  window.uiConfirm=async()=>true;
  window.uiPrompt=async(_m,def)=>def==null?'1000':String(def);
  window.uiShow=async()=>true;
  try{location.reload=function(){}}catch(e){}
  window.cd3Reload=function(){};
  window.__l238snap=JSON.stringify(S);
 });
}
async function restore(page){
 await page.evaluate(()=>{
  const o=JSON.parse(window.__l238snap);
  if(typeof fix==='function'){const n=fix(o);S=typeof l224Wrap==='function'?l224Wrap(n):n}
  else S=o;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=100000;S.bank=100000;
  try{
   if(typeof rpgState==='function')rpgState();
   if(S.relics){S.relics.owned=S.relics.owned||[];if(!S.relics.owned.length&&typeof generateRandomRelic==='function'){const r=generateRandomRelic(1);r.rarity=r.rarity||'comum';S.relics.owned.push(r)}S.relics.equippedIds=S.relics.equippedIds||[]}
   if(typeof imvState==='function'){const I=imvState();if(!I.owned.length){const p=(I.market&&I.market[0])||{id:'sw',t:'kit',b:'centro',area:40};I.owned.push(Object.assign({},p,{id:'sw-own',paid:80000,ten:null,list:false,cond:40}))}}
   if(typeof L17==='function'){const B=L17().bai;B.staff=[0];B.npc=B.npc||{}}
  }catch(e){}
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  window.l43Sess=()=>({uid:'x'});
  window.l232Online=()=>true;
  if(typeof L238!=='undefined'){L238.uid='x';L238.q={enabled:true,claimed:[],crime_day:0,guitar_day:0}}
  window.l238Enabled=()=>true;
  if(typeof L240!=='undefined')L240.q={enabled:true,offers:[],loans:[],inbox:0,sell:[],mint_day:0,mint_cap:400000};
  const prevFetch=window.l43Fetch;
  window.l43Fetch=async(path,opt)=>{
   if(String(path).includes('l240_status'))return L240.q;
   if(String(path).includes('l240_transact'))return {outcome:{skipped:true},data:JSON.stringify(S)};
   return prevFetch?prevFetch(path,opt):{};
  };
  window.uiConfirm=async()=>true;
  window.uiPrompt=async(_m,def)=>def==null?'1000':String(def);
 });
}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const port=server.address().port;
 const browser=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',headless:'new',args:['--no-sandbox','--disable-gpu']});
 const page=await browser.newPage();
 page.on('dialog',d=>d.accept().catch(()=>{}));
 await boot(page,port);
 const names=await page.evaluate(()=>Object.keys(A).filter(k=>typeof A[k]==='function').sort());
 const ALLOW={
 eat:'comida recupera fome e sede, sem retorno em dinheiro',
 sleep:'dormir recupera energia, vida e estresse; a renda do dia pulado fica bloqueada',
 heal:'atendimento recupera vida',
 gym:'treino aumenta força e XP',
 gymBox:'boxe aumenta o nível de luta e XP',
 gymXp:'treino dá XP',
 trainStamina:'condicionamento aumenta estamina e recuperação de energia',
 buyHeatKit:'o kit fica no inventário e só reduz procurado',
 rpgBagExpand:'amplia a mochila',
 rpgBuyPower:'o pergaminho fica no inventário; a revenda local continua bloqueada',
 plan:'o plano barateia o treino e aumenta o ganho de força',
 fight:'a entrada compra a luta e o respeito; o prêmio em dinheiro é bloqueado',
 hsBuy:'a moradia fica com o jogador e melhora o descanso; não há revenda em dinheiro',
 bail:'a fiança tira o jogador da prisão, sem retorno em dinheiro'
};
const offenders=[];
const allowed=[];
 for(const name of names){
  let row=null;
  try{
   await restore(page);
   row=await page.evaluate(async(name)=>{
    if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
    S.money=100000;S.bank=100000;
    if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
    if(typeof l231Settle==='function')try{l231Settle()}catch(e){}
    if(name==='bail')S.jail=10;
    if(name==='l48Lend'||name==='l48Pay'){if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;S.money=200000;if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;window.__loanPosted=0;window.l48Need=()=>true;window.l48Post=async()=>{window.__loanPosted=1;return {valor:50000}}}
    const before=(Number(S.money)||0)+(Number(S.bank)||0);
    const inv0=JSON.stringify(S.inv||{});
    const kits0=S.heatKits||0;
    try{
     const arg=/SellAll/i.test(name)?'comum':(/Sell|Buy|Hire|Fix|Claim|Tab/i.test(name)?'0':0);
     const r=A[name].call(A,arg);
     if(r&&typeof r.then==='function')await Promise.race([Promise.resolve(r).catch(()=>{}),new Promise(res=>setTimeout(res,30))]);
    }catch(e){}
    await new Promise(res=>setTimeout(res,0));
    if(typeof l231Settle==='function')try{l231Settle()}catch(e){}
    const after=(Number(S.money)||0)+(Number(S.bank)||0);
    stuck=[];
    if(typeof L159!=='undefined'&&L159.busy)stuck.push('L159.busy');
    if(typeof L30_QZ!=='undefined'&&L30_QZ)stuck.push('quiz');
    if(document.getElementById('l30-q'))stuck.push('quiz-dom');
    if(typeof L159!=='undefined'&&L159.busy)stuck.push('L159.busy');
    if(stuck.length)return name+' stuck '+stuck.join(',');
    if((name==='l48Lend'||name==='l48Pay')&&(after<before-0.001||window.__loanPosted))return name+' loan moved money or posted '+before+' -> '+after;
    if(after<before-0.001)return name+' '+before+' -> '+after+' wallet '+S.money+' bank '+S.bank;
    if(after===before&&name==='buy'&&JSON.stringify(S.inv||{})!==inv0)return 'FREE buy granted item after refused charge';
    if(after===before&&name==='buyHeatKit'&&(S.heatKits||0)>kits0)return 'FREE buyHeatKit granted item after refused charge';
    return null;
   },name);
  }catch(e){
   await boot(page,port);
   continue;
  }
  if(row){
   if(ALLOW[name])allowed.push(name+': '+ALLOW[name]+' ('+row+')');
   else offenders.push(row);
  }
 }
 await restore(page);
 const day=await page.evaluate(()=>{
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND++;
  S.money=100000;S.bank=100000;
  if(typeof L224_SUSPEND!=='undefined')L224_SUSPEND--;
  const before=S.money+S.bank;
  for(let i=0;i<10;i++){try{newDay()}catch(e){}}
  const after=S.money+S.bank;
  return after<before-0.001?('newDay x10 '+before+' -> '+after+' wallet '+S.money+' bank '+S.bank):null;
 }).catch(e=>'newDay NAVIGATED');
 if(day)offenders.push(day);
 console.log('SWEEP actions',names.length);
 console.log('SWEEP allowed',allowed.length);
 for(const row of allowed)console.log('ALLOWED',row);
 for(const name of Object.keys(ALLOW))if(!allowed.some(r=>r.startsWith(name+':')))console.log('ALLOWED',name+': '+ALLOW[name]+' (sem queda nesta passagem)');
 console.log('SWEEP offenders',offenders.length);
 for(const row of offenders)console.log('OFFENDER',row);
 await browser.close();server.close();
 if(offenders.length)process.exit(2);
 console.log('PASS sweep no unlisted money decreases');
})().catch(e=>{console.error(e);server.close();process.exit(1)});
