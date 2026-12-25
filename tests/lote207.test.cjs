const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(__dirname+'/../index.html','utf8');
let count=0;
for(const file of ['index.html','lista.html'])for(const m of fs.readFileSync(__dirname+'/../'+file,'utf8').matchAll(/<script\b[^>]*>([\s\S]*?)<\/script\s*>/gi)){if(m[1].trim()){new vm.Script(m[1],{filename:file});count++}}
for(const f of fs.readdirSync(__dirname+'/../dev').filter(x=>x.endsWith('.js'))){new vm.Script(fs.readFileSync(__dirname+'/../dev/'+f,'utf8'),{filename:f});count++}
assert(Number(html.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)?.[1])>=208);assert(html.includes('L81_LOG.unshift(["Lote 207"'));console.log('PASS: '+count+' scripts HTML/JS valid syntax (index, lista, dev)');
const take=(a,b)=>{let i=html.indexOf(a);assert(i>=0,a);let j=html.indexOf(b,i);assert(j>i,b);return html.slice(i,j)};
let calls=[],sess=null,meta={},handler=()=>Promise.resolve({ok:true,status:200,text:async()=>'[]'}),saved=0,release;
const ctx={window:{},S:{},queueMicrotask,save(){},AbortController,setTimeout,clearTimeout,Date,console,fetch:(...a)=>{calls.push(a);return handler(...a)},L43_KEY:'mock',L43_URL:'https://mock.invalid',L43_SK:'s',L43_MK:'m',L43:{busy:0,last:'',paused:0},l43Sess:()=>sess,l43Set:(k,v)=>{if(k==='s')sess=v;else meta=v},l43Meta:()=>meta,l43Err:(_,n)=>'HTTP '+n,L43_VER:'v207',CD3_SLOT:1,l43Json:()=>JSON.stringify({day:2,lv:1,money:20}),l43Strip:s=>s,l43Remote:async()=>null,l37Apply:()=>saved++,fix:x=>x,l37Sane:x=>x,l43Ask(){},L148:{},L141:{on:true,pl:{x:1,y:2}},l148Me:()=>sess,l148Data:()=>({dir:'d'})};
vm.createContext(ctx);
const run=s=>vm.runInContext(s,ctx);
run(fs.readFileSync(__dirname+'/../dev/lote227/cliente227.js','utf8')+';l227Recibo=async()=>{}');run(fs.readFileSync(__dirname+'/../dev/lote224.js','utf8'));
run(take('async function l43Fetch(path,o={})','function l43SafeErr')+take('function l43SafeErr','function l43Json()')+take('async function l43Up(force)','function l43Desc')+take('async function l43Pull(s)','/* decide entre')+take('function l43Flush()','document.addEventListener("visibilitychange",()=>{if(document.hidden)l43Flush()')+take('async function l148Ping()','async function l148Load()'));
const res=(body,status=200)=>({ok:status>=200&&status<300,status,text:async()=>body});
const session=(uid='u',expired=false)=>({uid,at:'a'+uid,rt:'r'+uid,exp:Date.now()+(expired?-1000:60000)});
(async()=>{
 handler=async(_u,{signal})=>({ok:true,status:200,text:()=>new Promise((_,rej)=>signal.aborted?rej(new Error('abort')):signal.addEventListener('abort',()=>rej(new Error('abort')),{once:true}))});
 await assert.rejects(run('l43Fetch("/hang",{timeoutMs:100})'),e=>e.net===1&&/demorou/.test(e.message));await new Promise(r=>setTimeout(r,150));
 const ac=new AbortController();ctx.ext=ac.signal;const pending=run('l43Fetch("/cancel",{signal:ext})');ac.abort();await assert.rejects(pending,e=>e.cancelled===true);
 handler=async()=>res('<html>bad</html>');await assert.rejects(run('l43Fetch("/bad")'),/Resposta inválida/);handler=async()=>res('',204);assert.equal(await run('l43Fetch("/empty")'),null);console.log('PASS: response body timeout, caller cancellation, malformed JSON, valid 204');
 sess=session('u',true);calls=[];handler=()=>new Promise(r=>release=r);
 const a=run('l43Tok()'),b=run('l43Tok()');assert.equal(calls.length,1);release(res(JSON.stringify({access_token:'next',refresh_token:'nextrefresh',expires_in:3600,user:{id:'u'}})));assert.equal((await a).at,'next');assert.equal((await b).at,'next');
 sess=session('u',true);const old=run('l43Tok()');sess=session('v');release(res(JSON.stringify({access_token:'wrong',refresh_token:'wrong',user:{id:'u'}})));assert.equal(await old,null);assert.equal(sess.uid,'v');
 sess=session('u',true);const expired=run('l43Tok()');sess=session('v');release(res('{"message":"invalid"}',401));await assert.rejects(expired);assert.equal(sess.uid,'v');console.log('PASS: single-flight refresh, stale success and rejection cannot alter next account');
 sess=session();handler=()=>new Promise(r=>release=r);const first=run('l43Up(true)'),second=run('l43Up(true)');assert.equal(await second,false);await Promise.resolve();release(res('[]'));assert.equal(await first,false);assert.equal(ctx.L43.last,'');assert.equal(ctx.L43.busy,0);
 handler=async()=>res('[{"updated_at":"confirmed"}]');assert.equal(await run('l43Up(true)'),true);assert.equal(meta.at,'confirmed');
 ctx.L43.last='';handler=()=>new Promise(r=>release=r);run('l43Flush()');assert.equal(ctx.L43.last,'');assert.equal(ctx.L43.busy,1);assert.equal(await run('l43Up(true)'),false);release(res('[]'));await new Promise(r=>setImmediate(r));assert.equal(ctx.L43.last,'');assert.equal(ctx.L43.busy,0);
 handler=async()=>res('[{"updated_at":"flush"}]');run('l43Flush()');await new Promise(r=>setImmediate(r));assert.equal(meta.at,'flush');assert(ctx.L43.last);console.log('PASS: serial saves, missing acknowledgement does not mark successful, flush only confirms after server response');
 // Test final implementation of the own-save query (no fallback to other account).
 run(take('l43Remote=async function(s,cols)','/* saves deste aparelho'));
 handler=async()=>res('[{"user_id":"other","updated_at":"x"},{"user_id":"u","updated_at":"y"}]');assert.equal((await run('l43Remote(l43Sess())')).updated_at,'y');handler=async()=>res('[{"user_id":"other","updated_at":"x"}]');assert.equal(await run('l43Remote(l43Sess())'),null);
 calls=[];handler=()=>new Promise(r=>release=r);const ping=run('l148Ping()');await run('l148Ping()');assert.equal(calls.length,1);release(res('null'));await ping;handler=async()=>res('null');await run('l148Ping()');assert.equal(calls.length,2);ctx.L141.on=false;await run('l148Ping()');assert.equal(calls.length,2);console.log('PASS: account-filtered save and map presence single-flight, releases on completion, stops when map closed');
 // Run the actual retry wrapper, asserting that an account switch never replays an operation.
 ctx.delayFetch=()=>Promise.reject(Object.assign(new Error('HTTP 401'),{st:401}));run('l43Fetch=(...args)=>delayFetch(...args)');
 run(take('{const _f=l43Fetch;l43Fetch=async function(path,o){o=o||{};const original','/* depois de uma alteração do admin'));
 sess=session('u');let reject,count2=0;ctx.delayFetch=()=>{count2++;return new Promise((_,r)=>reject=r)};const mutation=run('l43Fetch("/rest/v1/rpc/test",{m:"POST",tok:"au"})');sess=session('v');reject(Object.assign(new Error('401'),{st:401}));await assert.rejects(mutation);assert.equal(count2,1);assert.equal(sess.uid,'v');console.log('PASS: unauthorized update not replayed under another account');
})().catch(e=>{console.error(e);process.exitCode=1});
