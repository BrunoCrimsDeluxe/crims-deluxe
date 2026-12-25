const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
const section=(a,b)=>{const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i,a);return h.slice(i,j)};
/* com a arena aberta, o redesenho do jogo atualiza sem reabrir */
let opens=0,paints=0,q=[],focus=null;
const ov={isConnected:true,querySelector:()=>focus};
const C={V:'l190bb',VW:{},C:()=>'',B:()=>'',L190_BB:{ov:null,g:null,tab:'time',holdClose:0},setTimeout:f=>q.push(f),l190BbOpen(){opens++;C.L190_BB.ov=ov},l190BbPaint(){paints++}};
vm.createContext(C);vm.runInContext(section('VW.l190bb=function()','A.l190BbGo='),C);
const tick=()=>{C.VW.l190bb();q.splice(0).forEach(f=>f())};
tick();assert.equal(opens,1);tick();tick();assert.deepEqual([opens,paints],[1,2]);
focus={};tick();assert.equal(paints,2,'não redesenha enquanto digita');focus=null;
C.L190_BB.g={live:1};tick();assert.equal(paints,2,'não mexe durante a partida');C.L190_BB.g=null;
C.VW.l190bb();C.V='ini';q.splice(0).forEach(f=>f());assert.deepEqual([opens,paints],[1,2],'não reabre depois de sair');
/* cesta com falta: 1 lance */
assert(h.includes('if(g.ft)g.ft.left=1}return}'));
/* técnico no máximo não cobra */
let paid=0;const b={coach:{b:8}};const T={L190S:()=>b,toast(){},pay:()=>{paid++;return true},save(){},l190BbPaint(){}};
vm.createContext(T);vm.runInContext(section('function l190BbHireCoach()','function l190BbSponsor('),T);
T.l190BbHireCoach();assert.equal(paid,0);b.coach.b=7;T.l190BbHireCoach();assert.deepEqual([paid,b.coach.b],[1,8]);
console.log('PASS: basquete no celular');
