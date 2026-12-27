// node dev/lote230/build230.cjs   (aplica no index.html v229 e no espelho dev/sinuca208.js)
const fs=require('fs'),path=require('path'),raiz=path.join(__dirname,'../..'),F=n=>path.join(raiz,n);
let h=fs.readFileSync(F('index.html'),'utf8');
function r(a,b,n=1){const c=h.split(a).length-1;if(c!==n)throw Error(c+' ocorrências: '+a.slice(0,90));h=h.split(a).join(b)}
const corta=(ini,fim)=>{const a=h.indexOf(ini),b=h.indexOf(fim,a);if(a<0||b<0||h.indexOf(ini,a+1)>=0)throw Error('trecho: '+ini.slice(0,80));return h.slice(a,b)};
// nitidez automática
r('const mobile=!!HC.touch,dpr=Math.min(mobile?1.5:2,window.devicePixelRatio||1),W=cv.clientWidth','const dpr=l230Dpr(HC.touch?1.5:2,!HCF.paused),W=cv.clientWidth');
r('const fr=now=>{if(!HC.el||HC.wk!==W)return;HC.loop=requestAnimationFrame(fr);const dpr=Math.min(2,window.devicePixelRatio||1)','const fr=now=>{if(!HC.el||HC.wk!==W)return;HC.loop=requestAnimationFrame(fr);const dpr=l230Dpr(HC.touch?1.5:2)');
r('const cv=L141.el.querySelector(".l141-cv"),dpr=Math.min(L141.touch?1.5:2,window.devicePixelRatio||1)','const cv=L141.el.querySelector(".l141-cv"),dpr=l230Dpr(L141.touch?1.5:2)');
// Hero Combat: torcida pintada por cor
r('for(let i=0;i<W/14;i++){const rr=hcRng(i*13);c.fillStyle=["#c83232","#2f6fd8","#e8c43a","#f2f2f2","#2a9a5a"][i%5];c.beginPath();c.arc(i*14+(rr()*6),gy-60*z-rr()*50*z+Math.sin(t*6+i)*3,6*z,0,7);c.fill()}',
  'for(let q=0;q<5;q++){c.fillStyle=["#c83232","#2f6fd8","#e8c43a","#f2f2f2","#2a9a5a"][q];c.beginPath();for(let i=q;i<W/14;i+=5){const rr=hcRng(i*13),px=i*14+(rr()*6),py=gy-60*z-rr()*50*z+Math.sin(t*6+i)*3;c.moveTo(px+6*z,py);c.arc(px,py,6*z,0,7)}c.fill()}');
// Futebol de Botão: campo guardado
{const campo=corta(' const RR=(ax,ay,bx,by)=>{const [p1,q1]=P(ax,ay)',' if(!G.st)return;\n const pos=G.anim?');
 r(campo,' x.setTransform(1,0,0,1,0,0);x.drawImage(l230Sprite("botao|"+[cv.width,cv.height,v.d,G.me].join("|"),cv.width,cv.height,g=>{g.fillStyle="#0b1a10";g.fillRect(0,0,cv.width,cv.height);g.setTransform(v.d,0,0,v.d,0,0);l117Field(g,P,s,X0,Y0,W,H)}),0,0);x.setTransform(v.d,0,0,v.d,0,0);\n');
 r('function l117Draw(){','function l117Field(x,P,s,X0,Y0,W,H){\n'+campo+'}\nfunction l117Draw(){');
 r('x.setTransform(1,0,0,1,0,0);x.fillStyle="#0b1a10";x.fillRect(0,0,cv.width,cv.height);x.setTransform(v.d,0,0,v.d,0,0);\n const P=(a,b)=>l117ToS(a,b)','const P=(a,b)=>l117ToS(a,b)')}
