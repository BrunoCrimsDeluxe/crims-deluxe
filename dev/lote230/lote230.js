/* ===== Lote 230 · Minigames leves no celular =====
   1) O que não muda na tela (prédios, gramado, quadra, mesa) é desenhado uma vez e reaproveitado.
   2) Com um jogo aberto, a tela do menu que fica atrás para de ser refeita e pintada.
   3) Se o aparelho não der conta, a nitidez do jogo baixa sozinha até o movimento ficar liso. */
const L230={q:1,fix:false,last:0,n:0,sum:0,skip:0,base:0,prev:1,dirty:false,sp:new Map(),px:0};

/* nitidez: cada jogo chama uma vez por quadro. Só baixa; se baixar não ajudou, volta e não mexe mais. */
const L230_STEP=[1,.8,.65],L230_LIM=24;
function l230Dpr(max,moving=true){
 const now=performance.now(),d=now-L230.last;L230.last=now;
 if(!moving||d>600||d<=0){L230.n=L230.sum=0;L230.skip=5}
 else if(L230.skip>0)L230.skip--;
 else if(!L230.fix){L230.n++;L230.sum+=d;if(L230.n>=50||L230.sum>1500&&L230.n>=6)l230Judge(L230.sum/L230.n)}
 return Math.max(.75,Math.min(max,window.devicePixelRatio||1)*L230.q);
}
function l230Judge(ms){
 L230.n=L230.sum=0;L230.skip=12;const i=L230_STEP.indexOf(L230.q);
 if(L230.base&&ms>L230.base*.92){L230.q=L230.prev;L230.fix=true;return}
 if(ms>L230_LIM&&i<L230_STEP.length-1){L230.base=ms;L230.prev=L230.q;L230.q=L230_STEP[ms>45?L230_STEP.length-1:i+1]}else L230.base=0;
}

/* desenhos guardados (limite de 24 milhões de pontos, sai o menos usado) */
function l230Sprite(key,w,h,draw){
 let s=L230.sp.get(key);if(s){L230.sp.delete(key);L230.sp.set(key,s);return s}
 s=document.createElement("canvas");s.width=Math.max(1,Math.ceil(w));s.height=Math.max(1,Math.ceil(h));draw(s.getContext("2d"));
 L230.sp.set(key,s);L230.px+=s.width*s.height;
 for(const [k,o] of L230.sp){if(L230.px<=24e6||k===key)break;L230.sp.delete(k);L230.px-=o.width*o.height;o.width=o.height=0}
 return s;
}
/* escala em que o desenho é guardado: três tamanhos, para o zoom da luta não refazer nada */
function l230Lv(c,z){const m=c.getTransform(),k=z*Math.hypot(m.a,m.b);return k<=.8?.8:k<=1.3?1.3:2.2}

