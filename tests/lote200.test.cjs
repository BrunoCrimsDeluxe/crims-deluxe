const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const M=Object.create(Math);let random=.99;M.random=()=>random;
let drv=false,car={x:500,y:500,policial:true},p={ronda:true,patente:50,presos:0,bandidoNoCarro:false,marcacao:false};let saves=0;
const make=(i,cr,me,lei,cop=false)=>({x:550,y:500,dir:1,hz:true,ai:{i,nm:"Teste "+i,cr,me,lei,fu:0,cop,st:"andar"}});
const honest=make(0,.18,.25,.7),sus=make(1,.8,.8,.3),cop=make(2,.9,.95,.1,true),market=make(3,.65,.8,.1),law=make(4,.6,.2,.85);
const foe={ty:"trafic",T:["Bandido",1,0],x:500,y:450,st:"idle",cd:1},ally={...foe,ally:true};
const dom={head:{appendChild(){}},createElement(){return{dataset:{},setAttribute(){},addEventListener(){},remove(){}}}};
const c={console,Math:M,Date,window:{innerWidth:390,innerHeight:730},document:dom,S:{money:10000,heat:0,policia:p},L141:{on:true,pl:{x:500,y:500},npcs:[honest,sus,cop,market,law]},L146:{},L141_D:[[0,0,"Morro"]],L141_P:[{k:"del",dx:600,dy:600}],L141_WX:8700,L141_WY:8700,L141_ST:1650,L141_RW:450,L141_B:1200,L142:{foes:[foe,ally]},L183:{rad:null},L195_BL:{run:null},L81_LOG:[],l144St:()=>({car,drv}),l195Pol:()=>p,l183Proj:(x,y)=>({x,y,h:true}),l183LX:x=>x,l183LY:y=>y,l183SW:()=>40,l183Clear:()=>true,l141Hit:()=>false,l183Take:n=>{n.ai.ctl=1},l183Release:n=>{n.ai.ctl=0;n.ai.st="andar";n.ai.hid=0},l183Say(){},l183Minds(){},l183RadClose(){},l183RadOpen(){},l141Step(){},l141Close(){},l142Faint(){},l142Say(){},l141O:i=>450+i*1650,l141Night:()=>true,toast(){},l141Msg(){},log(){},save(){saves++},esc:s=>s};
vm.createContext(c);vm.runInContext(fs.readFileSync(__dirname+"/../dev/cidadaos200.js","utf8"),c);const run=s=>vm.runInContext(s,c);
const html=fs.readFileSync(__dirname+'/../index.html','utf8');
const hit=html.match(/function l183NpcAt\(wx,wy\)\{[^\n]+\}/)[0];vm.runInContext(hit,c);
run('l200Rebind()');assert.equal(run('l200Eligible(L141.npcs[0])'),false);assert.equal(run('l200Eligible(L141.npcs[1])'),true);assert.equal(run('l200Eligible(L141.npcs[2])'),true);assert.equal(run('l200Eligible(L141.npcs[3])'),true);assert.equal(run('l200Eligible(L141.npcs[4])'),false);
assert(run('l201Citizen(L141.npcs[0])&&l201Citizen(L141.npcs[2])'));assert.equal(run('l201Citizen({x:550,y:500,ai:{i:9}})'),false);
run('L141.npcs[0].ai.cr=1;L141.npcs[0].ai.me=.54');assert(!run('l200Eligible(L141.npcs[0])'));run('L141.npcs[0].ai.cr=.18;L141.npcs[0].ai.me=.25');
// Crosswalk flag belongs to NPC movement, not to the AI crime score.
honest.cr=1;honest.x=540;honest.y=510;assert.equal(run('l183NpcAt(540,482)'),honest);assert(!run('l200Eligible(L141.npcs[0])'));honest.cr=null;honest.x=550;honest.y=500;
c.L141.el={appendChild(e){this.last=e}};run('l200Rad(L141.npcs[0])');assert(c.L141.el.last.innerHTML.includes('Prisão indevida'));assert(!/data-cid="prender" disabled/.test(c.L141.el.last.innerHTML));run('l183RadClose()');delete c.L141.el;
console.log('PASS: sidewalk/crosswalk hit test, police radial can arrest honest citizen, both crime indicators required');
run('l200Start(L141.npcs[1])');assert.equal(run('L200_C.case'),null);assert.equal(p.bandidoNoCarro,true);assert.equal(sus.x,-9999);assert.equal(p.cidadaoDetido.i,1);
run('l200Start(L141.npcs[3]);l200Delivery()');assert.equal(p.l205Custody.length,2);assert.equal(c.S.money,10000);assert.equal(p.presos,0);
car.x=600;car.y=600;drv=true;assert.equal(run('l200Delivery()'),true);assert.equal(p.presos,2);const paid=c.S.money;assert.equal(paid,20000);assert.equal(run('l200Delivery()'),false);assert.equal(c.S.money,paid);assert.equal(p.bandidoNoCarro,false);console.log('PASS: surrender, multiple detainees, vehicle-only delivery, idempotent reward');
drv=false;car.x=500;car.y=500;random=0;market.x=550;market.y=500;market.ai.hid=0;market.ai.st="andar";c.L141.pl={x:500,y:500};run('l200Start(L141.npcs[3])');assert.equal(run('L200_C.case.phase'),'chase');assert.equal(market.ai.l200Hold,1);
run('for(let i=0;i<20;i++)l200CaseStep(.05)');assert.notEqual(market.x,550);c.L141.pl={x:market.x-10,y:market.y};run('l200CaseStep(.05)');assert(run('L200_C.case?.phase==="escort"||l205Custody(l195Pol()).length>0'));if(run('L200_C.case?.phase')==='escort'){car.x=market.x;car.y=market.y;run('l200CaseStep(.05)')}assert.equal(p.bandidoNoCarro,true);console.log('PASS: actual fleeing citizen moves, catch and transfer');
car.x=600;car.y=600;drv=true;run('l200Delivery()');drv=false;random=0;honest.ai.cr=.9;honest.ai.lei=.1;honest.x=620;honest.y=600;c.L141.pl={x:600,y:600};run('l200Start(L141.npcs[0]);L200_C.case.elapsed=36;l200CaseStep(.05)');assert.equal(run('L200_C.case'),null);assert(!honest.ai.hid);assert(!honest.ai.l200Hold);console.log('PASS: timeout restores NPC');
// Innocent citizens can be arrested; penalty at capture (not command), persisted through delivery.
random=.99;honest.ai.cr=.2;honest.ai.me=.3;honest.x=620;honest.y=600;
const bals=c.S.money;run('l200Start(L141.npcs[0])');assert.equal(run('L200_C.case'),null);assert.equal(c.S.money,bals-2500);
assert.equal(p.cidadaoDetido.justa,false);assert.equal(p.cidadaoDetido.penalty,2500);
run('L200_C.case=null;L205_DETAINED.clear();l200Rebind()');assert.equal(c.S.money,bals-2500);assert.equal(run('L200_C.case'),null);assert.equal(p.l205Custody.length,1);assert(honest.ai.hid);
drv=true;run('l200Delivery()');assert.equal(c.S.money,bals-2500);assert(!run('l200Delivery()'));drv=false;
// A policeman with high indicators is also a visible Citizen; detach a recruited NPC before custody.
cop.recrutado=true;cop.defende=true;p.recrutas=[cop];p.recrutaNpc=cop;p.recrutado=true;cop.x=630;cop.y=600;
run('l200Start(L141.npcs[2])');assert(!cop.recrutado);assert.equal(p.recrutas.length,0);assert.equal(p.cidadaoDetido.justa,true);
drv=true;run('l200Delivery()');assert.equal(c.S.money,bals-2500+5000);drv=false;
law.x=620;law.y=600;c.S.money=100;run('l200Start(L141.npcs[4])');assert.equal(c.S.money,0);assert.equal(p.cidadaoDetido.penalty,100);
drv=true;run('l200Delivery()');assert.equal(c.S.money,0);drv=false;
console.log('PASS: innocent custody, one-time fine, reload/rebind, officer and recruited citizen custody, R$5000, nonnegative cash');

