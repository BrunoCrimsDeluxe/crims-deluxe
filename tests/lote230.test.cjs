const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8'),m=fs.readFileSync(__dirname+'/../dev/lote230/lote230.js','utf8').trim();
assert(h.includes(m),'módulo do lote 230 no index.html');
/* nitidez automática */
let agora=0;const pega=(ini,fim)=>{const a=m.indexOf(ini),b=m.indexOf(fim,a);assert(a>=0&&b>a,ini);return m.slice(a,b)};
const novo=()=>{const C={performance:{now:()=>agora},window:{devicePixelRatio:3},L141:{solids:[]},Map,Math};vm.createContext(C);
 vm.runInContext(pega('const L230={','/* desenhos guardados')+pega('const L230_G=','/* ---------- menu parado')+';this.L230=L230',C);return C};
const roda=(C,ms,n)=>{let d;for(let i=0;i<n;i++){agora+=typeof ms==='function'?ms(C.L230.q):ms;d=C.l230Dpr(1.5)}return d};
{const C=novo();assert.equal(roda(C,16.7,600),1.5,'celular rápido fica com a nitidez cheia')}
{const C=novo(),d=roda(C,q=>35*q*q,900);assert(d<1.5&&d>=.75,'celular lento baixa a nitidez');assert.equal(C.L230.fix,false)}
{const C=novo();assert.equal(roda(C,33.3,900),1.5,'se baixar não ajuda, volta à nitidez cheia');assert.equal(C.L230.fix,true)}
{const C=novo();for(let i=0;i<200;i++){agora+=900;C.l230Dpr(1.5)}assert.equal(C.L230.q,1,'jogo parado não conta como lento')}
/* colisão do mapa por região: mesma resposta da conta antiga */
{const C=novo(),S=C.L141.solids,R=n=>Math.random()*n;
 for(let i=0;i<300;i++){const t='rce'[i%3];S.push(t==='r'?{t,x:R(6000),y:R(6000),w:R(700),h:R(700)}:t==='c'?{t,x:R(6000),y:R(6000),r:R(120)}:{t,x:R(6000),y:R(6000),rx:20+R(300),ry:20+R(300)})}
 const bate=(l,x,y,q)=>l.some(s=>s.t==='r'?x>s.x-q&&x<s.x+s.w+q&&y>s.y-q&&y<s.y+s.h+q:s.t==='c'?(x-s.x)**2+(y-s.y)**2<(s.r+q)**2:((x-s.x)/(s.rx+q))**2+((y-s.y)/(s.ry+q))**2<1);
 let sim=0;const confere=()=>{for(let i=0;i<20000;i++){const x=R(6200)-100,y=R(6200)-100,q=[12,13,22,60][i%4],v=bate(S,x,y,q);sim+=v;assert.equal(bate(C.l230Near(x,y,q),x,y,q),v)}};
 confere();S.push({t:'r',x:-50,y:-50,w:400,h:400});confere();assert(sim>1000)}
/* nada de desfoque recalculado a cada quadro na mineração, e o menu some atrás do jogo */
const a=h.indexOf('function l76Draw(G){');assert(!h.slice(a,h.indexOf('function l76Hud(G)',a)).includes('shadowBlur'));
assert(h.includes('body.l230-on>:is(#top,#v,#nav,#pcside,#l21-fab){visibility:hidden}'));
console.log('PASS: minigames leves');
