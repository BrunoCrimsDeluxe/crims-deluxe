/* Lote 208 - Sinuca Clube Deluxe: física determinística de nove bolas, interface e rede por tacada. */
const L208P={w:1000,h:500,r:11.5,step:1/90,max:540,holes:[[0,0],[500,0],[1000,0],[0,500],[500,500],[1000,500]],colors:["#f9f8ef","#e7b923","#2464c6","#cf3436","#7935ae","#ef8126","#2c8659","#8c273a","#151921","#e6be2d"]};
function l208Rack(){const balls=[[0,250,250,1]],rows=[[1],[2,3],[4,9,5],[6,7],[8]];rows.forEach((row,i)=>row.forEach((id,j)=>balls.push([id,700+20.2*i,250+(j-(row.length-1)/2)*23.3,1])));return {balls:balls.sort((a,b)=>a[0]-b[0]),turn:0,winner:null,seq:0,msg:"Abertura · acerte primeiro a bola 1."}}
function l208Low(st){return st.balls.find(b=>b[0]>0&&b[3])?.[0]||9}
function l208Respawn(balls,id,x,y){const b=balls[id];for(let i=0;i<40;i++){const qx=i===0?x:50+(i%10)*95,qy=i===0?y:65+Math.floor(i/10)*120;if(balls.every(o=>!o[3]||o[0]===id||Math.hypot(o[1]-qx,o[2]-qy)>24)){b[1]=qx;b[2]=qy;b[3]=1;return}}b[1]=x;b[2]=y;b[3]=1}
/* Lote 219: física 2. Passos menores quando a bola está rápida, batida calculada no instante exato do contato e efeito na branca.
   sx: efeito lateral (-1 esquerda, 1 direita); sy: 1 segue, -1 volta. A mesma conta roda no servidor em cd3_pool208.solve2. */
