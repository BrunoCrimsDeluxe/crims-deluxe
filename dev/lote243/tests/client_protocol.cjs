const fs=require('fs'),vm=require('vm'),assert=require('assert/strict');
let calls=[],responses=[],uid='test-user',map=new Map();
const ctx=vm.createContext({console,Map,Date,Promise,Number,JSON,String,Array,Error,setTimeout:(f)=>f(),
 localStorage:{getItem:k=>map.get(k)||null,setItem:(k,v)=>map.set(k,v),removeItem:k=>map.delete(k)},
 l43Fetch:async (path,o)=>{calls.push([path,o]);const r=responses.shift();if(r instanceof Error)throw r;return r;},
 l43Sess:()=>({uid}),l207SameSession:s=>s.uid===uid,l232Why:e=>e.message,A:{},VW:{sys:()=>'',bco:()=>'',bol:()=>''},bjView:()=>'',l43Up:async()=>true,L43:{},CD3_SLOT:1,
 l242Decimal:v=>String(Number(v)),ADMIN_ACTIONS:new Set(),L81_LOG:[]});
vm.runInContext(fs.readFileSync('lote243/dev/lote243/central243.js','utf8'),ctx);
const run=async()=>{
 const p='/rest/v1/rpc/l238_transact', b={p_request:'p1',p_slot:1,p_action:'test'};
 responses.push(Object.assign(new Error('timeout'),{net:1}),{revision:'x',outcome:{},duplicate:true});
 await ctx.l43Fetch(p,{b});assert.equal(calls[0][0],'/rest/v1/rpc/economy_transact');assert.equal(calls[1][1].b.p_request,'p1');assert.equal(ctx.l243Pending(uid,1).p_request,'p1');
 assert.equal(await ctx.l43Up(false),false);
 await assert.rejects(ctx.l43Fetch(p,{b:{...b,p_request:'p2'}}),/ECON_PENDING/);
 ctx.l243ClearIf(uid,1,'p1');assert.equal(ctx.l243Pending(uid,1),null);
 responses.push(Object.assign(new Error('timeout'),{net:1}),Object.assign(new Error('auth'),{st:401}));
 await assert.rejects(ctx.l43Fetch(p,{b:{...b,p_request:'p3'}}));assert.equal(ctx.l243Pending(uid,1).p_request,'p3');
 ctx.l243ClearIf(uid,1,'p3');
 responses.push(Object.assign(new Error('invalid'),{st:400}));await assert.rejects(ctx.l43Fetch(p,{b:{...b,p_request:'p4'}}));assert.equal(ctx.l243Pending(uid,1),null);
 responses.push({revision:'x',outcome:{}});await ctx.l43Fetch(p,{b:{...b,p_request:'p5'}});assert.equal(ctx.l243Pending(uid,1),null);
 assert.equal(ctx.l243Amount('10.23'),10.23);assert.equal(ctx.l243Amount('-2'),null);assert.equal(ctx.l243Amount('1.001'),null);
 console.log('PASS: route, same UUID after timeout, duplicate retained, block pending save, block new request, ambiguous auth retained, reject definitive, clear success, decimal validation');
};run().catch(e=>{console.error(e);process.exitCode=1});
