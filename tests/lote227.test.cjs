const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8'),sql=fs.readFileSync(__dirname+'/../dev/economia227.sql','utf8');
const lf=s=>s.replace(/\r\n/g,'\n'),cli=lf(fs.readFileSync(__dirname+'/../dev/lote227/cliente227.js','utf8'));
assert(lf(h).includes(cli));assert.equal(h.match(/· v(\d+)<\/title>/)[1],h.match(/L43_VER="v(\d+)"/)[1]);
// todo ganho em dinheiro, banco ou CCoin tem etiqueta, e todo sistema usado existe no servidor
const nus=[...h.matchAll(/(?<![\w$.])S\.money\s*\+=/g)];assert.equal(nus.length,1,'só a renda passiva (que tem contexto próprio) fica sem etiqueta');
const usados=new Set([...h.matchAll(/l227T\("([a-z]+)__[\w$]+"/g)].map(m=>m[1])),sis=new Set([...sql.matchAll(/^ \('([a-z]+)','[^']+',/gm)].map(m=>m[1]));
assert(usados.size>=25);for(const u of usados)assert(sis.has(u),'sistema sem regra no servidor: '+u);
// a etiqueta vale uma vez e chega ao diário
const C={queueMicrotask,console,toast(){},M:String,log(){},l82C:String,L82:()=>C.S.l82,S:null,L82_RT:[],ri:()=>4};vm.createContext(C);const run=x=>vm.runInContext(x,C);
const section=(a,b)=>{const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i,a);return h.slice(i,j)};
run(cli+fs.readFileSync(__dirname+'/../dev/lote224.js','utf8'));run(section('function l214Units(','function hurt('));run(section('function l214CCRead(G){','function l82F('));
run('S=l224Wrap({money:5000,bank:1000,loan:0,fii:{principal:0},cdb:[],day:3,l82:{cc:2,ccu:"2000000000000"}});l227T("rpg__rpgVictory",S).money+=70;S.money-=20');
const ev=()=>JSON.parse(JSON.stringify(C.S.l224local.events));
assert.deepEqual(ev().map(e=>[e.source==='rpg__rpgVictory',+e.after-+e.before]),[[true,70],[false,-20]]);
// corte do servidor acerta o aparelho sem lançamento novo
assert(run('l227Aplicar({money:"50",bank:"0",fii:"0",cc:"1"})'));assert.equal(C.S.money,5000);assert.equal(C.S.l82.cc,1);assert.equal(ev().length,2);
assert(!run('l227Aplicar(null)'));assert(run('L227_NUM=77;l227Num()')===77&&run('l227Num()')===4);
console.log('Lote 227 ok');