function l208Begin(st,angle,power,sx=0,sy=0){const b=st.balls.map(x=>[...x]),vx=Array(10).fill(0),vy=Array(10).fill(0),v=60+Math.max(0,Math.min(1,power))*1440;vx[0]=Math.cos(angle)*v;vy[0]=Math.sin(angle)*v;return {start:st,balls:b,vx,vy,sx:sx||0,sy:sy||0,fx:0,fy:0,ticks:0,first:0,potted:[],done:false,result:null}}
function l208Physics(g){
 if(g.done)return true;const b=g.balls,vx=g.vx,vy=g.vy,r=L208P.r;let top=0;for(let i=0;i<10;i++)top=Math.max(top,vx[i]*vx[i]+vy[i]*vy[i]);
 const n=Math.max(1,Math.min(4,Math.ceil(Math.sqrt(top)/360))),h=1/90/n;
 for(let k=0;k<n;k++){
  for(let i=0;i<10;i++){const q=b[i];if(!q[3])continue;q[1]+=vx[i]*h;q[2]+=vy[i]*h;
   if((q[1]<22||q[1]>978||Math.abs(q[1]-500)<22)&&(q[2]<22||q[2]>478)){q[3]=0;vx[i]=vy[i]=0;g.potted.push(i);if(!i)g.fx=g.fy=0;continue}
   let t=0;
   if(q[1]<r){q[1]=r;t=Math.abs(vx[i]);vx[i]=t*.83;if(!i&&t>0){vy[0]-=g.sx*t*.5;g.sx*=.5;g.fx*=-.5}}else if(q[1]>1000-r){q[1]=1000-r;t=Math.abs(vx[i]);vx[i]=-t*.83;if(!i&&t>0){vy[0]+=g.sx*t*.5;g.sx*=.5;g.fx*=-.5}}
   if(q[2]<r){q[2]=r;t=Math.abs(vy[i]);vy[i]=t*.83;if(!i&&t>0){vx[0]+=g.sx*t*.5;g.sx*=.5;g.fy*=-.5}}else if(q[2]>500-r){q[2]=500-r;t=Math.abs(vy[i]);vy[i]=-t*.83;if(!i&&t>0){vx[0]-=g.sx*t*.5;g.sx*=.5;g.fy*=-.5}}
  }
  for(let i=0;i<9;i++){if(!b[i][3])continue;for(let j=i+1;j<10;j++){if(!b[j][3])continue;
   let dx=b[j][1]-b[i][1],dy=b[j][2]-b[i][2],d2=dx*dx+dy*dy;if(d2>=529)continue;
   const rx=vx[j]-vx[i],ry=vy[j]-vy[i],a=rx*rx+ry*ry,m=dx*rx+dy*ry;let t=0;
   if(m<0){t=Math.min(h,(m+Math.sqrt(m*m-a*(d2-529)))/a);b[i][1]-=vx[i]*t;b[i][2]-=vy[i]*t;b[j][1]-=vx[j]*t;b[j][2]-=vy[j]*t;dx=b[j][1]-b[i][1];dy=b[j][2]-b[i][2]}
   const d=Math.sqrt(dx*dx+dy*dy),nx=d>.00001?dx/d:1,ny=d>.00001?dy/d:0,over=d<23?(23-d)/2+.0005:0;
   b[i][1]-=nx*over;b[i][2]-=ny*over;b[j][1]+=nx*over;b[j][2]+=ny*over;
   const closing=(vx[i]-vx[j])*nx+(vy[i]-vy[j])*ny;
   if(closing>0){const imp=closing*.97;if(i===0&&!g.first){g.first=j;g.fx=vx[0]*g.sy*.45;g.fy=vy[0]*g.sy*.45}
    vx[i]-=nx*imp;vy[i]-=ny*imp;vx[j]+=nx*imp;vy[j]+=ny*imp}
   if(t>0){b[i][1]+=vx[i]*t;b[i][2]+=vy[i]*t;b[j][1]+=vx[j]*t;b[j][2]+=vy[j]*t}
  }}
 }
 let live=false;for(let i=0;i<10;i++){let hold=false;if(i===0){vx[0]+=g.fx*.06;vy[0]+=g.fy*.06;g.fx*=.94;g.fy*=.94;hold=g.fx*g.fx+g.fy*g.fy>=1600}
  vx[i]*=.985;vy[i]*=.985;if(vx[i]*vx[i]+vy[i]*vy[i]<49&&!hold){vx[i]=vy[i]=0;if(!i)g.fx=g.fy=0}else live=true}
 g.ticks++;if(g.ticks<L208P.max&&live)return false;
 const st=g.start,low=l208Low(st),foul=g.first!==low||g.potted.includes(0),potted=g.potted.filter(i=>i>0),win=!foul&&potted.includes(9);
 if(foul&&potted.includes(9))l208Respawn(b,9,750,250);if(!b[0][3])l208Respawn(b,0,250,250);
 const turn=!foul&&potted.length?st.turn:1-st.turn;g.result={balls:b,turn,winner:win?st.turn:null,seq:st.seq+1,hand:foul,msg:win?"Bola 9 encaçapada!":foul?"Falta · bola na mão para o adversário.":potted.length?"Boa tacada · continue.":"Tacada sem encaçapar · troque a vez."};g.done=true;return true
}
function l208Solve(st,angle,power,sx=0,sy=0){const g=l208Begin(st,angle,power,sx,sy);while(!l208Physics(g)){}return g.result}
/* bola na mão: 2 = saída (atrás da linha), 1 = depois de falta (mesa inteira), 0 = não pode mexer */
function l208Hand(st){return !st||st.winner!==null?0:st.seq===0?2:st.hand?1:0}
function l208Free(st,x,y){if(!(x>=11.5&&x<=988.5&&y>=11.5&&y<=488.5)||l208Hand(st)===2&&x>250)return false;if((x<24||x>976||Math.abs(x-500)<24)&&(y<24||y>476))return false;return st.balls.every(b=>!b[0]||!b[3]||Math.hypot(b[1]-x,b[2]-y)>23.1)}
function l208Spot(st,x,y){const mx=l208Hand(st)===2?250:988;for(let k=0;k<6;k++){x=Math.max(12,Math.min(mx,x));y=Math.max(12,Math.min(488,y));let ok=true;for(const b of st.balls){if(!b[0]||!b[3])continue;const dx=x-b[1],dy=y-b[2],d=Math.hypot(dx,dy);if(d<=23.2){ok=false;x=b[1]+(d>.01?dx/d:1)*23.4;y=b[2]+(d>.01?dy/d:0)*23.4}}if(ok)break}return l208Free(st,x,y)?[x,y]:null}
function l208Put(st,x,y){return {...st,balls:st.balls.map(b=>b[0]?b:[0,x,y,1])}}
function l208Clear(st,x0,y0,x1,y1,skip){const ex=x1-x0,ey=y1-y0,L=ex*ex+ey*ey||1;return st.balls.every(q=>{if(!q[3]||!q[0]||q[0]===skip)return true;const t=((q[1]-x0)*ex+(q[2]-y0)*ey)/L;return t<=0||t>=1||Math.hypot(q[1]-x0-ex*t,q[2]-y0-ey*t)>=23.5})}
function l208Ai(st){const ball=st.balls[l208Low(st)],cue=st.balls[0],hand=l208Hand(st);let best=null;
 for(const h of L208P.holes){const dx=h[0]-ball[1],dy=h[1]-ball[2],d=Math.hypot(dx,dy)||1,gx=ball[1]-dx/d*23,gy=ball[2]-dy/d*23;if(gx<12||gx>988||gy<12||gy>488)continue;const open=l208Clear(st,ball[1],ball[2],h[0],h[1],ball[0]);
  for(const c of hand===1?[90,150,230].map(k=>[gx-dx/d*k,gy-dy/d*k,1]).filter(c=>l208Free(st,c[0],c[1])):[[cue[1],cue[2],0]]){
   const ex=gx-c[0],ey=gy-c[1],dist=Math.hypot(ex,ey)||1,dot=(ex*dx+ey*dy)/(dist*d);if(dot<.2||!l208Clear(st,c[0],c[1],gx,gy,ball[0]))continue;
   const s=dist+d+(1-dot)*350+(open?0:900);if(!best||s<best.s)best={s,angle:Math.atan2(ey,ex),power:Math.max(.3,Math.min(1,(dist+d/Math.max(.3,dot))/900+.2)),put:c[2]?[c[0],c[1]]:null}}}
 if(!best)best={angle:Math.atan2(ball[2]-cue[2],ball[1]-cue[1]),power:st.seq?.7:1};best.angle+=(Math.random()-.5)*.06;return best
}
const L208UI={el:null,mode:"solo",st:null,anim:null,angle:0,power:0,hold:null,raf:0,last:0,acc:0,map:false,busy:false,next:0,net:null,owner:null,err:"",rank:null,rankAt:0,aiAt:0,shotPending:false,sx:0,sy:0,put:null,slide:null,spin:false,key:"",rankBusy:false};
function l208Local(){if(!S.l208Pool||typeof S.l208Pool!=="object")S.l208Pool={};return S.l208Pool}
function l208Uid(){return l43Sess()?.uid||null}
function l208Solo(){return l208Local().game||null}
function l208Settle(g){if(!g||!g.on||g.state.winner===null)return;g.on=false;g.res=g.state.winner===0?"win":"lose";if(g.res==="win"){const p=Math.round(g.bet*1.9);S.money+=p;log("🎱 Sinuca: vitória · "+M(p))}else log("🎱 Sinuca: fim da partida.");try{l22CampRes("sin",g.res,0)}catch(e){}}
function l208New(){const old=l208Solo();if(old?.on)return;const b=l15Bet();if(!pay(b)){toast("Saldo insuficiente.");return}l208Local().game={on:true,bet:b,state:l208Rack(),res:""};L208UI.st=l208Solo().state;L208UI.anim=null;L208UI.angle=0;L208UI.sx=L208UI.sy=0;L208UI.aiAt=0;save();l208Hud(true)}
function l208SoloShot(angle,power,cpu=false,sx=0,sy=0){const g=l208Solo();if(!g?.on||g.state.turn!==(cpu?1:0)||L208UI.anim)return false;const start=g.state;const anim=l208Begin(start,angle,power,sx,sy),final=l208Solve(start,angle,power,sx,sy);g.state=final;L208UI.anim=anim;L208UI.st=start;L208UI.acc=0;L208UI.aiAt=0;l208Settle(g);save();return true}
function l208Escape(s){return esc(String(s??""))}
function l208ApplyNet(n,animate=true){const u=L208UI,prev=u.net;
 u.net=n;if(n.phase!=="playing"&&n.phase!=="finished"){if(n.phase!=="waiting")u.st=null;return}
 if(!n.state)return;
 if(u.anim&&u.anim.start.seq+1===n.state.seq){u.anim.final=n.state;return}
 if(prev?.id===n.id&&u.st?.seq===n.state.seq)return;
 if(animate&&prev?.id===n.id&&n.last&&u.st&&n.state.seq===u.st.seq+1&&n.last.prev?.seq===u.st.seq){u.anim=l208Begin(n.last.prev,n.last.angle,n.last.power,n.last.sx,n.last.sy);u.anim.final=n.state;u.acc=0}else{u.st=n.state;u.anim=null}
}
async function l208Rpc(op,args={}){const u=L208UI;if(u.busy){if(u.op==="status"&&op!=="status")u.deferred={op,args,el:u.el,mode:u.mode};return}if(!l208Uid()){u.err="Entre na conta pelo Sistema para disputar online.";l208Hud(true);return}
 const uid=l208Uid(),el=u.el,mode=u.mode;u.busy=true;u.op=op;let start=performance.now();
 try{const s=await l43Tok();if(!s||s.uid!==uid)throw new Error("Sessão expirada.");const n=await l43Fetch("/rest/v1/rpc/"+(op==="shot"?"pool219_shot":"pool208_command"),{m:"POST",tok:s.at,timeoutMs:8000,b:op==="shot"?args:{p_op:op,...args}});if(l208Uid()!==uid||u.owner!==uid||u.el!==el||u.mode!==mode)return;
  if(!n||!n.phase)throw new Error("Resposta indisponível.");u.err="";u.rtt=Math.round(performance.now()-start);
  if(op==="rank"){u.rank=n.rows||[];u.rankAt=Date.now()}else l208ApplyNet(n,true)
 }catch(e){if(l208Uid()===uid&&u.el===el&&u.mode===mode)u.err=l43SafeErr(e)||"Falha de conexão. Aguarde a reconexão."}finally{u.busy=false;u.op=null;u.shotPending=false;u.next=Date.now()+950;const d=u.deferred;u.deferred=null;const q=u.queued;u.queued=null;if(d&&u.el===d.el&&u.mode===d.mode)void l208Rpc(d.op,d.args);else if(q&&u.el===el&&u.mode==="online"&&u.net?.id===q.id&&u.net?.state?.seq===q.seq)l208OnlineShot(q.angle,q.power,q.sx,q.sy);else if(u.el&&u.mode==="rank"&&mode!=="rank")void l208Rpc("rank");l208Hud(true)}}
