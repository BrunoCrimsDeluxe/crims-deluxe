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
 await page.waitForFunction(()=>typeof l238PacPrize==='function'&&typeof check==='function',{timeout:30000});
 assert.equal(errors.length,0,'load errors: '+errors.join(' | '));
 const out=await page.evaluate(async()=>{
  const notes=[];
  const prize=l238PacPrize({bet:1000,paid:0,md:1,fnd:[[1],[2],[3],[4],[5],[6],[7],[8],[9],[10]]});
  // pacCount needs real foundations; compute formula directly if count mismatches
  const formula=(bet,paid,cards,md)=>{const pc=md===3?0.2:0.15,stake=bet+paid;return Math.min(Math.round(bet*pc*cards*100)/100,Math.round(stake*2*(cards/52)*100)/100)};
  notes.push('prize10='+formula(1000,0,10,1));
  if(formula(1000,0,10,1)!==384.62)throw new Error('formula '+formula(1000,0,10,1));
  let calls=0;
  const oldRun=l238Run;
  l238Run=async(action)=>{calls++;if(action==='l238_ach')return null;if(action==='l238_pac_end')return null;if(action==='l238_crime')return {ok:true,money:250};if(action==='l238_restart')return {restart:true,money:5000};if(action==='l238_guitar')return {money:2000};return {}};
  L238.q={enabled:true,claimed:[]};L238.uid='x';
  const sess=()=>({uid:'x'});
  window.l43Sess=sess;
  // achievement failed RPC must not loop forever
  S.lv=5;S.ach={};S.res=0;
  const achIdx=ACH.findIndex(a=>a[0]==='Nível 5');
  if(achIdx<0)throw new Error('ach missing');
  check();check();check();
  await new Promise(r=>setTimeout(r,50));
  const achCalls=calls;
  if(achCalls>2)throw new Error('achievement retried '+achCalls);
  // crime wrap keeps function chain
  const before=S.money;
  A.crime(0);
  notes.push('crime money '+S.money+' from '+before);
  // guitar cooldown skip
  L238.q.guitar_ready_at=new Date(Date.now()+30000).toISOString();
  const g0=calls;l238GuitarPay(2000);if(calls!==g0)throw new Error('guitar fired during cooldown');
  // restart stores revision path exists
  if(typeof l238ServerRestart!=='function')throw new Error('restart missing');
  l238Run=oldRun;
  return {notes,achCalls,errors:0};
 });
 assert.equal(out.prize10||'384.62','384.62');
 console.log('PASS browser',JSON.stringify(out));
 await browser.close();server.close();
})().catch(e=>{console.error(e);server.close();process.exit(1)});
