/* Lote 204 — partida arcade compartilhada: motor L191, anfitrião simula, visitante controla o outro time. */
const L204_BB={uid:null,state:null,room:"",busy:false,err:"",seq:0,next:0,leave:false};
function l204BbRoster(){
 const b=l190BbRosterPad(L190S()),order=[...b.lineup,...b.roster.map((_,i)=>i).filter(i=>!b.lineup.includes(i))];
 return order.slice(0,12).map(i=>({n:String(b.roster[i]?.n||"Jogador").slice(0,28),pos:String(b.roster[i]?.pos||"PG").slice(0,4),ovr:l190BbClamp(Number(b.roster[i]?.ovr)||70,45,99),stam:100}));
}
function l204BbSanitizeRoster(r){
 const list=Array.isArray(r)?r.slice(0,12):[];
 while(list.length<4)list.push({});
 return list.map((p,i)=>({n:String(p?.n||"Jogador "+(i+1)).slice(0,28),pos:["PG","SG","SF","PF","C"].includes(p?.pos)?p.pos:"PG",ovr:l190BbClamp(Number(p?.ovr)||70,45,99),stam:100,idx:i}));
}
function l204BbUid(){const uid=l43Sess()?.uid||null;if(uid!==L204_BB.uid){if(L190_BB.g?.online)l190BbHaltLive();Object.assign(L204_BB,{uid,state:null,seq:0,room:"",err:"",leave:false})}return uid}
function l204BbLobby(){return !!(L190_BB.ov&&L190_BB.tab==="champ"&&!L190_BB.g?.live)}
function l204BbRender(){if(l204BbLobby()&&!L190_BB.ov.querySelector(".l204-room:focus"))l190BbPaint()}
function l204BbPack(g){
 // O visitante recebe somente os dados de desenho e os estados do mesmo motor.
 const keys=["phase","t","q","ot","clock","shot","score","teamF","poss","ctrl","ctrlAway","msg","flash","flashT","shake","netT","netSide","dead"];
 const f={};for(const k of keys)f[k]=g[k]??0;
 const round=n=>Math.round((Number(n)||0)*10)/10,player=p=>({slot:p.slot,idx:p.idx,n:p.n,ovr:p.ovr,x:round(p.x),y:round(p.y),vx:round(p.vx),vy:round(p.vy),stam:round(p.stam),out:p.out||0,fouls:p.fouls||0});
 f.home=g.home.map(player);f.away=g.away.map(player);f.ball={x:round(g.ball.x),y:round(g.ball.y),z:round(g.ball.z),vx:round(g.ball.vx),vy:round(g.ball.vy),vz:round(g.ball.vz),mode:g.ball.mode,last:g.ball.last};f.owner=g.owner?[g.owner.team,g.owner.slot]:null;
 for(const k of ["t","clock","shot","flashT","shake","netT","dead"])f[k]=Math.round((Number(f[k])||0)*100)/100;
 f.ack=g.online.lastAction||0;f.remoteCharge={...g.online.charge};f.ft=g.ft?{team:g.ft.team,left:g.ft.left}:null;return f;
}
function l204BbFrame(g,f){
 if(!f||!Array.isArray(f.home)||f.home.length!==4||!Array.isArray(f.away)||f.away.length!==4||!f.ball||!Array.isArray(f.score)||f.score.length!==2||!f.score.every(Number.isFinite)||!Array.isArray(f.teamF)||f.teamF.length!==2||!["tip","live","dead","ft","end"].includes(f.phase))return false;
 const on=g.online,valid=p=>p&&Number.isFinite(p.x)&&Number.isFinite(p.y)&&Number.isFinite(p.slot)&&typeof p.n==="string";
 if(!f.home.every(valid)||!f.away.every(valid)||!Number.isFinite(f.ball.x)||!Number.isFinite(f.ball.y))return false;
 // Posições visuais interpolam em vez de saltar em cada resposta de rede.
 const previous=[...g.home,...g.away].map(p=>[p.x,p.y]),ball=[g.ball.x,g.ball.y,g.ball.z||0];
 for(const k of ["phase","t","q","ot","clock","shot","score","teamF","poss","ctrl","ctrlAway","msg","flash","flashT","shake","netT","netSide","dead","ft"])g[k]=f[k];
 g.home=f.home.map((p,i)=>({...p,team:0,slot:i}));g.away=f.away.map((p,i)=>({...p,team:1,slot:i}));g.ball={...f.ball};
 g.owner=Array.isArray(f.owner)?(f.owner[0]===0?g.home:g.away)[f.owner[1]]||null:null;
 on.target=[...g.home,...g.away].map(p=>[p.x,p.y]);on.targetBall=[g.ball.x,g.ball.y,g.ball.z||0];
 if(on.hasFrame){[...g.home,...g.away].forEach((p,i)=>{if(Math.hypot(p.x-previous[i][0],p.y-previous[i][1])<240)[p.x,p.y]=previous[i]});if(Math.hypot(g.ball.x-ball[0],g.ball.y-ball[1])<350)[g.ball.x,g.ball.y,g.ball.z]=ball}
 on.hasFrame=true;on.frameAt=Date.now();on.actions=on.actions.filter(x=>x[0]>(f.ack||0));
 // Local charge visualization responds immediately while unacknowledged, server still decides outcome.
 if(on.actions.some(a=>a[1]==="down"||a[1]==="up"))return true;
 g.charging=!!f.remoteCharge?.charging;g.charge=Number(f.remoteCharge?.charge)||0;g.chargeDir=f.remoteCharge?.chargeDir||1;g.shotWin=f.remoteCharge?.shotWin||null;
 return true;
}
function l204BbAnimateGuest(g,dt){
 const o=g.online,k=1-Math.exp(-dt*19),age=Math.max(0,Date.now()-(o.frameAt||0)),lead=Math.min(.12,age/1000);
 if(o.target)[...g.home,...g.away].forEach((p,i)=>{
  let x=o.target[i][0]+(p.vx||0)*lead,y=o.target[i][1]+(p.vy||0)*lead;
  if(p.team===1&&p.slot===g.ctrlAway&&g.phase==="live"&&age<400){
   const ks=g.keys||{},st=g.stick||{};let ix=(ks.r?1:0)-(ks.l?1:0)+(st.on?st.x:0),iy=(ks.d?1:0)-(ks.u?1:0)+(st.on?st.y:0),m=Math.max(1,Math.hypot(ix,iy));
   const sp=(168+(p.ovr-60)*1.1)*(.62+.38*(p.stam||100)/100);
   const h=Math.min(.20,.06+age/1000);x=o.target[i][0]+ix/m*sp*h;y=o.target[i][1]+iy/m*sp*h;
   if(Math.abs(ix)+Math.abs(iy)>.08){p.x+=ix/m*sp*dt;p.y+=iy/m*sp*dt}
  }
  p.x=l190BbClamp(p.x+(x-p.x)*k,36,L191_CW-36);p.y=l190BbClamp(p.y+(y-p.y)*k,36,L191_CH-36)
 });
 if(o.targetBall){if(g.ball.mode==="held"&&g.owner){g.ball.x=g.owner.x;g.ball.y=g.owner.y}else{g.ball.x+=(o.targetBall[0]+(g.ball.vx||0)*lead-g.ball.x)*k;g.ball.y+=(o.targetBall[1]+(g.ball.vy||0)*lead-g.ball.y)*k}g.ball.z+=(o.targetBall[2]-(g.ball.z||0))*k}
 if(g.charging)l190BbChargeStep(g,dt);g.t+=dt;g.flashT=Math.max(0,g.flashT-dt);g.netT=Math.max(0,(g.netT||0)-dt);
}
function l204BbInputs(g){const o=g.online;return {keys:g.keys,stick:g.stick,actions:o.actions.slice(0,24)}}
function l204BbCmd(g,k,v){
 const o=g.online;if(o.actions.length>=24)return;
 if(k==="down"){if(o.localShotAt)return;o.localShotAt=Date.now();const p=g.away.find(p=>p.slot===g.ctrlAway);if(p&&g.owner===p&&["live","ft"].includes(g.phase)){g.charging=1;g.charge=0;g.chargeDir=1;g.shotWin=l190BbShotWindow(g,p)}}
 if(k==="up"){if(!o.localShotAt)return;v=l190BbClamp((Date.now()-o.localShotAt)/1000,0,5);o.localShotAt=0;g.charging=0}
 o.actions.push([++o.actionSeq,k,v??null]);l205BbUrgent()
}
function l205BbUrgent(){L204_BB.next=Math.min(L204_BB.next,Date.now()+15)}
function l205BbChargeAt(sec){const p=Math.max(0,Math.min(5,sec))*1.42%(2*1.15);return p<=1.15?p:2*1.15-p}
function l204BbRemoteAction(g,k,v){
 const o=g.online,rc=o.charge,team=l190BbTeam(g,1),p=team.find(p=>p.slot===g.ctrlAway)||team[0];
 if(!p||g.phase==="end")return;
 if(k==="select"&&team.some(p=>p.slot===v)){g.ctrlAway=v;return}
 if(k==="sw"){g.ctrlAway=team[(team.findIndex(x=>x===p)+1)%team.length].slot;return}
 if(k==="down"&&!rc.charging&&g.owner===p&&["live","ft"].includes(g.phase)){Object.assign(rc,{charging:1,charge:0,chargeDir:1,shotWin:l190BbShotWindow(g,p)});return}
 if(k==="up"&&rc.charging){rc.charging=0;if(typeof v==="number"&&Number.isFinite(v))rc.charge=l205BbChargeAt(v);
  if(g.owner===p&&g.phase==="ft"&&g.ft?.team===1){const ft=g.ft,win=rc.shotWin||{center:.82,half:.09},err=Math.abs(rc.charge-win.center),sweet=err<=win.half?1:err<=win.half*1.8?.45:.15;
   if(Math.random()<l190BbClamp(.8*sweet+p.ovr/500,.12,.96)){g.score[1]++;ft.made++;l190BbFlash(g,"Lance convertido!",.8)}else l190BbFlash(g,"Lance fora",.8);
   if(--ft.left<=0){g.ft=null;g.phase="dead";g.dead=.85;g._after={k:"in",team:0,why:"Após lances livres"}}
  }else if(g.phase==="live"&&g.owner===p){const prev=g.shotWin;g.shotWin=rc.shotWin;l190BbReleaseShot(g,p,l190BbClamp(rc.charge,0,1.15),0);g.shotWin=prev}rc.charge=0;return
 }
 if(g.phase!=="live")return;
 if(k==="pass"&&g.owner===p){const mates=team.filter(x=>x!==p);mates.sort((a,b)=>{const d=x=>l190BbTeam(g,0).reduce((m,y)=>Math.min(m,l190BbDist(y,x)),999)-l190BbDist(p,x)*.15;return d(b)-d(a)});if(mates[0])l190BbPassTo(g,p,mates[0]);return}
 if(k==="reb"&&g.ball.mode==="loose"&&l190BbDist(p,g.ball)<46&&g.ball.z<70){l190BbGive(g,p,p.team!==g.ball.last);return}
 if(k==="steal"&&p.cool<=0){p.cool=.45;const b=g.owner;if(!b||b.team===1||l190BbDist(p,b)>72)return;if(Math.random()<.28+(p.ovr-b.ovr)/200+(b.gather?.08:0)){l190BbGive(g,p,1);l190BbFlash(g,"Roubo de bola!",1)}else if(Math.random()<.34)l190BbFoul(g,p,b,0)}
}
function l204BbRemoteStep(g,dt){
 const o=g.online,inp=o.input||{},age=Date.now()-(o.received||0),p=g.away.find(p=>p.slot===g.ctrlAway&&!p.out)||g.away.find(p=>!p.out);
 if(!p)return;
 if(age>1800){o.charge.charging=0;return}
 for(const a of Array.isArray(inp.actions)?inp.actions.slice(0,24):[]){if(!Array.isArray(a)||!Number.isSafeInteger(a[0])||a[0]<=o.lastAction)continue;o.lastAction=a[0];l204BbRemoteAction(g,a[1],a[2])}
 if(o.charge.charging)l190BbChargeStep(o.charge,dt);
 if(g.phase!=="live")return;
 const k=inp.keys||{},s=inp.stick||{},num=v=>Number.isFinite(Number(v))?l190BbClamp(Number(v),-1,1):0;
 let ix=(k.r?1:0)-(k.l?1:0)+(s.on?num(s.x):0),iy=(k.d?1:0)-(k.u?1:0)+(s.on?num(s.y):0),m=Math.hypot(ix,iy);if(m>1){ix/=m;iy/=m}
 const current=g.away.find(p=>p.slot===g.ctrlAway&&!p.out)||p;
 if(m>.08)l190BbMoveP(current,current.x+ix*80,current.y+iy*80,dt,168+(current.ovr-60)*1.1);else{current.vx*=.6;current.vy*=.6;current.stam=l190BbClamp(current.stam+7*dt,18,100);current.cool=Math.max(0,current.cool-dt)}
}
function l204BbBindGuest(g){
 l190BbUnbindLive();const ov=L190_BB.ov,ptrs=[],map={w:"u",arrowup:"u",s:"d",arrowdown:"d",a:"l",arrowleft:"l",d:"r",arrowright:"r"};
 const kd=e=>{const k=e.key.toLowerCase();if(k==="escape"){e.preventDefault();e.stopImmediatePropagation();l190BbLeaveMatch();return}if(map[k]){e.preventDefault();if(!g.keys[map[k]]){g.keys[map[k]]=1;l205BbUrgent()}return}if(e.repeat)return;const a=({" ":"down",j:"down",e:"pass",k:"pass",f:"steal",shift:"steal",r:"reb",tab:"sw",q:"sw"})[k];if(a){e.preventDefault();e.stopImmediatePropagation();l204BbCmd(g,a)}};
 const ku=e=>{const k=e.key.toLowerCase();if(map[k]){g.keys[map[k]]=0;l205BbUrgent()}if(k===" "||k==="j"){e.preventDefault();l204BbCmd(g,"up")}};
 const bl=()=>{g.keys={};g.stick={x:0,y:0,on:0};l204BbCmd(g,"up");l205BbUrgent()},rs=()=>{};
 window.addEventListener("keydown",kd,true);window.addEventListener("keyup",ku,true);window.addEventListener("blur",bl);window.addEventListener("resize",rs);L190_BB._live={kd,ku,bl,rs,ptrs};
 const add=(el,event,fn)=>{if(el){el.addEventListener(event,fn);ptrs.push(()=>el.removeEventListener(event,fn))}};
 const stick=ov.querySelector(".l191-stick");
 const mov=e=>{const r=stick.getBoundingClientRect(),x=(e.clientX-r.left)/r.width*2-1,y=(e.clientY-r.top)/r.height*2-1,m=Math.max(1,Math.hypot(x,y));g.stick={x:x/m,y:y/m,on:1};const i=stick.querySelector("i");if(i)i.style.transform="translate("+x/m*28+"px,"+y/m*28+"px)"};
 add(stick,"pointerdown",e=>{e.preventDefault();try{stick.setPointerCapture(e.pointerId)}catch(_){}mov(e);l205BbUrgent()});add(stick,"pointermove",e=>{if(g.stick.on)mov(e)});
 for(const ev of ["pointerup","pointercancel","lostpointercapture"])add(stick,ev,()=>{g.stick={x:0,y:0,on:0};l205BbUrgent();const i=stick.querySelector("i");if(i)i.style.transform=""});
 for(const b of ov.querySelectorAll("[data-bb]")){const a=b.dataset.bb;add(b,"pointerdown",e=>{e.preventDefault();try{b.setPointerCapture(e.pointerId)}catch(_){}l204BbCmd(g,a==="shoot"?"down":a)});if(a==="shoot")for(const ev of ["pointerup","pointercancel"])add(b,ev,e=>{e.preventDefault();l204BbCmd(g,"up")})}
 const cv=ov.querySelector(".l190-bb-court");add(cv,"pointerdown",e=>{const q=l190BbScreenToCourt(cv,e.clientX,e.clientY);if(!q)return;const p=g.away.filter(p=>!p.out).sort((a,b)=>l190BbDist(a,q)-l190BbDist(b,q))[0];if(p&&l190BbDist(p,q)<48)l204BbCmd(g,"select",p.slot)});
}
function l204BbStart(s){
 if(!L190_BB.ov||L190_BB.g?.online?.id===s.id)return;
 l190BbStartMatch();const g=L190_BB.g;if(!g)return;
 const rosters=s.rosters.map(l204BbSanitizeRoster),names=s.names.map(x=>String(x).slice(0,24));
 g.online={id:s.id,side:s.side,names,actions:[],actionSeq:0,lastAction:0,charge:{charging:0,charge:0,chargeDir:1},received:0,ready:false,hasFrame:false,netAt:Date.now(),peerAge:0};
 for(const side of [0,1]){const r=rosters[side],spots=l190BbSpots(side),ps=r.slice(0,4).map((p,i)=>l190BbMkPlayer(side,i,p,spots[i].x,spots[i].y));if(side===0){g.home=ps;g.benchH=r.slice(4)}else{g.away=ps;g.benchA=r.slice(4)}}
 g.ctrlAway=0;g.pow=70;g.aip=70;g.help="Partida online 4×4 · azul ou vermelho conforme sua equipe.";l190BbTip(g);
 L204_BB.seq=Number(s.own_seq)||0;
 if(s.side===1)l204BbBindGuest(g);
 const pz=L190_BB.ov.querySelector(".l191-pz");if(pz){pz.disabled=true;pz.textContent=s.side===0?"Time azul":"Time vermelho"}
 const stage=L190_BB.ov.querySelector(".l191-stage");if(stage){const el=document.createElement("div");el.className="l204-bb-net";el.setAttribute("role","status");el.textContent="Conectando à quadra…";stage.appendChild(el)}
}
async function l204BbCall(op,args={}){
 if(L204_BB.busy)return;const uid=l204BbUid();if(!uid){L204_BB.err="Entre na sua conta na nuvem para jogar online.";l204BbRender();return}
 L204_BB.busy=true;const sent=Date.now(),game=L190_BB.g,online=game?.online;if(op==="host"||op==="guest"){if(!online){L204_BB.busy=false;return}args={p_match:online.id,p_seq:++L204_BB.seq,p_payload:op==="host"?l204BbPack(game):l204BbInputs(game)}}
 try{
  const tok=await l43Tok();if(!tok||tok.uid!==uid)throw new Error("Sessão expirada");
  const ac=typeof AbortController!=="undefined"?new AbortController():null,timeout=ac?setTimeout(()=>ac.abort(),4000):null;
  let r;try{r=await l43Fetch("/rest/v1/rpc/bb204_command",{m:"POST",tok:tok.at,b:{p_op:op,...args},signal:ac?.signal})}finally{if(timeout)clearTimeout(timeout)}
  if(l204BbUid()!==uid)return;if(!r||!["idle","waiting","playing","abandoned","finished"].includes(r.phase))throw new Error("Resposta inválida");
  L204_BB.err="";L204_BB.state=r;
  if(r.phase==="playing"&&l204BbLobby()&&!L204_BB.leave&&Number(r.own_seq)===0)l204BbStart(r);
  const g=L190_BB.g,o=g?.online;if(o&&o.id===r.id){o.netAt=Date.now();o.peerAge=Number(r.peer_age)||0;const rtt=Math.max(1,Date.now()-sent);o.rtt=o.rtt?o.rtt*.8+rtt*.2:rtt;o.fail=0;
   if(o.side===0&&r.payload){if(o.remoteSeq!==r.seq){o.remoteSeq=r.seq;o.input=r.payload;o.received=Date.now()}o.ready=true}
   if(o.side===1&&r.payload&&o.frameSeq!==r.seq){o.frameSeq=r.seq;l204BbFrame(g,r.payload)}
   if(r.phase==="abandoned"){g.phase="end";g.msg="Conexão encerrada · partida sem resultado";g.charging=0}
   if(r.phase==="finished"&&o.side===1&&r.payload){l204BbFrame(g,r.payload);g.phase="end"}
  }
 }catch(e){if(online){online.fail=(online.fail||0)+1;L204_BB.next=Date.now()+Math.min(1200,150*online.fail)}if(l204BbUid()===uid)L204_BB.err=e.st===404?"Servidor arcade ainda não disponível.":(typeof l43SafeErr==="function"?l43SafeErr(e):"Falha na conexão.")}
 finally{L204_BB.busy=false;if(L204_BB.leave&&op!=="leave"){void l204BbCall("leave");return}if(op==="leave")L204_BB.leave=false;if(op!=="host"&&op!=="guest")l204BbRender()}
}
function l204BbLeave(){L204_BB.leave=true;if(!L204_BB.busy)void l204BbCall("leave")}
(function(){
 // O lobby anterior continua no código e no banco para histórico, mas não é a partida arcade.
 L190_BB.arcade204=true; // desativa o polling anterior, preservando o histórico.
 l190BbChampView=function(){const u=l204BbUid(),s=L204_BB.state||{phase:"idle"},waiting=s.phase==="waiting",busy=L204_BB.busy;
  return '<section class="l204-lobby"><div class="l204-lobby-head"><div><h3>Basquete online · 4×4</h3><p>Dois jogadores reais, dois times, mesma quadra, passes, arremessos, rebotes e quatro períodos do modo solo.</p></div><b class="l204-online">'+(u?"● Conectado":"○ Sem conta")+'</b></div>'+
   (L204_BB.err?'<p class="l195-alert" role="status">'+esc(L204_BB.err)+'</p>':'')+
   (!u?'<p>Entre pela opção Sistema → Conta para jogar com outro jogador.</p>':waiting?'<div class="l204-wait"><b>Procurando adversário…</b><p>'+(s.room?"Sala "+esc(s.room):"Fila pública")+' · aguarde outro jogador.</p><button data-l190="arc_leave">Cancelar busca</button></div>':s.phase==="playing"?'<div class="l204-wait"><b>Partida em andamento</b><p>Se esta página foi recarregada, encerre a sala e inicie outra partida.</p><button data-l190="arc_leave">Encerrar sala</button></div>':'<div class="l204-join"><label for="l204-room">Código de sala (opcional)</label><input id="l204-room" class="l204-room" type="text" maxlength="24" placeholder="Ex.: AMIGOS" value="'+esc(L204_BB.room)+'"><small>Sem código: matchmaking público. Com código: os dois digitam o mesmo.</small><button data-l190="arc_join" '+(busy?"disabled":"")+'>Encontrar partida 4×4</button></div>')+
   '<p class="l204-note">Partidas amistosas: placar compartilhado, sem prêmio em dinheiro ou pontuação competitiva. A partida solo mantém suas recompensas.</p></section>';
 };
 const click=l190BbClick;l190BbClick=function(e){const b=e.target.closest("[data-l190]"),k=b?.dataset.l190;if(k==="arc_join"||k==="arc_leave"){e.preventDefault();e.stopPropagation();if(b.disabled)return;if(k==="arc_leave")return l204BbLeave();const inp=L190_BB.ov?.querySelector(".l204-room");L204_BB.room=(inp?.value||"").trim().toUpperCase();inp?.blur();if(!/^[A-Z0-9-]{0,24}$/.test(L204_BB.room))return toast("Use letras, números ou hífen.");return l204BbCall("join",{p_room:L204_BB.room,p_team:String(L190S().team.name||"Equipe").slice(0,24),p_payload:l204BbRoster()})}if(k==="tab"&&b.dataset.v!=="champ"&&L204_BB.state?.phase==="waiting")l204BbLeave();const r=click.apply(this,arguments);if(k==="tab"&&b.dataset.v==="champ"){L204_BB.next=0;void l204BbCall("status")}return r};
 const paint=l190BbPaint;l190BbPaint=function(){if(l204BbLobby()){const inp=L190_BB.ov.querySelector(".l204-room");if(inp)L204_BB.room=inp.value}const r=paint.apply(this,arguments);const ov=L190_BB.ov;if(ov&&!L190_BB.g?.live){const b=ov.querySelector('[data-l190="tab"][data-v="champ"]');if(b)b.textContent="🌐 Online";const h=ov.querySelector(".l190-bb-card h2");if(L190_BB.tab==="champ"&&h)h.textContent="🌐 Partida online";const m=ov.querySelector(".l195-mode button:last-child span");if(m)m.textContent="Jogue o mesmo 4×4 com outro jogador real."}return r};
 const sim=l190BbSim;l190BbSim=function(dt){const g=L190_BB.g,o=g?.online;if(!o)return sim.apply(this,arguments);if(o.side===1){if(g.phase!=="end"&&Date.now()-o.netAt<2500)l204BbAnimateGuest(g,dt);return}if(g.phase==="end"||!o.ready||Date.now()-o.netAt>2500||o.peerAge>2.5)return;return sim.apply(this,arguments)};
 const draw=l190BbDraw;l190BbDraw=function(){const r=draw.apply(this,arguments),g=L190_BB.g,o=g?.online;if(o&&Date.now()>=(o.nextHud||0)){o.nextHud=Date.now()+500;const n=L190_BB.ov?.querySelector(".l204-bb-net");if(n){const txt=g.phase==="end"?"Partida encerrada":Date.now()-o.netAt>2500||o.peerAge>2.5?"Conexão lenta · aguardando":o.side===0&&!o.ready||o.side===1&&!o.hasFrame?"Aguardando adversário…":"● "+(o.side===0?"Azul":"Vermelho")+" · "+(o.rtt?Math.round(o.rtt)+" ms · ":"")+(o.fps?o.fps+" FPS":"");if(n.textContent!==txt)n.textContent=txt}}return r};
 const pause=l190BbPaintPause;l190BbPaintPause=function(){const g=L190_BB.g;if(!g?.online)return pause.apply(this,arguments);const box=L190_BB.ov?.querySelector(".l191-pause");if(!box)return;if(g.phase!=="end"){box.hidden=true;return}box.hidden=false;box.dataset.mode="end";box.innerHTML='<div class="l191-pcard"><b>'+esc(g.msg||"Fim da partida")+'</b><p>'+esc(g.online.names[0])+' '+g.score[0]+' × '+g.score[1]+' '+esc(g.online.names[1])+'</p><button type="button" data-arc-back>Voltar ao lobby</button></div>';box.querySelector("[data-arc-back]").onclick=()=>l190BbLeaveMatch()};
 const leave=l190BbLeaveMatch;l190BbLeaveMatch=function(){const g=L190_BB.g;if(!g?.online)return leave.apply(this,arguments);if(g.phase==="end"&&L204_BB.state?.phase==="playing"&&Date.now()-g.online.netAt<5000){toast("Aguarde a confirmação do placar.");return}const out=()=>{if(g.phase!=="end")l204BbLeave();l190BbHaltLive();L190_BB.tab="champ";l190BbPaint()};if(g.phase==="end")return out();if(uiModalOpen())return;uiConfirm("Sair da partida online?").then(ok=>{if(ok&&L190_BB.g===g)out()})};
 const escLive=l190BbEscLive;l190BbEscLive=function(){if(L190_BB.g?.online)return l190BbLeaveMatch();return escLive.apply(this,arguments)};
 const close=l190BbClose;l190BbClose=function(){if(L190_BB.g?.online||L204_BB.state?.phase==="waiting")l204BbLeave();return close.apply(this,arguments)};
 setInterval(()=>{if(L204_BB.busy||!L190_BB.ov||!l204BbUid()||L204_BB.leave)return;const g=L190_BB.g,o=g?.online,t=Date.now();if(t<L204_BB.next)return;L204_BB.next=t+(o?(o.fail?Math.min(1200,150*o.fail):Math.max(85,Math.min(160,(o.rtt||85)*.75))):1200);if(o){if(g.phase==="end"&&["finished","abandoned"].includes(L204_BB.state?.phase))return;void l204BbCall(o.side===0?"host":"guest")}else if(l204BbLobby()&&((!L204_BB.state&&!L204_BB.err)||L204_BB.state?.phase==="waiting"))void l204BbCall("status")},25);
 const st=document.createElement("style");st.textContent=`
 .l190-bb-ov:not(.l191-live) .l190-bb-box{width:min(1200px,100%);min-width:0;max-height:100dvh;display:flex;flex-direction:column}
 .l190-bb-ov:not(.l191-live) .l190-bb-body{flex:1;min-height:0;overflow:auto;padding:clamp(12px,2vw,25px);box-sizing:border-box}
 .l190-bb-hd,.l190-bb-tabs{flex-shrink:0;min-width:0}.l190-bb-hd>div,.l190-bb-hero>div{min-width:0;overflow-wrap:anywhere}
 .l190-bb-tabs{display:flex;flex-wrap:wrap;overflow:visible;gap:8px}.l190-bb-tabs button{flex:1 1 120px;white-space:normal;min-width:0}
 .l190-bb-card,.l190-bb-hero,.l190-kpi>div,.l190-it>div,.l195-mode button{min-width:0;overflow-wrap:anywhere;box-sizing:border-box}
 .l190-bb-card{overflow:visible}.l190-kpi{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,125px),1fr));gap:10px}.l190-kpi>div{padding:12px}.l190-kpi b{font-size:clamp(14px,2vw,21px)}
 .l190-bb-card .club-actions{display:flex;flex-wrap:wrap;gap:8px}.l190-bb-card .club-actions button,.l190-it button{max-width:100%;white-space:normal;overflow-wrap:anywhere}.l190-it{display:grid;grid-template-columns:auto minmax(0,1fr) auto;align-items:center;gap:10px}
 .l190-bb-ov:not(.l191-live) canvas.l190-bb-court{display:block;max-width:100%;width:100%;height:auto;aspect-ratio:16/9;border-radius:12px;margin-top:12px}
 .l204-lobby{display:grid;gap:16px;color:#f1f5f9}.l204-lobby-head{display:flex;flex-wrap:wrap;align-items:flex-start;justify-content:space-between;gap:12px}.l204-lobby h3{font-size:clamp(18px,3vw,26px);margin:0}.l204-lobby p{color:#c3cddb;line-height:1.5}.l204-online{color:#a5e9c5;font-size:13px}.l204-join,.l204-wait{display:grid;gap:10px;background:#111d2b;border:1px solid #3f5369;border-radius:12px;padding:clamp(12px,2vw,22px)}.l204-join label{font-weight:700}.l204-room{width:100%;box-sizing:border-box;min-height:43px;background:#0d1723;color:white;border:1px solid #8296ae;padding:11px;border-radius:8px;font-size:16px;text-transform:uppercase}.l204-join button,.l204-wait button{background:#ffb25e;color:#1c1711;border:0;padding:12px;border-radius:8px;font-weight:800}.l204-join small,.l204-note{color:#acbcd0;font-size:12px}
 .l204-bb-net{position:absolute;z-index:8;bottom:10px;left:50%;transform:translateX(-50%);background:#0b1625d9;color:#bde9ca;border:1px solid #4f6d7e;border-radius:9px;padding:6px 10px;max-width:80vw;text-align:center;pointer-events:none;font:700 12px system-ui}
 .l191-board .tm{min-width:0}.l191-board .tm small{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;max-width:32vw}
 @media(max-width:520px){.l190-bb-tabs button{flex:1 1 90px;font-size:12px;padding:8px}.l190-it{grid-template-columns:auto minmax(0,1fr)}.l190-it button{grid-column:2;justify-self:start}.l195-mode{grid-template-columns:1fr}.l204-bb-net{bottom:4px;font-size:10px}}
 `;document.head.appendChild(st);
})();