function l208OnlineShot(angle,power,sx=0,sy=0){const u=L208UI,n=u.net;if(u.anim||!n||n.phase!=="playing"||n.state.turn!==n.side||!u.st||u.st.seq!==n.state.seq)return;if(u.busy){if(u.op==="status")u.queued={id:n.id,seq:n.state.seq,angle,power,sx,sy};return}u.shotPending=true;
 // Simulação começa no navegador; a posição oficial chega do servidor. Não reenvia tacadas após timeout.
 const w=u.st.balls[0],hand=l208Hand(u.st);u.anim=l208Begin(u.st,angle,power,sx,sy);u.anim.pending=true;u.acc=0;l208Rpc("shot",{p_match:n.id,p_seq:n.state.seq,p_angle:angle,p_power:power,p_sx:sx,p_sy:sy,p_bx:hand?w[1]:null,p_by:hand?w[2]:null})}
/* começo da vez: taco já apontado para a bola da vez */
function l208Face(){const u=L208UI,w=u.st?.balls[0],b=u.st&&u.st.balls[l208Low(u.st)];if(b)u.angle=Math.atan2(b[2]-w[2],b[1]-w[1])}
function l208Turn(a){const u=L208UI,x=u.angle+a;u.angle=Math.atan2(Math.sin(x),Math.cos(x))}
/* deslizar o dedo gira a mira em volta da branca: dedo longe ou devagar = mais precisão */
function l208Slide(s,p,now){const u=L208UI,b=u.st.balls[0],k=u.view?.s||1,px=Math.hypot(p.x-s.x,p.y-s.y)*k,d=Math.hypot(p.x-b[1],p.y-b[2]);s.path+=px;if(s.path<5)return;
 const a=Math.atan2(p.y-b[2],p.x-b[1])-Math.atan2(s.y-b[2],s.x-b[1]),v=px/Math.max(4,now-s.t);if(d>14)l208Turn(Math.atan2(Math.sin(a),Math.cos(a))*Math.min(1,d/110)*(.35+.65*Math.min(1,v/.3)));s.x=p.x;s.y=p.y;s.t=now}
function l208Move(p){const u=L208UI,q=l208Spot(u.st,p.x+u.put.dx,p.y+u.put.dy);if(!q)return;u.st=l208Put(u.st,q[0],q[1]);const g=l208Solo();if(u.mode==="solo"&&g?.on)g.state=u.st;l208Face()}
function l208CanShot(){const u=L208UI;if(!u.st||u.anim||u.hold!==null||u.st.winner!==null)return false;if(u.mode==="solo")return !!l208Solo()?.on&&u.st.turn===0;
 return !!(u.mode==="online"&&(!u.busy||u.op==="status")&&!u.queued&&u.net?.phase==="playing"&&u.net.state.seq===u.st.seq&&u.st.turn===u.net.side)}