/* ---------- Hero Combat ---------- */
{const _s=hcShade,M_=new Map();hcShade=function(hex,k){const id=hex+k;let v=M_.get(id);if(v===undefined){if(M_.size>4000)M_.clear();v=_s(hex,k);M_.set(id,v)}return v}}
/* prédios do fundo: guardados de 6 em 6, na mesma ordem de sorteio de antes */
hcSkyline=function(c,cx,z,W,gy,p,t){
 const haze=p[1]||"#cfe3f5",lv=l230Lv(c,z);
 const N=6,layer=(k,slot,hmin,hmax,fade,seed)=>{const off=cx*z*k,pw=slot*N,w=pw+16,h=hmax+44,q0=Math.floor((off-8*z)/(pw*z)),q1=Math.floor((off+W+8*z)/(pw*z));
  for(let q=q0;q<=q1;q++){const s=l230Sprite("sky|"+haze+"|"+seed+"|"+q+"|"+lv,w*lv,h*lv,g=>{g.scale(lv,lv);g.translate(8,h);for(let i=0;i<N;i++){g.save();g.translate(i*slot,0);l230Bld(g,haze,q*N+i,slot,hmin,hmax,fade,seed);g.restore()}});
   c.drawImage(s,q*pw*z-off-8*z,gy-h*z,w*z,h*z)}};
 layer(.3,120,200,430,.55,7);
 {const hg=c.createLinearGradient(0,gy-320*z,0,gy);hg.addColorStop(0,haze+"00");hg.addColorStop(1,haze+"66");c.fillStyle=hg;c.fillRect(0,gy-320*z,W,320*z)}
 layer(.55,165,130,300,.22,19);
 const fg=c.createLinearGradient(0,gy-60*z,0,gy);fg.addColorStop(0,"rgba(0,0,0,0)");fg.addColorStop(1,"rgba(0,0,0,.18)");c.fillStyle=fg;c.fillRect(0,gy-60*z,W,60*z);
};
const L230_FAC=["#b8b2a6","#9c8f80","#a65a44","#8a4a3a","#7d8a96","#5f7488","#c9c1b0","#6e6a66","#d8d2c4","#4f6478"];
function l230Bld(c,haze,wx,sw,hmin,hmax,fade,seed){
 const rr=hcRng(wx*131+seed),bw=sw*(.72+rr()*.26),h=hmin+rr()*(hmax-hmin),bx=(sw-bw)*rr(),top=-h;
 const base=hcMixC(L230_FAC[Math.floor(rr()*L230_FAC.length)],haze,fade),glass=rr()<.28;
 const g=c.createLinearGradient(bx,0,bx+bw,0);g.addColorStop(0,hcShade(base,-.08));g.addColorStop(.7,base);g.addColorStop(1,hcShade(base,-.22));c.fillStyle=g;c.fillRect(bx,top,bw,h);
 c.fillStyle=hcShade(base,-.18);c.fillRect(bx-2,top-4,bw+4,5);
 const r2=rr();if(r2<.35){c.fillStyle=hcMixC("#5a5f66",haze,fade);c.fillRect(bx+bw*.2,top-16,bw*.22,12);c.fillRect(bx+bw*.24,top-4,2,4);c.fillRect(bx+bw*.38,top-4,2,4)}
 else if(r2<.6){c.fillStyle=hcMixC("#3a3d42",haze,fade);c.fillRect(bx+bw*.6,top-34,2,30);c.fillStyle="#ff4a3a";c.fillRect(bx+bw*.6-1,top-36,4,3)}
 else if(r2<.8){c.fillStyle=hcMixC("#7a7f86",haze,fade);c.fillRect(bx+bw*.55,top-9,bw*.3,9)}
 const cw=glass?10:9,ch=glass?14:13,gx=glass?4:7,gyy=glass?5:9,cols=Math.max(1,Math.floor((bw-8)/(cw+gx))),rows=Math.max(1,Math.floor((h-26)/(ch+gyy))),x0=bx+(bw-cols*(cw+gx)+gx)/2;
 const on=hcMixC("#ffe2a0",haze,fade*.6),offC=hcMixC(glass?"#6f9fc6":"#4c5a6a",haze,fade);
 for(let a=0;a<cols;a++)for(let b=0;b<rows;b++){const lit=rr()<.22,wy=top+12+b*(ch+gyy);c.fillStyle=lit?on:offC;c.fillRect(x0+a*(cw+gx),wy,cw,ch);
  if(!glass){c.fillStyle="rgba(0,0,0,.12)";c.fillRect(x0+a*(cw+gx),wy+ch-2,cw,2)}}
 if(glass){c.fillStyle="rgba(255,255,255,.10)";c.beginPath();c.moveTo(bx,top);c.lineTo(bx+bw*.35,top);c.lineTo(bx,top+h*.5);c.fill()}
 if(fade<.4){c.fillStyle=hcShade(base,-.3);c.fillRect(bx,-18,bw,18);c.fillStyle=["#c83232","#2f6fd8","#2a9a5a","#e8a23a"][Math.floor(rr()*4)];c.fillRect(bx+3,-22,bw-6,5)}
}
/* sombra das bordas: o degradê é suave, então basta um desenho pequeno esticado */
hcVignette=function(c,W,H,k){
 const w=192,h=Math.max(16,Math.round(192*H/W)),s=l230Sprite("vig|"+h+"|"+k,w,h,g=>{const r=g.createRadialGradient(w/2,h/2,Math.min(w,h)*.35,w/2,h/2,Math.hypot(w,h)*.62);r.addColorStop(0,"rgba(0,0,0,0)");r.addColorStop(1,`rgba(0,0,0,${k})`);g.fillStyle=r;g.fillRect(0,0,w,h)});
 c.drawImage(s,0,0,W,H);
};
/* torres distantes do passeio, guardadas de 8 em 8 */
function l230Far(c,cx,z,W,gy,far){
 const lv=l230Lv(c,z),off=cx*z*.1,pw=560,w=pw+24,h=524;
 for(let q=Math.floor((off-24*z)/(pw*z));q<=Math.floor((off+W)/(pw*z));q++){
  const s=l230Sprite("far|"+far+"|"+q+"|"+lv,w*lv,h*lv,g=>{g.scale(lv,lv);for(let i=0;i<8;i++){const rr=hcRng((q*8+i)*31+9),bw=50+rr()*40,bh=180+rr()*300,x=i*70;
   g.fillStyle=far;g.fillRect(x,h-bh,bw,bh);if(rr()<.3)g.fillRect(x+bw/2-1,h-bh-40,2,40);g.fillStyle="#ffffff10";for(let y=h-bh+10;y<h;y+=14)g.fillRect(x+4,y,bw-8,3)}});
  c.drawImage(s,q*pw*z-off,gy-h*z,w*z,h*z)}
}
/* passeio pela cidade: fachadas guardadas; só a porta em destaque é desenhada a cada quadro */
let L230_BN=0;
{const _f=l162Filler;l162Filler=function(c,b,tx,gy,z){
  const lv=l230Lv(c,z),w=b.w+40,h=b.h+80;if(!b.l230)b.l230=++L230_BN;
  const s=l230Sprite("fil|"+b.l230+"|"+lv,w*lv,h*lv,g=>{g.scale(lv,lv);_f(g,b,()=>w/2,h,1)});
  c.drawImage(s,tx(b.x)-w/2*z,gy-h*z,w*z,h*z)}}
{const _d=l162DoorBld;l162DoorBld=function(c,d,W,tx,gy,z){
  const k=d[0],lv=l230Lv(c,z),w=520,h=530,t=W.t%6<3?0:3,own=k==="casa"&&hcCasaTem(W.ci)?1:0;
  const s=l230Sprite("por|"+k+"|"+W.ci+"|"+t+"|"+own+"|"+lv,w*lv,h*lv,g=>{g.scale(lv,lv);_d(g,d,{ci:W.ci,t,near:null},()=>w/2,h,1)});
  const x=tx(d[1]),base=gy-8*z;c.drawImage(s,x-w/2*z,gy-h*z,w*z,h*z);
  if(W.near&&W.near.p===k){c.strokeStyle="#f2e6b0";c.lineWidth=3*z;c.strokeRect(x-44*z,base-98*z,88*z,98*z);c.fillStyle="#f2e6b0";c.font=`900 ${22*z}px system-ui,sans-serif`;c.textAlign="center";c.fillText("▼",x,base-106*z+Math.sin(W.t*6)*4*z)}}}

