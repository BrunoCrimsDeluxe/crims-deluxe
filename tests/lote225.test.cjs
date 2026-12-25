const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const {randomUUID}=require('node:crypto');
const html=fs.readFileSync(path.join(__dirname,'../index.html'),'utf8'),js=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const data={enabled:true,authenticated:true,has_save:true,day:20,lv:1,balances:{money:'12345678901234567890.01',bank:'10000',fii:'0',cdb:'0',ccoin:'2',carry:'0',loan:'0'},opening:{},energy:'100',fii_lock:'0',cdb:[],activated_at:'2026-12-25T12:00:00Z',pending_days:0};
function element(){return {hidden:false,disabled:false,value:'',textContent:'',children:[],dataset:{},append(...els){this.children.push(...els)},replaceChildren(){this.children=[]}}}
const elements=new Map(),store=new Map(),requests=[];let failOnce=true;
const doc={getElementById(id){if(!elements.has(id))elements.set(id,element());return elements.get(id)},createElement:element,querySelectorAll(){return []},addEventListener(){},hidden:false};
const localStorage={getItem:k=>store.get(k)||null,setItem:(k,v)=>store.set(k,v),removeItem:k=>store.delete(k)};
const ctx=vm.createContext({document:doc,localStorage,location:{hash:''},window:{addEventListener(){}},URLSearchParams,AbortController,setTimeout,clearTimeout,setInterval:()=>0,crypto:{randomUUID},console,fetch:async(url,opt)=>{
 const name=new URL(url).pathname,json=JSON.parse(opt.body);
 if(name.endsWith('l225_status'))return response(opt.headers.Authorization?data:{enabled:true,authenticated:false});
 if(name.endsWith('l225_statement'))return response([]);
 if(name.endsWith('l225_action')){requests.push(json);if(failOnce){failOnce=false;throw Error('synthetic lost connection')}return response({request_id:json.p_request,verified:true,ok:true,message:'Processado'});}
 throw Error('unexpected route: '+name);
}});
function response(j){return {ok:true,text:async()=>JSON.stringify(j)}}
(async()=>{
 vm.runInContext(js,ctx);
 await new Promise(r=>setTimeout(r,0));
 assert.equal(elements.get('login').hidden,false);
 vm.runInContext("keep({access_token:'synthetic',refresh_token:'synthetic',user:{id:'fixture',email:'fixture@example.invalid'}})",ctx);
 await vm.runInContext('initialize()',ctx);
 assert.equal(elements.get('game').hidden,false);
 assert.equal(vm.runInContext("fmt('12345678901234567890.01')",ctx),'R$ 12.345.678.901.234.567.890,01');
 await vm.runInContext("run('deposit',{amount:'200.50'})",ctx);
 assert.equal(elements.get('retry').hidden,false);
 await vm.runInContext("run(pending().act,pending().args,pending())",ctx);
 assert.equal(elements.get('retry').hidden,true);
 assert.deepEqual(requests[0],requests[1]);
 assert.deepEqual(requests[0].p_args,{amount:'200.50'});
 console.log('L225 simulated frontend: login state, exact currency text, idempotent retry: OK');
})().catch(e=>{console.error(e);process.exitCode=1});