function l208DragPower(anchor,point,angle){return Math.max(0,Math.min(1,((anchor.x-point.x)*Math.cos(angle)+(anchor.y-point.y)*Math.sin(angle))/150))}
function l208Press(e,drag=null){const u=L208UI;if(!l208CanShot())return false;u.hold=performance.now();u.drag=drag;u.power=drag?0:.05;if(e?.pointerId!=null){try{e.currentTarget.setPointerCapture(e.pointerId)}catch(_){}}return true}
function l208Release(cancel=false){const u=L208UI;if(u.hold===null)return;const isDrag=!!u.drag,p=isDrag?u.power:Math.max(.08,Math.min(1,(performance.now()-u.hold)/1300));u.hold=null;u.drag=null;u.power=0;u.drawKey="";if(cancel||p<(isDrag?.03:.08)||!l208CanShot())return;const sx=u.sx,sy=u.sy;u.sx=u.sy=0;u.put=u.slide=null;u.spin=false;if(u.mode==="solo")l208SoloShot(u.angle,p,false,sx,sy);else l208OnlineShot(u.angle,p,sx,sy);l208Hud(true)}
function l208Mode(mode){const u=L208UI;if(u.anim||u.hold!==null||u.queued||(u.busy&&u.op!=="status"))return;u.mode=mode;u.err="";u.st=mode==="solo"?(l208Solo()?.state||l208Rack()):mode==="online"?u.net?.state||null:null;u.angle=0;u.sx=u.sy=0;u.put=u.slide=null;l208Face();u.aiAt=0;u.next=0;if(mode==="online"&&l208Uid())void l208Rpc("status");if(mode==="rank"&&l208Uid())void l208Rpc("rank");l208Hud(true)}
function l208Hud(force=false){const u=L208UI,el=u.el;if(!el)return;const solo=l208Solo(),n=u.net;
 /* na horizontal o painel só aparece fora da partida ou pelo botão ☰ */
 const play=!!(u.anim||(u.mode==="solo"?solo?.on:u.mode==="online"&&n?.phase==="playing"));if(play!==u.play){u.play=play;u.menu=false}el.classList.toggle("open",!play||!!u.menu);let label="",detail="",actions="";
 if(u.mode==="solo"){label=solo?.on?(u.st?.turn===0?"Sua vez":"Banca joga"):solo?.res==="win"?"Você venceu!":solo?.res==="lose"?"Partida finalizada":"Treino contra a banca";detail=solo?.on?("Aposta "+M(solo.bet)):("Vitória paga 1,9× · aposta "+M(l15Bet()));if(!solo?.on&&!u.anim)actions='<button data-p208="new">Nova partida</button>';else if(!u.anim)actions='<button data-p208="quit">Desistir</button>'}
 else if(u.mode==="online"){label=!l208Uid()?"Entre na sua conta":n?.phase==="waiting"?"Procurando adversário…":n?.phase==="playing"?(u.st?.turn===n.side?"Sua vez":"Vez do adversário"):n?.phase==="finished"?(n.state.winner===n.side?"Você venceu!":"Adversário venceu"):n?.phase==="abandoned"?"Partida abandonada":"Campeonato online";detail=n?.names?l208Escape(n.names.join(" × "))+" · "+(u.rtt||0)+" ms":"9 bolas · Liga semanal gratuita";
  if(!n||!["waiting","playing"].includes(n.phase))actions='<label>Código de sala (opcional)<input data-p208-room maxlength="24" placeholder="AMIGOS"></label><button data-p208="join">Buscar partida</button>';
  else actions='<button data-p208="leave">'+(n.phase==="waiting"?"Cancelar busca":"Abandonar partida")+'</button>'}
 else {label="Classificação semanal";detail="3 pontos por vitória · uma partida pontuada por dupla/dia · sem prêmio em dinheiro.";actions='<button data-p208="rank">Atualizar</button>'}
 if(u.anim)label="Bolas em movimento";const hand=l208CanShot()?l208Hand(u.st):0,tip=hand===2?"Saída: arraste a bola branca atrás da linha e escolha o lugar.":hand?"Bola na mão: arraste a branca para onde quiser.":u.st?.msg||"";el.classList.toggle("spin",!!u.spin);const low=u.st?l208Low(u.st):1;
 const key=[u.mode,label,detail,actions,u.err,u.rankAt,low,u.st?.seq,u.busy,tip].join("|");if(!force&&key===u.key)return;u.key=key;
 el.querySelector("[data-p208-title]").textContent=label;el.querySelector("[data-p208-detail]").innerHTML=detail;el.querySelector("[data-p208-target]").textContent="Bola alvo: "+low;el.querySelector("[data-p208-result]").textContent=tip;
 el.querySelector("[data-p208-m1]").textContent=label;el.querySelector("[data-p208-m2]").textContent="Bola alvo: "+low;el.querySelector("[data-p208-m3]").textContent=u.err||tip;
 const a=el.querySelector("[data-p208-actions]");if(a.dataset.html!==actions){a.innerHTML=actions;a.dataset.html=actions}el.querySelector("[data-p208-error]").textContent=u.err;
 for(const b of el.querySelectorAll("[data-p208-tab]"))b.classList.toggle("active",b.dataset.p208Tab===u.mode);
 el.querySelector(".p208-stage").hidden=u.mode==="rank";const rank=el.querySelector(".p208-rank");rank.hidden=u.mode!=="rank";if(!rank.hidden){const rows=u.rank||[];rank.innerHTML=rows.length?'<table><thead><tr><th>Pos.</th><th>Jogador</th><th>Vitórias</th><th>Pts</th></tr></thead><tbody>'+rows.map((r,i)=>'<tr><td>'+(i+1)+'</td><td>'+l208Escape(r.nick)+'</td><td>'+Number(r.wins||0)+'</td><td>'+Number(r.points||0)+'</td></tr>').join("")+'</tbody></table>':'<p>Nenhuma partida pontuada nesta semana.</p>'}
}
/* celular na horizontal: a madeira vai até as bordas da tela e o pano ocupa o máximo possível */
function l208View(cv){if(!document.body.classList.contains("l218-land"))return null;const W=cv.clientWidth,H=cv.clientHeight,d=Math.min(2,window.devicePixelRatio||1),k=W+"x"+H+"x"+d;if(W<50||H<50)return null;const u=L208UI;if(u.view?.k===k)return u.view;
 const p=getComputedStyle(u.el.querySelector(".p208-pads")),l=58+(parseFloat(p.paddingLeft)||0),r=62+(parseFloat(p.paddingRight)||0),s=Math.min((W-l-r)/1000,(H-46)/500);return u.view={k,W,H,d,s,ox:l+(W-l-r-1000*s)/2,oy:(H-500*s)/2}}