/* ---------- Mineração: brilho sem shadowBlur (o desfoque era recalculado a cada quadro) ---------- */
function l230Glow(col){return l230Sprite("glow|"+col,64,64,g=>{const r=g.createRadialGradient(32,32,0,32,32,32);r.addColorStop(0,col+"cc");r.addColorStop(.4,col+"55");r.addColorStop(1,col+"00");g.fillStyle=r;g.fillRect(0,0,64,64)})}

/* ---------- Mapa: colisão por região (antes cada passo conferia todos os obstáculos da cidade) ---------- */
const L230_G={a:null,n:-1,m:null},L230_C=256;
function l230Near(x,y,rad){
 const S_=L141.solids,G=L230_G;
 if(G.a!==S_||G.n!==S_.length){G.a=S_;G.n=S_.length;G.m=new Map();
  for(const s of S_){const e=s.t==="r"?[s.x,s.y,s.x+s.w,s.y+s.h]:s.t==="c"?[s.x-s.r,s.y-s.r,s.x+s.r,s.y+s.r]:[s.x-s.rx,s.y-s.ry,s.x+s.rx,s.y+s.ry];
   for(let i=Math.floor(e[0]/L230_C);i<=Math.floor(e[2]/L230_C);i++)for(let j=Math.floor(e[1]/L230_C);j<=Math.floor(e[3]/L230_C);j++){const k=i*4096+j,l=G.m.get(k);if(l)l.push(s);else G.m.set(k,[s])}}}
 const i0=Math.floor((x-rad)/L230_C),i1=Math.floor((x+rad)/L230_C),j0=Math.floor((y-rad)/L230_C),j1=Math.floor((y+rad)/L230_C);
 if(i0===i1&&j0===j1)return G.m.get(i0*4096+j0)||[];
 const o=[];for(let i=i0;i<=i1;i++)for(let j=j0;j<=j1;j++){const l=G.m.get(i*4096+j);if(l)o.push(...l)}return o;
}

