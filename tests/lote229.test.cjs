// Fala de quem sai da Delegacia x de quem sai do hospital, com as funções do próprio index.html.
const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
const linha=h.split('\n').filter(l=>l.startsWith('  if(a.st==="ferido"){a.wait-=dt;'));assert.equal(linha.length,1);
const falas=[],C={l183Show(n,x,y){n.x=x;n.y=y;n.ai.hid=0},l183Proj:(x,y)=>({x,y}),l183Say:(n,s)=>falas.push(s)};
vm.createContext(C);vm.runInContext('function passo(n,dt){for(const a of [n.ai]){'+linha[0]+'}}',C);
const n={ai:{st:'ferido',preso:1,wait:120,hx:5,hy:6}};
C.passo(n,119);assert.equal(falas.length,0);C.passo(n,2);assert.match(falas[0],/cadeia/);assert.equal(n.ai.st,'vai');assert(!('preso' in n.ai));
n.ai.st='ferido';n.ai.wait=1;C.passo(n,2);assert.match(falas[1],/hospital/,'ferido depois de solto volta à fala do hospital');
assert(/n\.ai\.wait=120;n\.ai\.ctl=1;n\.ai\.st="ferido";n\.ai\.preso=1;/.test(h));
console.log('Lote 229 ok');
