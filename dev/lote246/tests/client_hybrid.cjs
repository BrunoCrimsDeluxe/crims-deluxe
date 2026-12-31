const vm=require("vm"),fs=require("fs"),assert=require("assert");
const code=fs.readFileSync("lote246/dev/hybrid246.js","utf8");
const calls=[],messages=[],storage=new Map(),s={money:5000,bank:200,l16:{casa:{own:0}},l24:{rest:{list:[],bill:[],log:[]}},l208Pool:{}};
let uid="tester",online=true;
const ctx={S:s,CD3_SLOT:1,Date,Math,Number,Promise,JSON,Set,Proxy,Reflect,console,
 l43Sess:()=>online?{uid}:null,l245Online:()=>online,L224_SUSPEND:0,
 localStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v)},
 l231Uuid:()=>"test-protocol",l227T:(tag,x)=>x,l245Bind:(k,fn)=>ctx.A[k]=fn,A:{},VW:{sys:()=>"",bco:()=>""},
 l243Pending:()=>null,l243Run:async(a,b,c,d)=>{calls.push([a,b,c,d]);return a==="l246_hybrid"?{money:2500,daily_cap:1e5,daily_used:5000,entries:JSON.parse(c).map(x=>({requested:x[1],paid:x[1]}))}:a==="l246_pool_start"?{id:"paid-game",bet:500}:a==="l246_pool_end"?{money:950,win:true}:{cost:60}},
 L243:{},L43:{},L232:{},L238:{},L243_LABELS:{},L81_LOG:[],toast:x=>messages.push(x),M:x=>String(x),R:()=>{},save:()=>{},setInterval:()=>0,setTimeout:fn=>fn(),l232Why:e=>String(e),l245Panel:()=>"",
 l24RestPrice:(r,b)=>b*2,l24RestGen:()=>{},L24:()=>s.l24,L16:()=>s.l16,FRIDGE:[["san","🥪","Sanduíche",60,{hu:30}]],HS:[["kit","Kitnet",80000]],l24RestCur:()=>null,l24RestItems:()=>[],l24RestInside:()=>"",l24RestList:()=>"",l147Buy:()=>{},l208New:()=>{},l208Settle:()=>{},l208Solo:()=>s.l208Pool.game,l208Local:()=>s.l208Pool,l208Rack:()=>({winner:null}),l208Hud:()=>{},L208UI:{},l15Bet:()=>500,l43Tok:async()=>({uid,at:"fake"}),l43Fetch:async()=>({cap:1e5,used:0,pool:null}),uiConfirm:async()=>true,l22CampRes:()=>{}};
vm.createContext(ctx);vm.runInContext(code,ctx);
(async()=>{
 ctx.l227T("mapa__l200Delivery",s).money+=5000;assert.equal(s.money,5000);
 ctx.l227T("mapa__l200Capture",s).money-=2500;assert.equal(s.money,5000);
 assert.equal(vm.runInContext("L246.queue.length",ctx),2);
 await ctx.l246Flush();assert.equal(calls[0][0],"l246_hybrid");assert.deepEqual(JSON.parse(calls[0][2]),[["mapa__l200Delivery",5000],["mapa__l200Capture",-2500]]);assert.equal(calls[0][3],"test-protocol");assert.equal(vm.runInContext("L246.queue.length",ctx),0);
 await ctx.A.hsEat("san");assert.equal(calls[1][2],"fridge:san");
 await ctx.l208New();assert.equal(calls[2][0],"l246_pool_start");assert.equal(s.l208Pool.game.l246Id,"paid-game");
 ctx.l227T("rpg__rpgVictory",s).money+=300;uid="other";ctx.l246Context();assert.equal(vm.runInContext("L246.queue.length",ctx),0);
 uid="tester";ctx.l246Context();assert.equal(vm.runInContext("L246.queue.length",ctx),1);
 online=false;ctx.l227T("mapa__l200Delivery",s).money+=5000;assert.equal(s.money,10000);
 console.log("PASS: carteira não muda localmente, fila por conta, protocolo estável, geladeira, aposta antes da partida, modo offline.");
})().catch(e=>{console.error(e);process.exit(1)});