/* ruas, calçadas e faixas do mapa: guardadas em pedaços de 600 x 600 */
function l230Ground(c,k,vx0,vx1,vy0,vy1){
 const T=600,p=2,kk=k,m=c.getTransform();c.save();c.setTransform(1,0,0,1,0,0);
 for(let i=Math.floor(vx0/T);i*T<vx1;i++)for(let j=Math.floor(vy0/T);j*T<vy1;j++){
  const x=i*T-p,y=j*T-p,w=T+p*2;if(x>L141_WX||y>L141_WY||x+w<-40||y+w<-40)continue;
  const s=l230Sprite("chao|"+i+"|"+j+"|"+kk.toFixed(4),w*kk,w*kk,g=>{g.fillStyle="#2d4a2a";g.fillRect(0,0,w*kk+1,w*kk+1);g.setTransform(kk,0,0,kk,-x*kk,-y*kk);
   const a=x-60,b=x+w+60,d=y-60,e=y+w+200;l141Ground(g,(X,Y,A,B)=>X+A>a&&X<b&&Y+B>d&&Y<e,a,b,d,e)});
  c.drawImage(s,Math.round(m.e+x*kk),Math.round(m.f+y*kk))}
 c.restore();
}

/* ---------- menu parado enquanto um jogo cobre a tela ---------- */
function l230Busy(){return !!(l218Cur()||L141.on||L76)}
function l230Cover(){const on=l230Busy();document.body.classList.toggle("l230-on",on);if(!on&&L230.dirty){L230.dirty=false;try{R(1)}catch(e){console.error("L230 R",e)}}}
{const _r=R;R=function(){if(l230Busy()){L230.dirty=true;return}L230.dirty=false;return _r.apply(this,arguments)}}
{const _b=l21Btn;l21Btn=function(){if(!l230Busy())return _b.apply(this,arguments)}}
{const _s=l218Sync;l218Sync=function(){const r=_s.apply(this,arguments);l230Cover();return r}}
for(const [get,set] of [[()=>l141Open,f=>l141Open=f],[()=>l141Close,f=>l141Close=f],[()=>l76Open,f=>l76Open=f],[()=>l76Close,f=>l76Close=f]]){const f=get();set(function(){try{return f.apply(this,arguments)}finally{l230Cover()}})}