r('h=G.cv.parentElement.clientHeight,d=Math.min(2,devicePixelRatio||1);G.cv.width=Math.round(w*d)','h=G.cv.parentElement.clientHeight,d=Math.min(l218Touch()?1.5:2,devicePixelRatio||1)*L230.q;G.q230=L230.q;G.cv.width=Math.round(w*d)');
r('function l117Frame(now){const G=FB7G;if(!G)return;','function l117Frame(now){const G=FB7G;if(!G)return;l230Dpr(2);if(G.q230!==L230.q)l117Fit();');
// Pebolim: mesa guardada
{const mesa=corta(' const wd=x.createLinearGradient(0,0,PB.W,0)',' /* sombras + bola antes das varas */');
 r(mesa,' x.setTransform(1,0,0,1,0,0);x.drawImage(l230Sprite("pebolim|"+cv.width+"|"+cv.height,cv.width,cv.height,g=>{g.setTransform(s,0,0,s,0,0);pbTable(g)}),0,0);x.setTransform(s,0,0,s,0,0);\n');
 r('function pbDraw(){','function pbTable(x){\n'+mesa+'}\nfunction pbDraw(){')}
r('const s=Math.min(w/PB.W,h/PB.H),dpr=Math.min(2,window.devicePixelRatio||1);','const s=Math.min(w/PB.W,h/PB.H),dpr=Math.min(2,window.devicePixelRatio||1)*L230.q;PBG.q230=L230.q;');
r('function pbFrame(ts){const G=PBG;if(!G)return;','function pbFrame(ts){const G=PBG;if(!G)return;l230Dpr(2);if(G.q230!==L230.q)pbFit();');
// Sinuca
r('const W=cv.clientWidth,H=cv.clientHeight,d=Math.min(2,window.devicePixelRatio||1),k=W+"x"+H+"x"+d;','const W=cv.clientWidth,H=cv.clientHeight,d=l230Dpr(2,!!L208UI.anim),k=W+"x"+H+"x"+d;');
// Basquete: arquibancada e quadra guardadas já no tamanho da tela
r('const dpr=Math.min(g.online?(g.online.lowRes?1:1.25):1.5,window.devicePixelRatio||1,Math.sqrt(1800000/(W*H)));','const dpr=l230Dpr(Math.min(g.online?(g.online.lowRes?1:1.25):1.5,Math.sqrt(1800000/(W*H))),!g.pause);');
r(` ctx.fillStyle="#0b1018";ctx.fillRect(0,0,W,H);
 for(let i=0;i<22;i++){ctx.fillStyle=i%2?"#1c2838":"#16202c";ctx.fillRect(0,i*(H/22),W,H/22+1)}
 ctx.fillStyle="#0e1622";ctx.fillRect(0,0,W,18);ctx.fillRect(0,H-18,W,18);
 const sc=Math.min(W/L191_CW,H/L191_CH),ox=(W-L191_CW*sc)/2,oy=(H-L191_CH*sc)/2;
 ctx.save();ctx.translate(ox,oy);ctx.scale(sc,sc);
 if(g.shake>0)ctx.translate((Math.random()-.5)*7,(Math.random()-.5)*7);
 l205DrawStaticCourt(ctx,g);
`,` const sc=Math.min(W/L191_CW,H/L191_CH),ox=(W-L191_CW*sc)/2,oy=(H-L191_CH*sc)/2;
 const sx=g.shake>0?(Math.random()-.5)*7:0,sy=g.shake>0?(Math.random()-.5)*7:0;
 ctx.setTransform(1,0,0,1,0,0);ctx.drawImage(l230Sprite("basquete|"+cv.width+"|"+cv.height,cv.width,cv.height,c=>{c.setTransform(dpr,0,0,dpr,0,0);
  c.fillStyle="#0b1018";c.fillRect(0,0,W,H);
  for(let i=0;i<22;i++){c.fillStyle=i%2?"#1c2838":"#16202c";c.fillRect(0,i*(H/22),W,H/22+1)}
  c.fillStyle="#0e1622";c.fillRect(0,0,W,18);c.fillRect(0,H-18,W,18);
  c.translate(ox,oy);c.scale(sc,sc);l190BbDrawCourt(c,{t:0,netT:0})}),sx*sc*dpr,sy*sc*dpr);ctx.setTransform(dpr,0,0,dpr,0,0);
 ctx.save();ctx.translate(ox,oy);ctx.scale(sc,sc);ctx.translate(sx,sy);
 l205DrawNet(ctx,g);
`);
{const st=corta('function l205DrawStaticCourt(ctx,g){','function l190BbDrawCourt(ctx,g){');
 r(st,'function l205DrawNet(ctx,g){\n if(g.netT>0){ctx.save();ctx.strokeStyle="rgba(255,222,122,"+Math.min(.8,g.netT*2)+")";ctx.lineWidth=3;ctx.beginPath();ctx.arc(g.netSide?L191_HX1:L191_HX0,L191_HY,22+8*Math.sin(g.t*14),0,7);ctx.stroke();ctx.restore()}\n}\n')}
