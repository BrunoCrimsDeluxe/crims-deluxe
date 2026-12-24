const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
const section=(a,b)=>{const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i,a);return h.slice(i,j)};
/* xadrez: as 6 peças têm desenho e não usam símbolo de texto */
const X={};vm.createContext(X);vm.runInContext(section('const L216_CH={','function chView()'),X);
for(const p of 'prnbqkPRNBQK'){const s=X.l216Pc(p);assert(/<(path|circle)/.test(s),p);assert(!/[♔-♟]/.test(s))}
assert.equal(X.l216Pc('p'),X.l216Pc('P'));
/* missões do Hero Combat */
const s={ouro:100},msgs=[];let ends=0;
const C={console,S:{},HC:{fo:null,ended:null},HCF:null,HC_ACT:{},HC_VIEW:{casa:()=>'a<div id="hc-missoes-list"></div>b'},hcS:()=>s,hcH:()=>({lv:10}),hcToast:m=>msgs.push(m),hcSaveSoon(){},hcRender(){},log(){},
 hcFightEnd(){if(C.HC.ended===C.HCF)return;C.HC.ended=C.HCF;ends++}};
vm.createContext(C);vm.runInContext(section('const L216_MIS=[','/* ===== Lote 191 · Basquete tela cheia 4x4'),C);
C.HC_ACT.hcmissao('patrulha');assert.equal(s.ouro,75);
C.HC_ACT.hcmissao('patrulha');assert.equal(s.ouro,75,'missão em andamento não cobra de novo');
const luta=(fo,win)=>{C.HC.fo=fo;C.HCF={};C.hcFightEnd(win);C.hcFightEnd(win)};
luta({kind:'arena',lv:10},false);luta({kind:'mon',lv:10},true);assert.equal(s.mis.patrulha,0,'derrota e luta de outro tipo não contam');
for(let i=0;i<4;i++)luta({kind:'arena',lv:10},true);
assert.equal(s.mis.patrulha,4);assert(/4 de 5/.test(C.HC_VIEW.casa()));assert.equal(s.ouro,75);
luta({kind:'arena',lv:10},true);assert.equal(s.ouro,155);assert(!('patrulha' in s.mis));assert.equal(ends,7);
C.HC_ACT.hcmissao('elite');luta({kind:'story',lv:10},true);assert.equal(s.mis.elite,0);luta({kind:'arena',lv:11},true);assert.equal(s.ouro,155-80+250);
C.HC_ACT.hcmissao('patrulha');s.ouro=10;C.HC_ACT.hcmissao('floresta');assert.equal(s.ouro,10,'sem ouro não aceita');
/* racha só depois de liberado */
const R={n:0,pr:0,l38Need:n=>R.pr>=n};R.settleUndergroundRace=()=>{R.n++};vm.createContext(R);vm.runInContext(section('{const _s=settleUndergroundRace;settleUndergroundRace=function(){if(!l38Need(4))','try{L81_LOG.unshift(["Lote 216"'),R);
R.settleUndergroundRace();assert.equal(R.n,0);R.pr=4;R.settleUndergroundRace();assert.equal(R.n,1);
console.log('PASS: xadrez, missões do Hero Combat e racha');