function l208MakeTable(v){const cv=document.createElement("canvas");cv.width=v?Math.round(v.W*v.d):1120;cv.height=v?Math.round(v.H*v.d):620;const c=cv.getContext("2d");if(v)c.setTransform(cv.width/1120,0,0,cv.height/620,0,0);c.clearRect(0,0,1120,620);
 const frame=c.createLinearGradient(0,0,1120,620);frame.addColorStop(0,"#8b5c32");frame.addColorStop(.32,"#2e1b14");frame.addColorStop(.75,"#5c3524");frame.addColorStop(1,"#201515");if(v){c.fillStyle=frame;c.fillRect(0,0,1120,620)}else{c.fillStyle="#080c12";c.beginPath();c.roundRect(12,16,1096,596,34);c.fill();c.fillStyle=frame;c.beginPath();c.roundRect(20,18,1080,580,30);c.fill();
 c.strokeStyle="#bca682";c.lineWidth=2;c.beginPath();c.roundRect(28,26,1064,564,23);c.stroke()}
 c.save();if(v)c.setTransform(v.d*v.s,0,0,v.d*v.s,v.d*v.ox,v.d*v.oy);else c.translate(60,60);const f=c.createLinearGradient(0,0,1000,500);f.addColorStop(0,"#14594b");f.addColorStop(.5,"#17725b");f.addColorStop(1,"#0d443a");c.fillStyle=f;c.fillRect(-5,-5,1010,510);
 c.fillStyle="#ffffff07";for(let i=0;i<500;i+=4)c.fillRect(0,i,1000,1);c.strokeStyle="#0b3c32";c.lineWidth=16;c.strokeRect(-9,-9,1018,518);c.strokeStyle="#4e9877";c.lineWidth=3;c.strokeRect(-1,-1,1002,502);
 c.strokeStyle="#d7e9cd40";c.lineWidth=1;c.setLineDash([8,10]);c.beginPath();c.moveTo(250,0);c.lineTo(250,500);c.stroke();c.setLineDash([]);c.fillStyle="#dce7da88";for(const x of [250,700]){c.beginPath();c.arc(x,250,2.6,0,7);c.fill()}
 for(const [x,y] of L208P.holes){c.fillStyle="#10171b";c.beginPath();c.arc(x,y,26,0,Math.PI*2);c.fill();const p=c.createRadialGradient(x-5,y-6,3,x,y,24);p.addColorStop(0,"#020405");p.addColorStop(1,"#263135");c.fillStyle=p;c.beginPath();c.arc(x,y,21,0,7);c.fill()}
 c.fillStyle="#e6ddd0";for(let i=1;i<8;i++){if(i===4)continue;for(const y of v?[]:[-31,531]){c.beginPath();c.moveTo(i*125,y-4);c.lineTo(i*125+5,y);c.lineTo(i*125,y+4);c.lineTo(i*125-5,y);c.closePath();c.fill()}}for(let i=1;i<4;i++)for(const x of [-31,1031]){c.beginPath();c.arc(x,i*125,3,0,7);c.fill()}c.restore();return cv
}
let L208TableCache=null;
function l208Ball(c,b){const [id,x,y,on]=b;if(!on)return;const r=L208P.r;c.fillStyle="#0007";c.beginPath();c.ellipse(x+3,y+4,r,r*.8,0,0,7);c.fill();let f=c.createRadialGradient(x-4,y-5,1,x,y,r);f.addColorStop(0,id===0?"#fff":id===9?"#fff8d2":L208P.colors[id]);f.addColorStop(.52,L208P.colors[id]);f.addColorStop(1,id===0?"#b9c6c8":"#12181c");c.fillStyle=f;c.beginPath();c.arc(x,y,r,0,7);c.fill();if(id){c.fillStyle="#f7f5e8";c.beginPath();c.arc(x+1,y,5.9,0,7);c.fill();c.font="bold 8px system-ui";c.fillStyle="#14171b";c.textAlign="center";c.textBaseline="middle";c.fillText(id,x+1,y+.5)}c.fillStyle="#ffffff80";c.beginPath();c.ellipse(x-4,y-5,3.7,2,Math.PI/4,0,7);c.fill()}
function l208Guide(c,st,a,p){if(!st||!st.balls[0][3])return;const b=st.balls[0],x=b[1],y=b[2],dx=Math.cos(a),dy=Math.sin(a);let len=2000,hit=null;
 for(const q of st.balls){if(!q[3]||!q[0])continue;const ox=q[1]-x,oy=q[2]-y,t=ox*dx+oy*dy,d2=ox*ox+oy*oy-t*t;if(t>0&&d2<23*23){const ql=t-Math.sqrt(23*23-d2);if(ql>=0&&ql<len){len=ql;hit=q}}}
 // rails clipped below
 if(dx>0)len=Math.min(len,(988.5-x)/dx);else if(dx<0)len=Math.min(len,(11.5-x)/dx);if(dy>0)len=Math.min(len,(488.5-y)/dy);else if(dy<0)len=Math.min(len,(11.5-y)/dy);
 const gx=x+dx*len,gy=y+dy*len,ok=!hit||hit[0]===l208Low(st);c.strokeStyle="#fffc";c.lineWidth=1.6;c.beginPath();c.moveTo(x+dx*13,y+dy*13);c.lineTo(gx-dx*11.5,gy-dy*11.5);c.stroke();c.strokeStyle=ok?"#fff":"#ff7a6b";c.beginPath();c.arc(gx,gy,11.5,0,7);c.stroke();
 if(hit&&!ok){c.beginPath();c.moveTo(gx-6,gy-6);c.lineTo(gx+6,gy+6);c.moveTo(gx+6,gy-6);c.lineTo(gx-6,gy+6);c.stroke()}
 else if(hit&&Math.hypot(hit[1]-gx,hit[2]-gy)<24){const nx=(hit[1]-gx)/23,ny=(hit[2]-gy)/23,full=dx*nx+dy*ny,sy=L208UI.sy*.45,wx=dx-nx*full*.97+dx*sy,wy=dy-ny*full*.97+dy*sy,w=Math.hypot(wx,wy);
  c.strokeStyle="#ffd98a";c.lineWidth=2.2;c.beginPath();c.moveTo(hit[1],hit[2]);c.lineTo(hit[1]+nx*(30+110*full),hit[2]+ny*(30+110*full));c.stroke();if(w>.06){c.strokeStyle="#fffb";c.lineWidth=1.6;c.beginPath();c.moveTo(gx+wx/w*11.5,gy+wy/w*11.5);c.lineTo(gx+wx/w*(12+80*w),gy+wy/w*(12+80*w));c.stroke()}}
 c.save();c.translate(x,y);c.rotate(a);const pull=18+p*90;const gr=c.createLinearGradient(-210,0,-pull,0);gr.addColorStop(0,"#38221a");gr.addColorStop(.38,"#ad6b3c");gr.addColorStop(.43,"#f3d7a2");gr.addColorStop(1,"#dbbf8a");c.strokeStyle="#131b1a88";c.lineWidth=9;c.beginPath();c.moveTo(-pull-195,5);c.lineTo(-pull,5);c.stroke();c.strokeStyle=gr;c.lineWidth=6;c.beginPath();c.moveTo(-pull-195,0);c.lineTo(-pull,0);c.stroke();c.fillStyle="#82bcd2";c.fillRect(-pull-4,-3,5,6);c.restore()
}
function l208Draw(){const u=L208UI,cv=u.el?.querySelector("canvas");if(!cv||u.mode==="rank")return;const v=l208View(cv),k=v?v.k:"";if(!L208TableCache||L208TableCache.k!==k){L208TableCache=l208MakeTable(v);L208TableCache.k=k}const t=L208TableCache;if(cv.width!==t.width||cv.height!==t.height){cv.width=t.width;cv.height=t.height}
 const c=cv.getContext("2d");c.drawImage(t,0,0);c.save();if(v)c.setTransform(v.d*v.s,0,0,v.d*v.s,v.d*v.ox,v.d*v.oy);else{c.translate(60,60);c.beginPath();c.rect(-27,-27,1054,554);c.clip()}const st=u.anim?{balls:u.anim.balls}:u.st||l208Rack();if(!u.anim&&!u.put&&(l208CanShot()||u.hold!==null))l208Guide(c,st,u.angle,u.power);if(!u.anim&&l208CanShot()&&l208Hand(st)){const w=st.balls[0];if(l208Hand(st)===2){c.fillStyle="#ffffff0e";c.fillRect(0,0,250,500)}c.strokeStyle=u.put?"#ffe19e":"#ffe19eaa";c.lineWidth=2.5;c.setLineDash([9,6]);c.beginPath();c.arc(w[1],w[2],u.put?44:30,0,7);c.stroke();c.setLineDash([]);c.fillStyle="#ffe19e";for(let i=0;i<4;i++){const q=i*Math.PI/2,R=u.put?52:38;c.beginPath();c.moveTo(w[1]+Math.cos(q)*(R+7),w[2]+Math.sin(q)*(R+7));c.lineTo(w[1]+Math.cos(q+.16)*R,w[2]+Math.sin(q+.16)*R);c.lineTo(w[1]+Math.cos(q-.16)*R,w[2]+Math.sin(q-.16)*R);c.fill()}}for(const b of st.balls)l208Ball(c,b);c.restore();u.el.querySelector("[data-p208-power]").style.width=Math.round(100*u.power)+"%";u.el.querySelector(".p208-pw").style.setProperty("--p",u.power.toFixed(3));u.el.querySelector(".p208-fw").style.backgroundPositionY=(u.angle*800).toFixed(1)+"px";for(const d of u.el.querySelectorAll("[data-p208-dot]"))d.style.cssText="left:"+(50+u.sx*34)+"%;top:"+(50-u.sy*34)+"%";u.el.querySelector("[data-p208-shoot]").disabled=!(l208CanShot()||u.hold!==null)}