// Mineração
r('dp=Math.min(2,window.devicePixelRatio||1);cv.width=Math.max(200,r.width*dp)','dp=Math.min(document.body.classList.contains("pc")?2:1.5,window.devicePixelRatio||1)*L230.q;G.q230=L230.q;cv.width=Math.max(200,r.width*dp)');
r('const G=L76.G;let dt=Math.min(.05,(t-G.last)/1000);G.last=t;','const G=L76.G;let dt=Math.min(.05,(t-G.last)/1000);G.last=t;l230Dpr(2);if(G.q230!==L230.q)l230Resize(G);');
r('function l76Size(){','/* muda a nitidez no meio da partida sem tirar nada do lugar */\nfunction l230Resize(G){const w=G.W,r=G.sr;l76Size();const k=G.W/w;for(const L of [G.ng,G.mt,G.pt,G.pop])for(const o of L)for(const p of ["x","y","vx","vy","r","rr","s"])if(typeof o[p]==="number")o[p]*=k}\nfunction l76Size(){');
r(` const bg=c.createRadialGradient(W*.7,H*.25,0,W*.5,H*.5,Math.max(W,H)*.8);bg.addColorStop(0,"#2a1446");bg.addColorStop(.45,"#0c0a1e");bg.addColorStop(1,"#030308");c.fillStyle=bg;c.fillRect(-20,-20,W+40,H+40);`,
  ` c.drawImage(l230Sprite("espaco|"+W+"|"+H,W/4,H/4,g=>{g.scale(.25,.25);const bg=g.createRadialGradient(W*.7,H*.25,0,W*.5,H*.5,Math.max(W,H)*.8);bg.addColorStop(0,"#2a1446");bg.addColorStop(.45,"#0c0a1e");bg.addColorStop(1,"#030308");g.fillStyle=bg;g.fillRect(0,0,W+4,H+4)}),-20,-20,W+40,H+40);`);
{const rocha=corta('const n=G.rocks.length;c.beginPath();for(let i=0;i<=n;i++)',' G.vn.forEach(v=>{const col=l75O(v.k)[3],r=l76Surf(G,v.a)');
 const recorte=rocha.slice(0,rocha.indexOf('\n'));
 r(rocha,`if(!G.id230)G.id230=Math.random();const R2=Math.ceil(G.Ra*1.2);c.drawImage(l230Sprite("rocha|"+G.id230+"|"+R2,R2*2,R2*2,g=>{g.translate(R2,R2);l230Rock(g,G,dp)}),-R2,-R2);
 c.save();{${recorte}}c.clip();
`);
 r('function l76Draw(G){','function l230Rock(c,G,dp){'+rocha.replace(/\n c\.save\(\);c\.clip\(\);/,'\n c.save();c.clip();')+' c.restore()}\nfunction l76Draw(G){')}
r('c.globalAlpha=al;c.shadowColor=col;c.shadowBlur=v.ok?14*dp:0;c.strokeStyle=col;c.lineWidth=G.Ra*.09*(v.ok?.4+.6*v.hp/v.max:.3);c.beginPath();c.arc(0,0,r*.93,v.a-v.w,v.a+v.w);c.stroke();',
  'c.strokeStyle=col;const lw=G.Ra*.09*(v.ok?.4+.6*v.hp/v.max:.3);c.beginPath();c.arc(0,0,r*.93,v.a-v.w,v.a+v.w);if(v.ok)for(const [e,o] of [[20,.12],[11,.2]]){c.globalAlpha=o;c.lineWidth=lw+e*dp;c.stroke()}c.globalAlpha=al;c.lineWidth=lw;c.stroke();');
