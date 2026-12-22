const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
assert(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)?.[1])>=210);
function section(a,b){let i=h.indexOf(a);assert(i>=0,a);let j=h.indexOf(b,i);assert(j>i,b);return h.slice(i,j)}
const home=section('const L24_SLEEP=','/* ---------- 4. Bairros');
const official=section('A.l88Dorme=function(k){','A.l88Come=');
const officialAdvance=section('{const _d=A.l88Dorme;A.l88Dorme=function(k){','/* ---------- 2. CCoin');
const hero=section('HC_ACT.casadorme=function(){','{const _r=hcRender;');
const S={day:5,money:2000,tn:500,hosp:0,jail:0,en:1,hp:1,stamina:1,hu:1,th:1,fun:1};
const state={slp:0,slept:0},L={last:{sleep:0},stress:50},hs={slp:0,city:0,ouro:42},heroState={fome:5,sede:5};
let messages=[],confirm=true,owned=true,eligible=true,charged=[],renda=0;
const C={S,A:{sleep(){L.last.sleep=S.day;S.en=80;S.hp=50}},VW:{casa:()=>'<button class="g" data-a="sleep" data-p="">Dormir</button> Dormir recupera energia, vida e estresse 1 vez por dia.'},HC_ACT:{},HC_SLP_MS:60000,
 L24:()=>state,L7:()=>L,M:v=>'R$ '+v.toLocaleString('pt-BR'),nw:()=>999999999999,
 toast:x=>messages.push(x),uiConfirm:async()=>confirm,pay:c=>{if(S.money<c)return 0;S.money-=c;charged.push(c);return 1},newDay:()=>S.day++,l91Renda:()=>{S.money+=renda;return renda},l19Pop(){},log(){},R(){},l139Barrou:()=>false,
 B:(txt,a,p,cls,disabled)=>'<button class="'+cls+'" data-a="'+a+'" data-p="'+p+'"'+(disabled?' disabled':'')+'>'+txt+'</button>',
 L88_CASA:{pla:[null,'Planalto','Casa do Presidente']},l88Holder:()=>eligible,
 hcS:()=>hs,hcH:()=>heroState,hcCasaTem:()=>owned,hcToast:x=>messages.push(x),l104Restore(){S.hp=S.en=100},hcSaveSoon(){},save(){},hcRender(){},console};
vm.createContext(C);vm.runInContext(home,C);vm.runInContext(official,C);vm.runInContext(officialAdvance,C);vm.runInContext(hero,C);
(async()=>{
 assert.equal(vm.runInContext('l24SleepCost()',C),1000);
 assert.match(C.VW.casa(),/R\$ 1\.000/);assert(!C.VW.casa().includes('patrimônio'));
 // Exactly one debit, one day, preserved recovery and income.
 renda=250;await C.A.sleep();assert.equal(S.money,1250);assert.equal(S.day,6);assert.equal(S.en,80);assert.deepEqual(charged,[1000]);
 await C.A.sleep();assert.equal(S.money,1250);assert.equal(S.day,6); // cooldown
 state.slp=0;S.money=999;await C.A.sleep();assert.equal(S.money,999);assert.equal(S.day,6);assert.match(C.VW.casa(),/disabled/);
 S.money=1000;confirm=false;await C.A.sleep();assert.equal(S.money,1000);assert.equal(S.day,6);
 confirm=true;S.jail=1;await C.A.sleep();assert.equal(S.money,1000);S.jail=0;
 // Official residence: failed access or lack of funds never charges, successful rest charges same price.
 eligible=false;C.A.l88Dorme('pla');assert.equal(S.money,1000);eligible=true;S.money=999;C.A.l88Dorme('pla');assert.equal(S.money,999);assert.equal(S.day,6);
 S.money=1000;renda=0;C.A.l88Dorme('pla');assert.equal(S.money,0);assert.equal(S.day,7);assert.equal(S.hp,100);
 // Hero Combat: main wallet, never gold; no fee on failed/cooldown action.
 S.money=999;C.HC_ACT.casadorme();assert.equal(S.money,999);assert.equal(S.day,7);
 owned=false;S.money=1500;C.HC_ACT.casadorme();assert.equal(S.money,1500);
 owned=true;C.HC_ACT.casadorme();assert.equal(S.money,500);assert.equal(S.day,8);assert.equal(hs.ouro,42);assert.equal(heroState.fome,100);C.HC_ACT.casadorme();assert.equal(S.money,500);
 assert.deepEqual(charged,[1000,1000,1000]);
 assert(h.includes('data-h="casadorme" ${rem>0||S.money<l24SleepCost()?"disabled":""}>😴 Dormir · ${M(l24SleepCost())}'));
 console.log('PASS: fixed price R$1000, wallet guard, cancellation, cooldown, official ownership, Hero Combat gold untouched, income and recovery preserved');
})().catch(e=>{console.error(e);process.exit(1)});
