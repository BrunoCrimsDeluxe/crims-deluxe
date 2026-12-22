/* Lote 208 - Escolta policial defensiva e mesa da Praça de Lazer. */
function l208Bandit(f){return !!(f&&!f.dead&&!f.ally&&!f.cop&&!f.T?.[2]&&["trafic","ladrao","capanga","chefe","assalt"].includes(f.ty)&&l142Active(f))}
function l208GuardTarget(n,pl,foes){
 let best=null,score=Infinity;for(const f of foes){if(!l208Bandit(f))continue;const d=Math.hypot(f.x-pl.x,f.y-pl.y),g=Math.hypot(f.x-n.x,f.y-n.y);if(d>390||g>520)continue;
  const v=d+g*.25-(f.st==="chase"?160:0);if(v<score){score=v;best=f}}return best
}
const L208GuardPaths=new WeakMap();
function l208GuardPath(n,q){const now=performance.now(),old=L208GuardPaths.get(n);if(old&&now-old.t<150&&Math.hypot(old.x-q.x,old.y-q.y)<30)return old.ok;const ok=!l141Hit(q.x,q.y,13)&&l183Clear(n.x,n.y,q.x,q.y);L208GuardPaths.set(n,{t:now,x:q.x,y:q.y,ok});return ok}
function l208GuardStep(n,pl,dt,slot,driving,foes){
 if(driving||Math.hypot(n.x-pl.x,n.y-pl.y)>440)return l205EscortRecruit(n,pl,dt,slot,driving);
 const f=l208GuardTarget(n,pl,foes);if(!f)return l205EscortRecruit(n,pl,dt,slot,false);
 const dx=f.x-pl.x,dy=f.y-pl.y,d=Math.hypot(dx,dy)||1,ux=dx/d,uy=dy/d,spread=slot===0?0:(slot%2?1:-1)*Math.ceil(slot/2)*23;
 const ahead=Math.max(12,Math.min(125,d-25)),q={x:pl.x+ux*ahead-uy*spread,y:pl.y+uy*ahead+ux*spread};
 const close=Math.hypot(n.x-q.x,n.y-q.y);n.mv=false;
 if(close>7&&l208GuardPath(n,q))l200Walk(n,q,dt,245);
 else if(close>7){const alt={x:pl.x+ux*Math.min(55,ahead),y:pl.y+uy*Math.min(55,ahead)};if(!l141Hit(alt.x,alt.y,13)&&l183Clear(n.x,n.y,alt.x,alt.y))l200Walk(n,alt,dt,210);else if(Math.hypot(n.x-pl.x,n.y-pl.y)>175)l205EscortRecruit(n,pl,dt,slot,false)}
 const ex=f.x-n.x,ey=f.y-n.y;n.face=Math.abs(ex)>Math.abs(ey)?(ex>0?"r":"l"):(ey>0?"d":"u");
}
function l208ShieldGuard(pl,f,guards){if(!pl||!l208Bandit(f)||l144St().drv)return null;const dx=f.x-pl.x,dy=f.y-pl.y,d=Math.hypot(dx,dy);if(d>390||d<1||!l183Clear(f.x,f.y,pl.x,pl.y))return null;
 let best=null,score=Infinity;for(const n of guards){if(n.noCarro||n.ai?.l203Selected||n.ai?.l200Hold||n.hp<=0)continue;const x=n.x-pl.x,y=n.y-pl.y,along=(x*dx+y*dy)/d,lateral=Math.abs(x*dy-y*dx)/d;
  if(along<4||along>d+10||along>145||lateral>40||!l183Clear(n.x,n.y,f.x,f.y)||!l183Clear(n.x,n.y,pl.x,pl.y))continue;
  const s=lateral+along*.2;if(s<score){score=s;best=n}}return best
}
function l208PoolSpot(){return{x:L149_PZ.ox+420,y:L149_PZ.oy+430,w:150,h:78}}
function l208PoolAt(p,b=l208PoolSpot()){return Math.abs(p.x-b.x)<=b.w/2+10&&Math.abs(p.y-b.y)<=b.h/2+12}
function l208PoolMapDraw(c,b){const x=b.x-b.w/2,y=b.y-b.h/2;c.save();c.fillStyle="#0004";c.beginPath();c.ellipse(b.x+5,b.y+28,83,27,0,0,7);c.fill();c.fillStyle="#38231b";c.fillRect(x+9,y+20,15,68);c.fillRect(x+b.w-24,y+20,15,68);c.fillStyle="#795038";l141RR(c,x,y,b.w,b.h,10);c.fill();c.strokeStyle="#d9b385";c.lineWidth=2;c.stroke();c.fillStyle="#1d6b54";l141RR(c,x+9,y+9,b.w-18,b.h-18,5);c.fill();c.fillStyle="#151b1b";for(const px of [x+10,b.x,x+b.w-10])for(const py of [y+9,y+b.h-9]){c.beginPath();c.arc(px,py,5,0,7);c.fill()}for(const [i,bx,by] of [[0,b.x-38,b.y],[1,b.x+23,b.y],[2,b.x+31,b.y-5],[3,b.x+31,b.y+5],[9,b.x+39,b.y]]){c.fillStyle=L208P.colors[i];c.beginPath();c.arc(bx,by,3.6,0,7);c.fill()}c.font="800 15px system-ui";c.textAlign="center";c.lineWidth=4;c.strokeStyle="#16211c";c.fillStyle="#f4f4dd";c.strokeText("🎱 Sinuca",b.x,y-9);c.fillText("🎱 Sinuca",b.x,y-9);c.restore()}
function l208OpenFromMap(){if(l144St().drv){l141Msg("Saia do veículo para jogar sinuca.",1500);return true}if(L208UI.el)return true;L141.joy=null;l141Close();l208Open(true);return true}
{const old=l141Build;l141Build=function(){old.apply(this,arguments);if(!L141.solids.some(s=>s.l208Pool)){const b=l208PoolSpot();L141.solids.push({t:"r",x:b.x-b.w/2,y:b.y-b.h/2,w:b.w,h:b.h,l208Pool:true})}}}
{const old=L141.hookO;L141.hookO=function(c,O,vis,t){if(old)old(c,O,vis,t);const b=l208PoolSpot();if(vis(b.x-95,b.y-65,190,130))O.push({y:b.y+b.h/2,f:()=>l208PoolMapDraw(c,b)})}}
{const old=L141.hookOpen;L141.hookOpen=function(el){if(old)old(el);const cv=el.querySelector(".l141-cv");if(!cv)return;let tap=null;
 cv.addEventListener("pointerdown",e=>{tap=l208PoolAt(l183World(cv,e))?{x:e.clientX,y:e.clientY,t:performance.now()}:null},true);
 cv.addEventListener("pointercancel",()=>{tap=null},true);
 cv.addEventListener("click",e=>{const t=tap;tap=null;if(!t||performance.now()-t.t>650||Math.hypot(t.x-e.clientX,t.y-e.clientY)>12||!l208PoolAt(l183World(cv,e)))return;e.preventDefault();e.stopImmediatePropagation();l208OpenFromMap()},true)
}}
{const old=L141.onE;L141.onE=function(){const p=L141.pl,b=l208PoolSpot();if(p&&Math.hypot(p.x-b.x,p.y-b.y)<125&&!l144St().drv)return l208OpenFromMap();return old?old.apply(this,arguments):false}}
