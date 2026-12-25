const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
const section=(a,b)=>{const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i,a);return h.slice(i,j)};
const V=h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1];
assert(+V>=215);assert.equal(h.match(/L43_VER="v(\d+)"/)[1],V);assert.equal(h.match(/S\.l214ver=(\d+)/)[1],V);assert.equal(h.match(/o\.l214ver=(\d+);return o/)[1],V);
/* carimbo dos saves */
const store={},C={console,CD3_SLOT:1,K:'k',window:{},fromOld:x=>x,def:()=>({money:1,novo:1}),fix:x=>x};
C.localStorage=new Proxy(store,{get:(t,k)=>k==='getItem'?x=>t[x]??null:k==='setItem'?(x,v)=>{t[x]=String(v)}:t[k]});
vm.createContext(C);vm.runInContext(section('function cd3Parse(raw)','/* Lote 224: diário local'),C);
const load=o=>{store.k=JSON.stringify(o);return C.load()};
const good={money:100,last:50,l215s:50,l214ver:215,day:9};store.crims3_l215_1=JSON.stringify(good);
assert.equal(load({money:7,last:1}).money,7,'save sem carimbo é aceito');
assert.equal(load({...good,money:120,last:60,l215s:60}).money,120,'save da versão atual é aceito');
assert.equal(load({...good,money:1e15,last:60}).money,100,'save mexido por versão antiga volta para a cópia');
assert.equal(C.window.CD3_LOAD.ok,false);assert.equal(JSON.parse(store.crims3_old_1).money,1e15,'o save recusado fica guardado');
assert.equal(load({...good,money:130,last:60,l214ver:214}).money,100,'save v214 com carimbo divergente não é aceito');
delete store.crims3_l215_1;assert.equal(load({...good,money:140,last:60}).money,140,'sem cópia boa, preserva o jogo em revisão');assert.equal(C.window.CD3_L223_QUARANTINE,true);assert.equal(C.window.CD3_NOSAVE,true);
/* ginásio */
const G={M:String,log(){},S:{day:1,money:5000}};let b;G.L190S=()=>b;vm.createContext(G);vm.runInContext(section('function l215BbInv(b)','try{const _nd='),G);
const mk=o=>({dayInc:-1,roster:[{stam:40}],team:{cash:0},stad:{income:8000,up:0},sponsors:[],coach:{b:1,sal:1500},...o});
const day=o=>{b=mk(o);G.S.money=5000;G.l190BbDay();G.l190BbDay();return G.S.money-5000};
assert.equal(day({}),0,'sem investir: nada entra nem sai');
assert.equal(day({stad:{income:9200,up:1}}),10304-1500);
assert.equal(day({sponsors:[{pay:100}]}),8400+100-1500);
assert.equal(day({coach:{b:2,sal:3500}}),8000-3500);
console.log('PASS: carimbo contra versões antigas e ginásio só para quem investiu');
