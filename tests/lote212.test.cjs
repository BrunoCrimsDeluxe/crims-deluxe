const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
assert(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)?.[1])>=212);
const section=(a,b)=>{const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i,a);return h.slice(i,j)};
const uid='test-player',other='another-player',session={uid,at:'test'},source=[1,2,3,4].map((id,i)=>({id,para:uid,tipo:'devolver',valor:i===3?100000:5000000,visto:true}));
let upOk=true,patchFail=false,ask=true,account=uid,trace=[],logs=[];
const C={queueMicrotask,console:{warn(){}},S:{money:2000,res:0,pres:16,mult:1,ach:{},ch:0,fp:0,l59u:uid},L48:{acoes:[]},L43:{paused:0},L7:()=>({stress:0}),GIFTS:[],M:x=>String(x),log:x=>logs.push(x),toast:x=>logs.push(x),hurt(){},clamp:(v,a,b)=>Math.max(a,Math.min(b,v)),ri:()=>10,l43Sess:()=>({uid:account}),l59Foreign:()=>C.S.l59u!==account,l207SameSession:s=>s.uid===account,save(){trace.push('local-save')},l43Up:async force=>{assert.equal(force,false);trace.push('cloud-save');return upOk},l43Fetch:async(path,opt)=>{trace.push('ack');assert(path.includes('para=eq.'+uid));assert(path.includes('&visto=eq.false'));assert.equal(opt.b.visto,true);if(patchFail)throw Error('network');return null},nw:()=>1e7,uiConfirm:async()=>ask,def:()=>({money:2000,bank:0,pres:0,day:1}),l71G:()=>{C.S.l39||={};C.S.l39.ma||={};C.S.l39.ma.l71||={};return C.S.l39.ma.l71},L81_LOG:[]};
vm.createContext(C);
vm.runInContext(fs.readFileSync(__dirname+'/../dev/lote227/cliente227.js','utf8'),C);vm.runInContext(fs.readFileSync(__dirname+"/../dev/lote224.js","utf8"),C);
vm.runInContext("S=l224Wrap(S)",C);
vm.runInContext(section('function l48L(){','function l48Bai('),C);
vm.runInContext(section('async function l48Apply(s){','/* a casa do servidor acompanha'),C);
vm.runInContext(section('function l212KeepPrestige(before,after){','let L212_PRESTIGE_BUSY'),C);
vm.runInContext('A={'+section('async pres(){const before=S,session=l43Sess();','async adminEdit')+'}',C);
vm.runInContext(section('let L212_PRESTIGE_BUSY=false;','try{L81_LOG.unshift(["Lote 212"'),C);
(async()=>{
 // Actual incident pattern: three already-viewed five-million refunds and a smaller refund.
 C.L48.acoes=source;await C.l48Apply(session);
 assert.equal(C.S.money,2000);assert.equal(C.S.l48.ap.length,4);assert.deepEqual(trace,['local-save']);
 // Fresh legitimate loan and repayment plus duplicate row; exactly once even if ack fails.
 const fresh={id:5,para:uid,tipo:'emprestimo',valor:25000,visto:false};
 const repay={id:6,para:uid,tipo:'devolver',valor:50000,visto:false};
 const foreign={id:7,para:other,tipo:'devolver',valor:1000000,visto:false};
 C.L48.acoes=[...source,fresh,repay,repay,foreign];trace=[];patchFail=true;
 await C.l48Apply(session);assert.equal(C.S.money,77000);assert.deepEqual(trace,['local-save','cloud-save','ack']);
 assert.equal(fresh.visto,false);assert.equal(repay.visto,false);
 trace=[];patchFail=false;await C.l48Apply(session);assert.equal(C.S.money,77000);assert.equal(fresh.visto,true);assert.equal(repay.visto,true);
 assert.deepEqual(trace,['local-save','cloud-save','ack']);
 // Unconfirmed cloud save does not acknowledge a legitimate pending payment.
 const late={id:8,para:uid,tipo:'devolver',valor:5000,visto:false};
 C.L48.acoes.push(late);upOk=false;trace=[];await C.l48Apply(session);assert.equal(C.S.money,82000);assert.equal(late.visto,false);assert.deepEqual(trace,['local-save','cloud-save']);
 upOk=true;await C.l48Apply(session);assert.equal(late.visto,true);assert.equal(C.S.money,82000);
 // Prestige: no existing money/assets carried; all receipts/claims and account watermarks retained.
 Object.assign(C.S,{l53a:190,l51r:'2026-12-01',l86z:1234,l168c:1,l39:{ma:{l71:{paid:{'1':1},got:{'1':100000000}}}}});
 const before=C.S;await C.A.pres();assert.notEqual(C.S,before);assert.equal(C.S.pres,17);assert.equal(C.S.money,2000);assert.equal(C.S.l59u,uid);assert.equal(C.S.l53a,190);assert.equal(C.S.l86z,1234);assert.equal(C.S.l168c,1);assert.equal(C.S.l39.ma.l71.got['1'],100000000);assert.equal(C.S.l39.ma.l71.paid['1'],1);
 assert.equal(C.S.l48.ap.length,7);
 // An old stale response is not paid even if server hasn't yet returned visto=true.
 for(const a of C.L48.acoes)if(a.para===uid)a.visto=false;
 await C.l48Apply(session);assert.equal(C.S.money,2000);
 // Legacy account that already lost its receipt ledger is protected by server flags.
 delete C.S.l48;C.L48.acoes=source.map(a=>({...a,visto:true}));await C.l48Apply(session);assert.equal(C.S.money,2000);
 // Wrong account and cancelled prestige leave state intact.
 account=other;C.L48.acoes=[{id:99,para:uid,tipo:'devolver',valor:5e6,visto:false}];await C.l48Apply(session);assert.equal(C.S.money,2000);account=uid;
 ask=false;const s=C.S;await C.A.pres();assert.equal(C.S,s);
 assert(h.includes('l212KeepPrestige(before,S)});log("🌟 Prestígio "'));
 assert(h.includes('const L24_SLEEP=1000'));assert(h.includes('function l211Close('));
 console.log('PASS: historical R$15M never repaid; new payments once, pending ACK retry, confirmed cloud save before ACK, wrong-account guard, prestige keeps all receipt/claim markers and no old cash');
})().catch(e=>{console.error(e);process.exit(1)});
