const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(__dirname+'/../index.html','utf8'),src=fs.readFileSync(__dirname+'/../dev/cidadaos200.js','utf8');
assert(html.includes(src.trim()));assert(Number(html.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)?.[1])>=208);
const M=Object.create(Math);let random=.99;M.random=()=>random;
let uid='alpha',p={ronda:true,patente:50,presos:0},state={car:{x:1200,y:550,policial:true},drv:false},hits=0;
const n={x:480,y:550,hz:true,dir:1,ai:{i:1,nm:'Cidadão Teste',cr:.8,me:.8,lei:.2,fu:0,st:'andar',ctl:0}},other={x:490,y:550,hz:true,dir:1,ai:{i:2,nm:'Honesto',cr:.2,me:.2,lei:.8,fu:0,st:'andar',ctl:0}};
const elems=[];
function el(){const nodes=new Map();return{dataset:{},style:{},handlers:{},removed:false,addEventListener(k,fn){this.handlers[k]=fn},remove(){this.removed=true},setAttribute(){},querySelector(s){if(!nodes.has(s))nodes.set(s,el());return nodes.get(s)}}}
// Parede separa a rua de partida da viatura, com passagem acima de y=415.
function hit(x,y,r){const b=x>700-r&&x<800+r&&y>415-r&&y<710+r;if(b)hits++;return b}
function clear(x,y,tx,ty){const k=Math.max(1,Math.ceil(Math.hypot(tx-x,ty-y)/10));for(let i=1;i<=k;i++)if(hit(x+(tx-x)*i/k,y+(ty-y)*i/k,12))return false;return true}
const notices=[];
const ctx={console,Math:M,Date,window:{innerWidth:390,innerHeight:690},document:{head:{appendChild(){}},createElement:el},S:{money:10000},L141:{on:true,pl:{x:500,y:550},npcs:[n,other],el:{appendChild(e){elems.push(e)}}},L146:{},L141_D:[],L141_P:[{k:'del',dx:1250,dy:550}],L141_WX:8700,L141_WY:8700,L141_ST:1650,L141_RW:450,L141_B:1200,L142:{foes:[]},L183:{rad:null},L195_BL:{run:null,ui:{style:{}}},L81_LOG:[],l144St:()=>state,l195Pol:()=>p,l195Account:()=>uid,l183Proj:(x,y)=>({x,y,h:true}),l183LX:x=>x,l183LY:y=>y,l183SW:()=>40,l183Clear:clear,l141Hit:hit,l183Take:n=>{n.ai.ctl=1},l183Release:n=>{n.ai.ctl=0;n.ai.st='andar';n.ai.hid=0},l183Say(){},l183Minds(){},l183RadClose(){ctx.L183.rad=null},l183RadOpen(){},l141Step(){},l141Close(){},l142Faint(){},l142Say(){},l141O:i=>450+i*1650,l141Night:()=>true,toast:m=>notices.push(m),l141Msg(){},log(){},save(){},esc:s=>s};
vm.createContext(ctx);vm.runInContext(src,ctx);const run=s=>vm.runInContext(s,ctx);
run('l200Rebind();l200Rad(L141.npcs[0])');assert(n.ai.l203Selected&&n.ai.ctl);assert.equal(ctx.L195_BL.ui.style.visibility,'hidden');
const menu=run('L200_C.menu');assert(menu.innerHTML.includes('data-cid="prender"'));assert(!/data-cid="prender" disabled/.test(menu.innerHTML));
const action={dataset:{cid:'prender'},disabled:false};let stopped=false;
menu.handlers.click({target:{closest:()=>action},preventDefault(){},stopPropagation(){},stopImmediatePropagation(){stopped=true}});
assert(stopped&&menu.removed);assert(!n.ai.l203Selected);assert.equal(ctx.L195_BL.ui.style.visibility,'');assert.equal(run('L200_C.case.phase'),'escort');assert.equal(run('L200_C.case.n'),n);
assert.equal(p.bandidoNoCarro??false,false);assert(n.x>=0);
console.log('PASS: real registered radial click starts arrest, releases modal, selects NPC, restores Blitz controls');
const original=run('L200_C.case');p={...p};run('l200CaseStep(.05)');assert.equal(run('L200_C.case'),original);
console.log('PASS: same account / replaced cloud object keeps escort');
function walk(x,y){let p0=ctx.L141.pl;let dx=x-p0.x,dy=y-p0.y;let count=Math.ceil(Math.hypot(dx,dy)/8);for(let i=1;i<=count;i++){ctx.L141.pl={x:p0.x+dx*i/count,y:p0.y+dy*i/count};run('l200CaseStep(.05)');if(n.x>=0)assert(!hit(n.x,n.y,12),'escort must not walk through obstacle')}}
walk(650,550);walk(650,365);walk(880,365);walk(880,550);walk(1100,550);walk(1200,550);
for(let i=0;i<50&&run('l205Custody(l195Pol()).length')===0;i++)run('l200CaseStep(.05)');
assert.equal(run('L200_C.case'),null);assert.equal(p.l205Custody.length,1);assert(p.bandidoNoCarro);assert.equal(n.x,-9999);assert.equal(ctx.S.money,10000);
state.car.x=1250;state.car.y=550;state.drv=true;run('l200CaseStep(.05)');assert.equal(ctx.S.money,15000);assert.equal(p.presos,1);run('l200CaseStep(.05)');assert.equal(ctx.S.money,15000);
console.log('PASS: escort follows player around collision, boards cruiser, delivers once for R$5000');
state.drv=false;state.car={x:1200,y:550,policial:true};ctx.L141.pl={x:500,y:550};other.x=490;other.y=550;run('l200Start(L141.npcs[1])');assert.equal(run('L200_C.case.phase'),'escort');assert.equal(ctx.S.money,12500);
run('for(let i=0;i<1500;i++)l200CaseStep(.05)');assert.equal(run('L200_C.case.phase'),'escort','long wait does not free detainee');assert.equal(ctx.S.money,12500);
uid='beta';p={ronda:true,patente:50};run('l200CaseStep(.05)');assert.equal(run('L200_C.case'),null);assert(!other.ai.l200Hold);
console.log('PASS: long custody on foot, single fine, explicit account switch clears local case');
state.car=null;p.carroPolicial={x:1200,y:550,ativo:true};other.x=490;other.y=550;run('l200Start(L141.npcs[1])');assert(state.car?.policial);assert.equal(run('L200_C.case.phase'),'escort');
console.log('PASS: missing cruiser restored from existing patrol location, arrest works again');
