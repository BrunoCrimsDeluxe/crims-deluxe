const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
/* taxas e preços */
assert(h.includes('const FII_RATE=.002;'));assert(h.includes('L140_CDB={3:.0008,7:.0010,14:.0012,30:.0015,60:.0018}'));
assert(h.includes('L85_WC=1;'));assert(h.includes('var L221_BIZ=.15,L221_HIST=.2;'));
assert(h.includes('*L221_BIZ}}'));assert(h.includes('let m=Math.round(base*L221_HIST/100)*100;'));
assert(h.includes('S.money+=10000*Math.min(10,Math.max(1,S.pres))'));
/* prestígio: +25% até o 10º, +5% depois */
const i=h.indexOf('function l221PresMul'),j=h.indexOf('try{L81_LOG.unshift(["Lote 221"',i);
const C={S:{pres:0},inc:()=>100};vm.createContext(C);vm.runInContext(h.slice(i,j),C);
const at=p=>{C.S.pres=p;return Math.round(C.inc()*1e6)/1e6};
assert.equal(at(0),100);assert.equal(at(10),100);/* até 10 igual ao de antes */
assert.equal(Math.round(at(20)*(1+.25*20)/100*1e6)/1e6,4);/* 20 prestígios: ×4, antes ×6 */
assert.equal(Math.round(at(60)*(1+.25*60)/100*1e6)/1e6,6);/* 60 prestígios: ×6, antes ×16 */
console.log('PASS: Lote 221 economia (negócios, FII, CDB, História, prestígio, Copa VIP)');
