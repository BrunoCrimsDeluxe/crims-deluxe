const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
assert(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)?.[1])>=211);
const section=(a,b)=>{let i=h.indexOf(a);assert(i>=0,a);let j=h.indexOf(b,i);assert(j>i,b);return h.slice(i,j)};
const S={day:65,money:10_000_000,bank:0,fii:{principal:9_500_000_000},cdb:[],stk:{},loan:0,l168:{d:65,t:0,tot:0}};
const logs=[];const C={S,log:x=>logs.push(x),M:x=>String(x),console,step(){},l91Renda(){},newDay(){S.day++}};
vm.createContext(C);
vm.runInContext(section('function l214Units(','function hurt('),C);
vm.runInContext(section('const L168_TAX=','/* --- 1. escalas --- */'),C);
vm.runInContext(section('function l168Base(){','/* --- 4. conversão única'),C);
vm.runInContext(section('function collectWealthTax(){','function newDay(){'),C);
vm.runInContext(section('/* ===== LOTE 211 · daily closing protection ===== */','try{L81_LOG.unshift(["Lote 211"'),C);
const evalIn=x=>vm.runInContext(x,C);
const initial=evalIn('l211Net()');
assert.equal(S.l168.base,initial);assert.equal(S.l168.baseDay,65);
S.money+=406_064_574-2_000_000-175_996-1000;
S.bank+=57_000_000;
const expected=evalIn('l211Quote(S.l168.base)');
assert(expected.gain>450_000_000);assert(expected.due>70_000_000);
assert(expected.due<=Math.floor(expected.gain*.16));
let liquid=S.money+S.bank,principal=S.fii.principal;
assert.equal(evalIn('collectWealthTax()'),0);assert.equal(S.money+S.bank,liquid);
evalIn('newDay()');assert.equal(S.day,66);assert.equal(S.fii.principal,principal);
assert.equal(S.money+S.bank,liquid-expected.due);
assert.equal(S.l168.t,expected.due);assert.equal(S.l168.base,evalIn('l211Net()'));
assert.equal(evalIn('l211Close(65,0)'),false);assert.equal(S.l168.tot,expected.due);
// Bad days do not consume savings.
S.money-=1e6;liquid=S.money+S.bank;evalIn('newDay()');assert.equal(S.money+S.bank,liquid);assert.equal(S.l168.t,0);
// All financial transfers including buying shares, investing and borrowing are neutral.
S.money-=500_000;S.fii.principal+=500_000;
S.bank-=10_000;S.cdb.push({principal:10_000});
S.money-=100_000;S.stk.a={sh:100,p:1000};
S.money+=1_000_000;S.loan+=1_000_000;
assert.equal(evalIn('l211Quote(S.l168.base).due'),0);
evalIn('newDay()');assert.equal(S.l168.t,0);
// Tax cannot debit invested principal when nothing liquid.
S.money=0;S.bank=0;S.cdb=[{principal:20_000_000}];S.l168.base=0;
principal=S.fii.principal;evalIn('newDay()');assert.equal(S.l168.t,0);
assert.equal(S.fii.principal,principal);assert.equal(S.cdb[0].principal,20_000_000);
assert.equal(evalIn('l168Pay(999)'),0);
// Isenção, migration without taxing existing balance, reload persistence.
S.money=10_000;S.bank=0;S.fii.principal=0;S.cdb=[];S.stk={};S.loan=0;delete S.l168.base;
evalIn('l211Ensure()');assert.equal(S.l168.base,10000);S.money+=1000;
assert.equal(evalIn('l211Quote(S.l168.base).due'),0);
evalIn('l211Ensure()');assert.equal(S.l168.base,10000);
assert(h.includes('Fundo imobiliário: rendimento diário de 0,2%'));
assert(!h.includes('Fundo imobiliário: rendimento diário de 1,0%'));
assert(h.includes('const L24_SLEEP=1000'));
console.log('PASS: daily net-gain progressive tax, 16% ceiling, no old tax, single charge, no principal withdrawal, loss/transfer/loan neutrality, migration, FII display and sleep cost');
