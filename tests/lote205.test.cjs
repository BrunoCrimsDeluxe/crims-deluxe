const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
function cut(a,b){const i=h.indexOf(a),j=h.indexOf(b,i);assert(i>=0&&j>i);return h.slice(i,j)}
function ctx(o){vm.createContext(o);return s=>vm.runInContext(s,o)}
let owner=false;const pn={hidden:true,innerHTML:'',querySelectorAll:()=>[]},mk={cash:500,tot:500},s={money:200,lv:1,day:1};
const m={S:s,L164:()=>({mk}),L164_MK_DEF:[['A',20],['B',30],['C',40],['D',50]],L164M:{q:0,pulse:0,sold:0,qv:[]},L141:{pl:{x:0,y:0},el:{querySelector:()=>pn},solids:[]},l141O:i=>450+i*1650,l145Dono:()=>owner,isNight:()=>true,setInterval(){},M:String,esc:String,save(){},log(){},l141Msg(){}};
const r=ctx(m);r(cut('function l164MkRect()','/* prédio, fila e enfeites */')+'\n'+h.match(/function l164MkSolid\(\)\{[^\n]+\}/)[0]);
r('L141.pl={x:l164MkRect().dx,y:l164MkRect().dy+20};l164MkPanel();l164MkSolid();l164MkTick(100);l164MkRes()');
assert(r('l164MkNear()'));assert.equal(m.L141.solids.length,1);assert(!pn.innerHTML.includes('l164res'));assert.equal(s.money,200);assert.equal(mk.cash,500);
owner=true;r('l164MkPanel()');assert(pn.innerHTML.includes('l164res'));r('l164MkRes()');assert.equal(s.money,700);assert.equal(mk.cash,0);r('l164MkRes()');assert.equal(s.money,700);
console.log('PASS: public market geometry and access; owner-only management, simulated sales and withdrawal');
let diploma=false;const stage={S:{money:10000,res:0},l26Dip:k=>k==='mus'&&diploma,M:String,Date,l141Msg(){},log(){},save(){}};
const st=ctx(stage);st('let nextAt=0;'+cut('function showPay()','function hud()')+cut('function pagar()','function startShow()'));st('pagar()');assert.equal(stage.S.money,12000);diploma=true;st('pagar()');assert.equal(stage.S.money,22000);assert.equal(stage.S.res,20);console.log('PASS: actual stage payment 2000/10000, respect unchanged');
const city={L141_ST:1650,L141_B:1200,L141_RW:450,L141_P:[{k:'del',dx:2991,dy:4179}],l141O:i=>450+i*1650,l141Hit:()=>false,l183Clear:()=>true,l200Walk(n,q,dt,v){const d=Math.hypot(q.x-n.x,q.y-n.y),f=Math.min(1,dt*v/Math.max(1,d));n.x+=(q.x-n.x)*f;n.y+=(q.y-n.y)*f;n.mv=true}};
const c=ctx(city);c(cut('const L190_EK_FW=','try{\n const _hit=l141Hit;')+cut('function l205Delegacia(pos)','/* ===== Profissão Policial no Mapa 2D ===== */'));
assert.equal(city.L141_P.length,5);assert.equal(c('L205_EK_BUILD.length'),9);
for(const p of city.L141_P.slice(1)){assert(c('l190EkIn('+p.dx+','+(p.dy+24)+',13)'));assert(!c('l190EkSolid('+p.dx+','+(p.dy+24)+',13)'));assert(c('l190EkSolid('+p.dx+','+(p.dy-30)+',13)'))}
assert.equal(c('l205Delegacia(L141_P[1]&&{x:L141_P[1].dx,y:L141_P[1].dy}).k'),'ek_del');
const recruit={x:100,y:100,hz:true,dir:1};city.n=recruit;city.pl={x:100,y:100};const positions=new Set();for(let i=0;i<400;i++){c('l205EscortRecruit(n,pl,.05,0,false)');positions.add(Math.round(recruit.x)+','+Math.round(recruit.y));assert(Math.hypot(recruit.x-100,recruit.y-100)<180)}assert(positions.size>30);
city.pl={x:650,y:100};for(let i=0;i<160;i++)c('l205EscortRecruit(n,pl,.05,0,false)');assert(Math.hypot(recruit.x-650,recruit.y-100)<180);
console.log('PASS: Ekron four destinations, accessible entrances and building collision, nearby delegation, wandering and regrouping');
