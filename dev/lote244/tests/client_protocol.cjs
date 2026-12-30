const fs=require('fs'),vm=require('vm'),assert=require('assert/strict');
let uid='u1',calls=[],result=[],money=[];
const h={id:'hand',seq:7,done:0,l244:true,md:1,stock:[0],waste:[],tab:[[],[],[],[],[],[],[]],fnd:[[],[],[],[]],bet:100,pass:1,paid:0,started:Date.now()-70000};
const c=vm.createContext({console,Date,Math,Object,Number,String,Array,Promise,Error,CD3_SLOT:1,toast:()=>{},log:()=>{},esc:String,M:String,l43Sess:()=>({uid}),l43Tok:async()=>({uid,at:'token'}),l43Fetch:async(path,o)=>{calls.push([path,o.b]);const v=result.shift();if(v instanceof Error)throw v;return v},l243Run:async(...args)=>{money.push(args);return {hand:{...h,done:1}}},l118Body:()=>null,L118:{g:'pac'},l118Sal:()=>{},l118Ask:()=>{},l118Open:()=>{},l118S:()=>({}),pacG:()=>null,pacDrop:()=>false,pacEnd:()=>{},pacRender:()=>{},pacStock:()=>{},pacRules:()=>'',pacAuto:()=>{},pacMd:()=>1,pacCount:()=>0,pacFndOK:()=>false,pacR:()=>0,pacSu:()=>0,pacTap:()=>{},PAC_MODE:{},l238PacWait:()=>0,l238PacHud:()=>{},l238PacPrize:()=>0,L118_G:{pac:{click:()=>{},render:()=>{}}},l15Bet:()=>100,S:{money:1000},l238Run:async(...args)=>{money.push(args);return {}},L243_LABELS:{},l232Why:e=>e.message,L81_LOG:[]});
vm.runInContext(fs.readFileSync('lote244/dev/lote244/pacience244.js','utf8'),c);
(async()=>{
 c.l244PContext();result.push({hand:h,legacy:false,server_time:Date.now()});await c.l244PLoad();
 assert.equal(c.pacG().id,'hand');assert.equal(JSON.stringify(calls[0][1]),JSON.stringify({p_slot:1}));
 result.push({hand:{...h,seq:8,waste:[8],stock:[]},stale:false});assert.equal(await c.l244PMove('stock'),true);
 assert.equal(calls[1][0],'/rest/v1/rpc/pacience_move');assert.equal(calls[1][1].p_seq,7);assert.equal(calls[1][1].p_move,'stock');assert.equal(Object.keys(calls[1][1]).length,4);
 assert.equal(c.pacG().seq,8);
 result.push({hand:{...h,seq:9,done:1},legacy:false});await c.l244PMoney('l244_pac_end',null,'hand');
 assert.equal(money[0][0],'l244_pac_end');assert.equal(money[0][1],null);assert.equal(money[0][2],'hand');
 await c.l238Run('l238_ach',null,'cr25',true);assert.equal(money[1][0],'l244_ach');
 await c.l238Run('l238_ach',null,'lv5',true);assert.equal(money[2][0],'l238_ach');
 uid='u2';assert.equal(c.pacG(),null);
 console.log('PASS: server load, move intention only, canonical sequence, payout without count, proof-based achievement routing, account isolation');
})().catch(e=>{console.error(e);process.exitCode=1});