function l208Frame(now){const u=L208UI;if(!u.el)return;u.raf=requestAnimationFrame(l208Frame);const dt=Math.min(.10,Math.max(0,(now-u.last)/1000));u.last=now;
 if(u.owner!==l208Uid()){u.owner=l208Uid();u.queued=null;u.deferred=null;u.net=null;u.st=u.mode==="solo"?(l208Solo()?.state||l208Rack()):null;u.anim=null;u.hold=null;u.drag=u.put=u.slide=null;u.rank=null;u.next=0;u.err="";l208Hud(true)}
 if(u.hold!==null&&!u.drag)u.power=Math.max(.05,Math.min(1,(now-u.hold)/1300));
 if(u.anim){u.acc+=dt;let steps=0;while(!u.anim.done&&u.acc>=L208P.step&&steps++<12){u.acc-=L208P.step;l208Physics(u.anim)}
  if(u.anim.done){const g=u.anim;if(g.pending&&!g.final&&u.busy){}else{u.st=g.final||(u.mode==="solo"?l208Solo()?.state:g.pending?u.net?.state:g.result)||g.result;u.anim=null;u.drawKey="";u.aiAt=now+650;l208Face();l208Hud(true)}}}
 if(u.mode==="solo"&&!u.anim&&l208Solo()?.on&&u.st?.turn===1){if(!u.aiAt)u.aiAt=now+750;if(now>=u.aiAt){const a=l208Ai(u.st);if(a.put){u.st=l208Solo().state=l208Put(u.st,a.put[0],a.put[1])}u.angle=a.angle;l208SoloShot(a.angle,a.power,true)}}
 if(u.mode==="online"&&l208Uid()&&!u.busy&&!u.queued&&u.hold===null&&Date.now()>=u.next&&!document.hidden){u.next=Date.now()+1300;void l208Rpc("status")}
 const dk=[u.mode,u.st?.seq,u.st?.winner,u.angle,u.net?.id,u.net?.phase,l208CanShot(),u.st?.turn,u.sx,u.sy,!!u.put,u.st?.balls[0][1],u.st?.balls[0][2]].join("|");if(u.anim||u.hold!==null||dk!==u.drawKey){l208Draw();u.drawKey=dk}if(!u.lastHud||now-u.lastHud>180){l208Hud();u.lastHud=now}
}
function l208Fullscreen(toggle=false){const u=L208UI,root=document.documentElement;if(!u.el||l218Touch())return;if(document.fullscreenElement){if(toggle)document.exitFullscreen?.().catch(()=>{});return}if(root.requestFullscreen){try{u.fs=true;root.requestFullscreen()?.catch(()=>{u.fs=false})}catch(e){u.fs=false}}}
function l208Close(){const u=L208UI;if(!u.el)return;cancelAnimationFrame(u.raf);if(u.fs&&document.fullscreenElement){try{document.exitFullscreen?.().catch(()=>{})}catch(e){}}u.fs=false;u.hold=null;u.drag=u.put=u.slide=null;u.queued=null;u.deferred=null;u.anim=null;u.el.remove();u.el=null;if(u.map&&!L141.on){u.map=false;L159.back=true;l141Open()}u.map=false}
function l208Open(fromMap=false){const u=L208UI;if(u.el)return;u.map=fromMap;u.owner=l208Uid();u.queued=null;u.deferred=null;u.net=null;u.rank=null;u.err="";u.mode="solo";u.st=l208Solo()?.state||l208Rack();u.anim=null;u.angle=0;u.aiAt=0;u.hold=null;u.drag=u.put=u.slide=null;u.sx=u.sy=0;u.spin=false;l208Face();u.power=0;u.key="";u.drawKey="";u.menu=false;u.play=null;u.lastHud=0;
 const el=document.createElement("div");el.className="p208";el.setAttribute("role","dialog");el.setAttribute("aria-label","Sinuca Clube Deluxe");el.setAttribute("aria-modal","true");
 el.innerHTML='<div class="p208-wrap"><header><div><small>CLUBE DELUXE · SINUCA</small><h2>Mesa de 9 bolas</h2></div><div class="p208-tools"><button type="button" data-p208="full" aria-label="Alternar tela cheia">⛶ Tela cheia</button><button type="button" data-p208="close" aria-label="Fechar sinuca">✕</button></div></header><nav><button data-p208-tab="solo">Solo</button><button data-p208-tab="online">Campeonato online</button><button data-p208-tab="rank">Classificação</button></nav><div class="p208-score"><div><b data-p208-title></b><small data-p208-detail></small></div><b data-p208-target></b></div><div class="p208-stage"><div class="p208-board"><canvas width="1120" height="620" aria-label="Mesa de sinuca. Deslize para mirar e puxe o taco para definir a força."></canvas></div><div class="p208-controls"><div class="p208-force"><label>Força da tacada</label><div><i data-p208-power></i></div><small>Mire com o mouse (setas ou roda: ajuste fino). Clique, segure e puxe para trás; solte para tacar. Com bola na mão, arraste a branca.</small></div><button type="button" class="p208-sb" data-p208="spin" aria-label="Efeito na bola branca"><i data-p208-dot></i></button><button data-p208-shoot type="button">ESPAÇO · TACADA ALTERNATIVA</button></div></div><div class="p208-rank" hidden></div><p class="p208-result" data-p208-result></p><div class="p208-actions" data-p208-actions></div><p class="p208-error" role="status" data-p208-error></p><details><summary>Regras de 9 bolas · modo simplificado</summary>Acerte primeiro a menor bola ainda na mesa. Encaçapou legalmente? Continue. A bola 9 legalmente encaçapada vence, mesmo em combinação. Falta ou bola branca encaçapada passa a vez e dá bola na mão: o adversário põe a branca onde quiser. Na saída, a branca fica atrás da linha. Efeito: em cima a branca segue, embaixo volta, dos lados muda a saída na tabela. Sem salto.</details></div><div class="p208-pads"><button type="button" data-p208="close" aria-label="Fechar sinuca">✕</button><button type="button" data-p208="menu" aria-label="Abrir ou fechar o menu">☰</button><b data-p208-m1></b><b data-p208-m2></b><span data-p208-m3></span><div class="p208-fw" role="slider" aria-label="Ajuste fino da mira"></div><button type="button" class="p208-sb" data-p208="spin" aria-label="Efeito na bola branca"><i data-p208-dot></i></button><div class="p208-pw" role="slider" aria-label="Força: puxe para baixo e solte"><i></i><em></em></div></div><div class="p208-spin"><div><b>Efeito na bola branca</b><div class="p208-sbig"><i data-p208-dot></i></div><small>Em cima: segue · Embaixo: volta<br>Lados: muda a saída na tabela</small><span><button type="button" data-p208="spin0">Centro</button><button type="button" data-p208="spin">Pronto</button></span></div></div>';
 document.body.appendChild(el);u.el=el;const cv=el.querySelector("canvas"),shot=el.querySelector("[data-p208-shoot]");
 const point=e=>{const r=l218Pt(cv,e.clientX,e.clientY),v=l208View(cv);if(v)return{x:(r.x-v.ox)/v.s,y:(r.y-v.oy)/v.s};return{x:r.x*1120/r.w-60,y:r.y*620/r.h-60}};
 const aim=e=>{if(!l208CanShot()||!u.st)return;const p=point(e),b=u.st.balls[0];if(Math.hypot(p.x-b[1],p.y-b[2])>26)u.angle=Math.atan2(p.y-b[2],p.x-b[1])};
 const grab=(n,e)=>{try{n.setPointerCapture(e.pointerId)}catch(_){}},near=(e,p)=>Math.hypot(p.x-u.st.balls[0][1],p.y-u.st.balls[0][2])<(e.pointerType==="mouse"?26:58);
 cv.addEventListener("pointerdown",e=>{if(u.menu){u.menu=false;l208Hud(true);return}if(e.button!==0||u.put||u.slide||!l208CanShot())return;const p=point(e),w=u.st.balls[0];e.preventDefault();
  if(l208Hand(u.st)&&near(e,p)){u.put={id:e.pointerId,dx:w[1]-p.x,dy:w[2]-p.y};return grab(cv,e)}
  if(e.pointerType!=="mouse"){u.slide={id:e.pointerId,x:p.x,y:p.y,t:e.timeStamp,path:0};return grab(cv,e)}
  l208Press(e,{...p,angle:u.angle,id:e.pointerId})});
 cv.addEventListener("pointermove",e=>{if(u.put){if(u.put.id===e.pointerId)l208Move(point(e));return}if(u.slide){if(u.slide.id===e.pointerId&&l208CanShot())l208Slide(u.slide,point(e),e.timeStamp);return}
  if(u.drag&&u.drag.id===e.pointerId){u.power=l208DragPower(u.drag,point(e),u.drag.angle);return}if(e.pointerType==="mouse"&&Math.hypot(e.movementX,e.movementY)>0)aim(e)});
 const drop=(e,cancel)=>{if(u.put?.id===e.pointerId){u.put=null;save();l208Hud(true);return true}if(u.slide?.id===e.pointerId){const s=u.slide;u.slide=null;if(!cancel&&s.path<5)aim(e);return true}return false};
 cv.addEventListener("pointerup",e=>{if(drop(e))return;if(u.drag?.id!==e.pointerId)return;u.power=l208DragPower(u.drag,point(e),u.drag.angle);e.preventDefault();l208Release()});
 for(const k of ["pointercancel","lostpointercapture"])cv.addEventListener(k,e=>{if(!drop(e,true)&&u.drag?.id===e.pointerId)l208Release(true)});
 cv.addEventListener("wheel",e=>{if(l208CanShot()){e.preventDefault();l208Turn(Math.sign(e.deltaY)*.002)}},{passive:false});
 /* taco da força: puxar para baixo e soltar; voltar ao topo cancela */
 const pw=el.querySelector(".p208-pw"),pull=e=>{const q=l218Pt(pw,e.clientX,e.clientY);return Math.max(0,Math.min(1,(q.y-u.drag.y0)/(q.h*.72)))};
 pw.addEventListener("pointerdown",e=>{e.preventDefault();if(!l208CanShot()||u.put)return;l208Press(null,{id:e.pointerId,y0:l218Pt(pw,e.clientX,e.clientY).y});grab(pw,e)});
 pw.addEventListener("pointermove",e=>{if(u.drag?.id===e.pointerId)u.power=pull(e)});
 pw.addEventListener("pointerup",e=>{if(u.drag?.id===e.pointerId){u.power=pull(e);l208Release()}});
 for(const k of ["pointercancel","lostpointercapture"])pw.addEventListener(k,e=>{if(u.drag?.id===e.pointerId)l208Release(true)});
 /* roda de ajuste fino */
 const fw=el.querySelector(".p208-fw");let fine=null;fw.addEventListener("pointerdown",e=>{e.preventDefault();fine={id:e.pointerId,y:l218Pt(fw,e.clientX,e.clientY).y};grab(fw,e)});
 fw.addEventListener("pointermove",e=>{if(fine?.id!==e.pointerId)return;const y=l218Pt(fw,e.clientX,e.clientY).y;if(l208CanShot())l208Turn((y-fine.y)*.00125);fine.y=y});for(const k of ["pointerup","pointercancel"])fw.addEventListener(k,()=>fine=null);
 /* ponto do efeito */
 const sb=el.querySelector(".p208-sbig"),spin=e=>{const q=l218Pt(sb,e.clientX,e.clientY);let x=(q.x/q.w-.5)/.34,y=(.5-q.y/q.h)/.34;const m=Math.max(1,Math.hypot(x,y));u.sx=+(x/m).toFixed(3);u.sy=+(y/m).toFixed(3)};
 sb.addEventListener("pointerdown",e=>{e.preventDefault();grab(sb,e);spin(e)});sb.addEventListener("pointermove",e=>{if(e.buttons)spin(e)});
 el.querySelector(".p208-spin").addEventListener("pointerdown",e=>{if(e.target===e.currentTarget){u.spin=false;l208Hud(true)}});
 shot.addEventListener("pointerdown",e=>{e.preventDefault();l208Press(e)});shot.addEventListener("pointerup",e=>{e.preventDefault();l208Release()});shot.addEventListener("keydown",e=>{if(e.code==="Space"||e.code==="Enter"){e.preventDefault();if(!e.repeat)l208Press()}});shot.addEventListener("keyup",e=>{if(e.code==="Space"||e.code==="Enter"){e.preventDefault();l208Release()}});shot.addEventListener("pointercancel",()=>l208Release(true));shot.addEventListener("lostpointercapture",()=>l208Release(true));
 el.addEventListener("click",async e=>{const b=e.target.closest("[data-p208],[data-p208-tab]");if(!b)return;e.stopPropagation();const k=b.dataset.p208;if(b.dataset.p208Tab)return l208Mode(b.dataset.p208Tab);
  if(k==="close")return l208Close();if(k==="full")return l208Fullscreen(true);if(k==="menu"){u.menu=!u.menu;return l208Hud(true)}if(k==="spin"){if(u.spin||l208CanShot())u.spin=!u.spin;return l208Hud(true)}if(k==="spin0"){u.sx=u.sy=0;return}if(k==="new")return l208New();if(k==="quit"){const g=l208Solo();if(await uiConfirm("Desistir e perder a aposta desta partida?")&&g&&l208Solo()===g&&g.on&&!u.anim){g.on=false;g.res="lose";try{l22CampRes("sin","lose",0)}catch(_){}save();l208Hud(true)}}
  if(k==="rank")void l208Rpc("rank");if(k==="join"){const room=(el.querySelector("[data-p208-room]")?.value||"").trim().toUpperCase();if(!/^[A-Z0-9-]{0,24}$/.test(room)){u.err="Código inválido.";return l208Hud(true)}void l208Rpc("join",{p_room:room})}if(k==="leave"){const id=u.net?.id||null;if(await uiConfirm("Sair da partida ou da fila?")&&u.el===el)void l208Rpc("leave",{p_match:id})}});
 u.last=performance.now();u.raf=requestAnimationFrame(l208Frame);l208Hud(true);l208Fullscreen()
}
document.addEventListener("keydown",e=>{if(!L208UI.el||uiModalOpen())return;if(e.code==="Space"&&!/INPUT|TEXTAREA|BUTTON/.test(e.target.tagName)){e.preventDefault();e.stopImmediatePropagation();if(!e.repeat)l208Press()}else if(e.key==="Escape"){e.preventDefault();e.stopImmediatePropagation();l208Close()}else if((e.key==="ArrowLeft"||e.key==="ArrowRight")&&!/INPUT|TEXTAREA/.test(e.target.tagName)&&l208CanShot()){e.preventDefault();e.stopImmediatePropagation();l208Turn((e.key==="ArrowLeft"?-1:1)*(e.shiftKey?.0005:.002))}},true);
document.addEventListener("keyup",e=>{if(L208UI.el&&e.code==="Space"&&L208UI.hold!==null&&!L208UI.drag){e.preventDefault();e.stopImmediatePropagation();l208Release()}},true);
window.addEventListener("blur",()=>l208Release(true));
document.addEventListener("fullscreenchange",()=>{const el=L208UI.el,b=el?.querySelector('[data-p208="full"]');if(b)b.textContent=document.fullscreenElement?"⛶ Sair da tela cheia":"⛶ Tela cheia"});
A.l208PoolOpen=()=>l208Open(false);
try{L85_TB.sin=["🎱","Sinuca","Mesa de 9 bolas · solo e campeonato online"]}catch(e){}
{const legacy=sinView;sinView=function(){if(sinG()?.on)return legacy.apply(this,arguments);return '<div class="card l15-game"><h2>🎱 Clube Deluxe · Sinuca</h2><p>Mesa de 9 bolas com física, mira e força da tacada. Solo e campeonato entre jogadores reais.</p>'+B("🎱 Abrir mesa de sinuca","l208PoolOpen","","y")+'</div>'}}
