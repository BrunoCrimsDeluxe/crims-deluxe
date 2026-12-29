const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const html=fs.readFileSync(path.resolve(__dirname,'../index.html'));
(async()=>{
 const srv=http.createServer((req,res)=>{if(req.url==='/'||req.url==='/index.html'){res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'});res.end(html)}else{res.writeHead(404);res.end()}});
 await new Promise(r=>srv.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+srv.address().port;
 let browser;
 try{
 browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
 const page=await browser.newPage({viewport:{width:1280,height:900}});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 // No actual Supabase login or network operation. A synthetic status is used for rendering only.
 await page.route('**/*',route=>route.request().url().startsWith(url)?route.continue():route.abort());
 await page.goto(url,{waitUntil:'domcontentloaded',timeout:30000});await page.waitForFunction(()=>typeof l233BizCard==='function',{timeout:20000});
 const result=await page.evaluate(()=>{
  const sess={uid:'browser-synthetic',at:'test',rt:'test',exp:Date.now()+3600000};
  l43Sess=()=>sess;l43Tok=async()=>sess;
  const catalog=[{kind:'biz',k:'bar',label:'Bar',base_price:15000,base_income:1200},{kind:'factory',k:'br',label:'Cervejaria',base_price:20000},{kind:'product',k:'lag',label:'Lager',parent:'br',base_price:1500,base_income:220},{kind:'job',k:'jar',label:'Jardineiro',base_income:1000}];
  L233.uid=sess.uid;L233.stamp=Date.now();L233.q={enabled:true,server_time:new Date().toISOString(),catalog,assets:{bar:{level:1,income:7785,due:7785},br:{level:1}},stock:{lag:10},batches:{},xp:{}};
  l233Refresh=async()=>L233.q;
  const tested=[];
  for(const [view,action] of [['neg','l233BizClaim'],['brw','l233FactorySell'],['job','l233JobStart'],['cas','l233DartStart'],['sys','l233Refresh']]){
    V=view;R(1);const el=document.querySelector('#v .l233-card');const b=el?.querySelector('[data-a="'+action+'"]');tested.push({view,visible:!!el,control:!!b,width:el?.clientWidth,scrollWidth:el?.scrollWidth});
  }
  return {tested,title:document.title};
 });
 assert.ok(Number(String(result.title).match(/v(\d+)/)[1])>=233);for(const t of result.tested){assert.ok(t.visible&&t.control,JSON.stringify(t));assert.ok(t.scrollWidth<=t.width+2,JSON.stringify(t))}
 await page.setViewportSize({width:390,height:844});
 const mobile=await page.evaluate(()=>{V='brw';R(1);let el=document.querySelector('#v .l233-card');return {width:el.clientWidth,scrollWidth:el.scrollWidth}});assert.ok(mobile.scrollWidth<=mobile.width+2,JSON.stringify(mobile));
 console.log('PASS: desktop five actual HTML views, mobile industry card, all controls rendered; page errors:',JSON.stringify(errors.slice(0,5)));
 }finally{if(browser)await browser.close();await new Promise(r=>srv.close(r))}
})().catch(e=>{console.error(e);process.exitCode=1});