r('c.lineTo(px-s*.6,py);c.fill()}c.shadowBlur=0;c.globalAlpha=1});','c.lineTo(px-s*.6,py);c.fill()}c.globalAlpha=1});');
r('c.globalAlpha=Math.min(1,g.l/2);c.shadowColor=col;c.shadowBlur=12*dp;c.fillStyle=col;','c.globalAlpha=Math.min(1,g.l/2);{const k=g.rr+13*dp;c.drawImage(l230Glow(col),-k,-k,k*2,k*2)}c.fillStyle=col;');
r('c.fill();c.restore()});c.globalAlpha=1;c.shadowBlur=0;\n /* meteoros */','c.fill();c.restore()});c.globalAlpha=1;\n /* meteoros */');
r('c.strokeStyle=col;c.shadowColor=col;c.shadowBlur=18*dp;c.lineWidth=(5+Math.random()*2)*dp;c.beginPath();c.moveTo(G.sx,G.sy);c.lineTo(G.hx,G.hy);c.stroke();c.strokeStyle="#fff";',
  'c.strokeStyle=col;c.beginPath();c.moveTo(G.sx,G.sy);c.lineTo(G.hx,G.hy);for(const [e,o] of [[22,.12],[13,.22],[5+Math.random()*2,1]]){c.globalAlpha=o;c.lineWidth=e*dp;c.stroke()}{const k=26*dp;c.drawImage(l230Glow(col),G.hx-k,G.hy-k,k*2,k*2)}c.strokeStyle="#fff";');
// Mapa: colisão por região
r('function l141Hit(x,y,rad){for(const s of L141.solids){','function l141Hit(x,y,rad){for(const s of l230Near(x,y,rad)){');
{const chao=corta(' /* chão dos quarteirões e calçadas */',' /* chão especial */');
 r(chao,' l230Ground(c,dpr*z,vx0,vx1,vy0,vy1);\n');r('function l141Draw(){','function l141Ground(c,vis,vx0,vx1,vy0,vy1){\n'+chao+'}\nfunction l141Draw(){')}
r('function l190EkDraw(c,vis,t,night){','function l190EkDraw(c,vis,t,night){\n if(!vis(-1e5,L190_EK_OY-1e4,1e6,1e4-L190_EK_OY+L141_RW))return;');
// Passeio do Hero Combat: torres distantes
{const t=corta('off=cx*z*.1;for(let i=-2;i<W/(70*z)+3;i++)',' try{hcSkyline(c,cx,z,W,gy,p.map');r(','+t,';l230Far(c,cx,z,W,gy,far);\n')}
// Lançamento espacial
r('function l40Draw(G,o){const cv=G.q_("cv"),dpr=Math.min(2,window.devicePixelRatio||1)','function l40Draw(G,o){const cv=G.q_("cv"),dpr=l230Dpr(document.body.classList.contains("pc")?2:1.5)');
// menu escondido atrás do jogo
r('body.l218-on{overflow:hidden}','body.l230-on>:is(#top,#v,#nav,#pcside,#l21-fab){visibility:hidden}body.l230-on::before,body.l230-on::after{animation:none!important}\nbody.l218-on{overflow:hidden}');
// versão, módulo e Dev Log
r('· v229</title>','· v230</title>');h=h.replace(/l214ver=229\b/g,'l214ver=230');r('L43_VER="v229"','L43_VER="v230"');
const log='try{L81_LOG.unshift(["Lote 230","27/12/2026","Minigames leves no celular",`MINIGAMES\n- Hero Combat, basquete, futebol de botão, pebolim, sinuca, mineração e mapa 2D ficaram mais leves: prédios, campo, quadra e mesa são desenhados uma vez e reaproveitados.\n- O menu que fica atrás do jogo para de ser refeito enquanto você joga.\n- Se o celular não der conta, a nitidez baixa sozinha para o movimento continuar liso.`])}catch(e){}\n';
const k=h.indexOf('try{L81_LOG.unshift(["Lote 229"'),ke=h.indexOf('</script>',k);if(k<0)throw Error('sem dev log 229');
h=h.slice(0,ke)+'\n'+log+'</script>\n<script>\n'+fs.readFileSync(path.join(__dirname,'lote230.js'),'utf8')+h.slice(ke);
fs.writeFileSync(F('index.html'),h);
// espelho usado pelos testes 208 e 219
{const f=F('dev/sinuca208.js'),a='d=Math.min(2,window.devicePixelRatio||1),k=W+"x"',s=fs.readFileSync(f,'utf8');if(s.split(a).length!==2)throw Error('espelho da sinuca');fs.writeFileSync(f,s.replace(a,'d=l230Dpr(2,!!L208UI.anim),k=W+"x"'))}