c.L195_BL.run={x:400,y:450};run('l200ThreatStep(3)');assert.equal(run('l200BlitzThreat(L142.foes[0])'),true);assert.equal(run('l200BlitzThreat(L142.foes[1])'),false);assert.equal(foe.st,'chase');run('for(let i=0;i<10;i++)l200ThreatStep(10)');assert.equal(c.L142.foes.length,2);c.L195_BL.run=null;run('l200ThreatStep(.1)');assert.equal(run('l200BlitzThreat(L142.foes[0])'),false);assert.equal(foe.st,'back');console.log('PASS: dangerous-zone reaction uses existing hostile only, ends with blitz');
assert(saves>=3);
// Unlimited collective transport, persistent legacy migration, no duplicate delivery reward.
const initialCount=p.presos,initialMoney=c.S.money;
run('for(let i=0;i<100;i++)l205AddPrisoner(l195Pol(),{kind:"bandido"})');
assert.equal(p.l205Custody.length,100);p.l205Custody=JSON.parse(JSON.stringify(p.l205Custody));
drv=true;run('l200Delivery()');assert.equal(p.presos,initialCount+100);assert(c.S.money>initialMoney);assert(!run('l200Delivery()'));
assert.equal(run('l205Custody({bandidoNoCarro:true})[0].counted'),true);
console.log('PASS: 100 simultaneous prisoners, serialized queue, collective payout once, migration of legacy custody');
