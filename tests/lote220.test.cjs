const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
const section=(a,b)=>{const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i,a);return h.slice(i,j)};
const asks=[],C={console,setTimeout,clearTimeout,S:{day:5,money:1e6,hb:{}},cc:100,A:{},l43Sess:()=>({uid:'a'}),toast(){},log(){},save(){C.saved=JSON.stringify(C.S.hb)},R(){},l82C:x=>'₵ '+x,l214CCText:()=>''};
C.l85Has=n=>C.cc>=n;C.l82Pay=n=>C.cc>=n&&(C.cc-=n,true);C.pay=n=>(C.S.money-=n,1);C.uiConfirm=async m=>{asks.push(m);return C.yes};C.yes=true;
C.hospState=()=>C.S.hb;C.HOSP_PLANS=[{k:'',n:'Sem plano'},{k:'basico',n:'Básico'},{k:'premium',n:'Premium'}];
vm.createContext(C);vm.runInContext(section('async function l214Vip(','/* upgrades de carro: só CCoin */'),C);
vm.runInContext(section('const L99_PLAN={','try{HOSP_PLANS.forEach')+section('function l99Plan(){','{const _nd=newDay;newDay=function(){const r=_nd.apply(this,arguments);try{const H=l99Plan()'),C);
const pay=C.pay,ask=C.uiConfirm,st=()=>[C.cc,C.S.hb.plan,C.S.hb.pu,C.S.money];
(async()=>{
 C.yes=false;await C.A.hospPlan('basico');assert.deepEqual(st(),[100,undefined,undefined,1e6],'cancelar não cobra');C.yes=true;
 await C.A.hospPlan('basico');assert.deepEqual(st(),[85,'basico',35,1e6]);assert.equal(JSON.parse(C.saved).plan,'basico','o plano entra no save da compra');
 await C.A.hospPlan('premium');assert.deepEqual(st(),[45,'premium',35,1e6]);
 await C.A.hospPlan('premium');assert.deepEqual(st(),[5,'premium',65,1e6],'renovar soma os dias');
 await C.A.hospPlan('basico');assert.deepEqual(st(),[5,'premium',65,1e6],'sem saldo não muda nada');
 /* compra antiga que pergunta de novo em reais: uma pergunta só, cobra CCoin e não mexe em reais */
 C.cc=100;asks.length=0;let own=0;
 assert.equal(await C.l214Vip(50,'Casa',async()=>{if(!await C.uiConfirm('Comprar por R$?'))return;if(!C.pay(9e6))return;own++}),true);
 assert.deepEqual([C.cc,own,C.S.money,asks.length],[50,1,1e6,1]);assert(C.pay===pay&&C.uiConfirm===ask);
 /* compra que espera outra coisa: tudo volta ao normal antes de qualquer outro clique */
 const w=C.l214Vip(10,'x',()=>new Promise(r=>setTimeout(r,30)));await new Promise(r=>setTimeout(r,15));assert(C.pay===pay&&C.uiConfirm===ask);assert.equal(await w,false);
 await assert.rejects(C.l214Vip(10,'x',()=>{throw Error('e')}));assert(C.pay===pay&&C.uiConfirm===ask);assert.equal(C.cc,50);
 console.log('PASS: plano de saúde e compras em CCoin');
})().catch(e=>{console.error(e);process.exit(1)});
