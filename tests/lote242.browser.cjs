const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const puppeteer=require('puppeteer-core');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'index.html'));
const server=http.createServer((req,res)=>{res.writeHead(200,{'content-type':'text/html; charset=utf-8'});res.end(html)});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await puppeteer.launch({executablePath:'/usr/bin/google-chrome',headless:'new',args:['--no-sandbox','--disable-gpu']});
 const page=await browser.newPage();
 await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'domcontentloaded',timeout:60000});
 await page.waitForFunction(()=>typeof A!=='undefined'&&typeof l242Run==='function',{timeout:30000});
 const notes=await page.evaluate(async()=>{
  const notes=[];
  window.l43Sess=()=>({uid:'p',at:'t'});
  window.l43Tok=async()=>({uid:'p',at:'t'});
  window.l207SameSession=()=>true;
  window.l43Up=async()=>true;
  window.l43Meta=()=>({at:'rev'});
  L242.q={enabled:true,paid:0,cap:40000};
  window.l43Fetch=async(path)=>{
   if(String(path).includes('l242_status'))return L242.q;
   if(String(path).includes('l242_transact')){
    const next=JSON.parse(JSON.stringify(S));
    next.money=Number(S.money)+500;
    return {outcome:{money:500,cards:['f1'],xp:0},data:JSON.stringify(next),revision:'rev2',patch:{money:next.money},removed:[]};
   }
   return {};
  };
  S.lv=1;S.money=5000;
  async function play(action,item){
   const before=Number(S.money);
   const out=await l242Run(action,item);
   if(!out||!(Number(out.money)>0))throw new Error(action+' sem premio');
   S.money=before+Number(out.money);
   notes.push(action+' '+S.money);
  }
  const chest=await l242Run('l242_chest','chest');
  if(!chest||!(Number(chest.money)>0))throw new Error('bau sem premio '+JSON.stringify(chest)+' on '+l242On()+' fetch '+typeof l43Fetch);
  S.money=5000+Number(chest.money);
  notes.push('chest '+S.money);
  await play('l242_mini','pesca');
  await play('l242_rpg','1');
  await play('l242_bball','win');
  await play('l242_fight','fight');
  save();
  const raw=localStorage[typeof K!=='undefined'?K:'crims3_1'];
  const kept=JSON.parse(raw||'{}');
  if(!(Number(kept.money)>5000))throw new Error('premio nao ficou no save local '+kept.money);
  notes.push('saved '+kept.money);
  return notes;
 });
 console.log('PASS browser', JSON.stringify(notes));
 await browser.close(); server.close();
})().catch(e=>{console.error(e);server.close();process.exit(1)});
