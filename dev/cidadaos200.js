/* Lote 200 — Cidadãos, abordagem policial e reação à Blitz. */
const L200_C={case:null,menu:null,warning:null,zone:null,alerted:new Set(),nextAlert:0,owner:null,selection:null,status:null,feedback:null,nearButton:null,nearTarget:null,nextUI:0};
const L200_ARREST=.55,L201_REWARD=5000,L201_FINE=2500;
function l201Citizen(n){
 if(!n||!L141.npcs.includes(n))return false;
 if(!n.ai&&typeof l183Mind==="function")l183Mind(n,L141.npcs.indexOf(n));
 return !!(n.ai&&Number.isFinite(n.x)&&Number.isFinite(n.y)&&n.x>=0&&n.y!==-9999&&!n.ai.hid&&!n.noCarro);
}
function l201DetachRecruit(n,p){
 if(!n.recrutado)return;n.recrutado=false;n.defende=false;n.noCarro=false;
 if(Array.isArray(p.recrutas))p.recrutas=p.recrutas.filter(q=>q!==n);
 if(p.recrutaNpc===n)p.recrutaNpc=p.recrutas?.[0]||null;p.recrutado=!!p.recrutas?.length;
}
function l200Clamp(v){return Math.max(0,Math.min(1,Number(v)||0))}
function l200Illegal(a){return Math.max(l200Clamp(a?.cr),l200Clamp(a?.me))}
// Elegibilidade para RECOMPENSA, não para o botão de prisão.
function l200Eligible(n){const a=n?.ai;return !!(a&&l200Clamp(a.cr)>=L200_ARREST&&l200Clamp(a.me)>=L200_ARREST)}
function l200Car(){const st=l144St();return st?.car?.policial?st.car:null}
function l200Officer(){const p=l195Pol();return !!(L141.on&&L141.pl&&p.ronda&&!L146.ride)}
function l203Account(){return typeof l195Account==="function"?l195Account():"local"}
// Restaura a viatura da ronda quando o save a perdeu; não substitui um veículo em movimento.
function l203EnsureCruiser(){
 const v=l200Car();if(v)return v;
 const p=l195Pol(),st=l144St();if(!l200Officer()||st.drv)return null;
 const d=l205NearestDel(L141.pl),saved=p.carroPolicial;
 const candidates=[saved,...(d?[[78,46],[-78,46],[0,70],[110,20],[-110,20]].map(([x,y])=>({x:d.dx+x,y:d.dy+y})):[])];
 const q=candidates.find(o=>o&&Number.isFinite(o.x)&&Number.isFinite(o.y)&&o.x>=0&&o.y!==-9999&&!l141Hit(o.x,o.y,22));
 if(!q)return null;
 if(st.car&&!st.car.policial){if(p.carroGuardado&&p.carroGuardado.nm!==st.car.nm)return null;p.carroGuardado={...st.car,v:0}}
 st.car={x:q.x,y:q.y,a:0,v:0,nm:"Viatura Policial",policial:true,col:"#f4f7fb"};st.drv=0;
 p.carroPolicial={x:q.x,y:q.y,ativo:true};
 l200Save("Viatura da ronda recuperada.");return st.car;
}
function l203Select(n){L200_C.selection={n,ctl:n.ai.ctl};n.ai.l203Selected=1;n.ai.ctl=1;n.mv=false}
function l203Unselect(){const sel=L200_C.selection;L200_C.selection=null;if(!sel?.n?.ai)return;const a=sel.n.ai;delete a.l203Selected;if(!a.l200Hold)a.ctl=sel.ctl}

function l200Dist(a,b){return a&&b?Math.hypot(a.x-b.x,a.y-b.y):Infinity}
function l200Near(n,limit=145){return !!(l201Citizen(n)&&l200Dist(n,L141.pl)<=limit)}
function l200Save(msg){try{if(msg)log("👮 Cidadão: "+msg);save()}catch(e){console.error("Lote 200 save",e)}}
function l200Notice(msg){
 try{toast(msg)}catch(_){}try{l141Msg(msg,4500)}catch(_){}
 // Retorno independente do toast, que pode ficar atrás do mapa.
 if(!L141.on||!document.body)return;
 let el=L200_C.feedback;if(!el){el=document.createElement("div");el.className="l204-feedback";el.setAttribute("role","status");el.setAttribute("aria-live","polite");document.body.appendChild(el);L200_C.feedback=el}
 el.textContent=msg;
 if(typeof clearTimeout==="function")clearTimeout(L200_C.feedbackT);
 if(typeof setTimeout==="function")L200_C.feedbackT=setTimeout(()=>{if(L200_C.feedback===el){el.remove();L200_C.feedback=null}},6500);
}
function l200Point(n){const a=n.ai,pl=L141.pl,base=l183Proj(n.x,n.y);const choices=[];
 // Rotas curtas e válidas: usa as calçadas e evita cruzar sólidos.
 for(const [x,y] of [[base.x,base.y],[base.x+240,base.y],[base.x-240,base.y],[base.x,base.y+240],[base.x,base.y-240],[base.x+110,base.y],[base.x-110,base.y],[base.x,base.y+110],[base.x,base.y-110]]){
  if(x<20||y<20||x>L141_WX-20||y>L141_WY-20||Math.hypot(x-n.x,y-n.y)<14||l141Hit(x,y,12)||!l183Clear(n.x,n.y,x,y))continue;
  const score=l200Dist({x,y},pl)+Math.random()*30;choices.push({x,y,score});
 }choices.sort((a,b)=>b.score-a.score);return choices[0]||null;
}
function l200Walk(n,point,dt,speed){
 if(!point)return false;const dx=point.x-n.x,dy=point.y-n.y,d=Math.hypot(dx,dy);if(d<4)return true;
 const step=Math.min(d,speed*Math.max(0,Math.min(.06,dt))),vx=dx/d*step,vy=dy/d*step;
 if(!l141Hit(n.x+vx,n.y+vy,12)){n.x+=vx;n.y+=vy}else{let moved=false;if(!l141Hit(n.x+vx,n.y,12)&&Math.abs(vx)>.01){n.x+=vx;moved=true}if(!l141Hit(n.x,n.y+vy,12)&&Math.abs(vy)>.01){n.y+=vy;moved=true}if(!moved)return false}
 n.hz=Math.abs(dx)>=Math.abs(dy);n.dir=(n.hz?dx:dy)>=0?1:-1;n.t=(n.t||0)+dt*3;n.mv=true;
 const x=n.x%L141_ST,y=n.y%L141_ST,sw=l183SW();n.cr=(n.hz&&x>sw&&x<L141_RW-sw&&y<L141_RW)||(!n.hz&&y>sw&&y<L141_RW-sw&&x<L141_RW)?1:null;return l200Dist(n,point)<5;
}
function l200Restore(n,spot){
 if(!n?.ai)return;const a=n.ai;if(spot&&Number.isFinite(spot.x)&&Number.isFinite(spot.y)){n.x=spot.x;n.y=spot.y}
 if(!Number.isFinite(n.x)||!Number.isFinite(n.y)||n.x<0||n.y===-9999){const c=l200Car()||L141.pl||{x:100,y:100};n.x=c.x;n.y=c.y}
 delete a.l200Hold;a.hid=0;a.path=null;a.adv=null;a.then=null;n.l183think=0;n.mv=false;n.stop=0;n.cr=null;
 // Retorna à calçada pelo sistema original; evita reativação dentro de prédio.
 if(n.y<0){const d=L141_P.find(p=>p.k==="del");if(d){n.x=d.dx;n.y=d.dy+35}}
 const q=l183Proj(n.x,n.y);
 if(!l141Hit(q.x,q.y,12)&&l183Clear(n.x,n.y,q.x,q.y)){l183Release(n);return}
 const candidates=[{x:l183LX(n.x),y:n.y},{x:n.x,y:l183LY(n.y)},...[-120,120,-240,240].flatMap(d=>[{x:l183LX(n.x),y:n.y+d},{x:n.x+d,y:l183LY(n.y)}])];
 const safe=candidates.find(o=>!l141Hit(o.x,o.y,12)&&l183Clear(n.x,n.y,o.x,o.y));
 if(safe){a.ctl=1;a.st="vai";a.path=[[safe.x,safe.y]];a.then=null}
 else {const del=L141_P.find(p=>p.k==="del");a.ctl=1;a.st="ferido";a.preso=1;a.hid=1;a.hx=del?.dx||100;a.hy=(del?.dy||100)+34;a.wait=30;n.x=-9999;n.y=-9999}
}
function l200Cancel(reason,silent=false){
 const c=L200_C.case;if(!c)return;L200_C.case=null;
 if(c.phase!=="custody")l200Restore(c.n,c.last);
 l203Status();
 if(!silent&&reason)l200Notice(reason);
}
function l200Hold(n,st){const a=n.ai;l183Take(n);a.l200Hold=1;a.ctl=1;a.st=st;a.path=null;a.then=null;a.wait=0;a.adv=null;n.l183think=0;n.stop=0;n.cr=null}
const L205_DETAINED=new Map();
function l205NearestDel(pos){return typeof l205Delegacia==="function"?l205Delegacia(pos):L141_P.find(p=>p.k==="del")}
function l205Custody(p){
 if(!Array.isArray(p.l205Custody)){p.l205Custody=[];if(p.bandidoNoCarro){if(p.cidadaoDetido)p.l205Custody.push({kind:"cidadao",...p.cidadaoDetido});else p.l205Custody.push({kind:"legado",counted:true})}}
 return p.l205Custody
}
function l205Flags(p){const a=l205Custody(p);p.bandidoNoCarro=a.length>0;p.marcacao=a.length>0;const c=a.find(q=>q.kind==="cidadao");if(c)p.cidadaoDetido={i:c.i,nm:c.nm,justa:c.justa,penalty:c.penalty};else delete p.cidadaoDetido}
function l205AddPrisoner(p,c){const a=l205Custody(p);if(c.kind==="cidadao"&&a.some(q=>q.kind==="cidadao"&&q.i===c.i))return false;a.push(c);l205Flags(p);return true}
function l205ReleaseCustody(p){for(const n of L205_DETAINED.values())if(n?.ai?.l200Hold)l200Restore(n,l200Car()||L141.pl);L205_DETAINED.clear();l205Custody(p);p.l205Custody=[];l205Flags(p)}
function l205BindCustody(p){
 const a=l205Custody(p),v=l200Car();
 if(!p.ronda){if(a.length||L205_DETAINED.size)l205ReleaseCustody(p);return}
 const ids=new Set(a.filter(q=>q.kind==="cidadao").map(q=>q.i));
 for(const [i,n] of L205_DETAINED)if(!ids.has(i)){L205_DETAINED.delete(i);if(n.ai?.l200Hold)l200Restore(n,n.ai.hid?{x:n.ai.hx,y:n.ai.hy}:n)}
 if(v&&ids.size){l183Minds();for(const n of L141.npcs)if(ids.has(n.ai?.i)){if(!n.ai.l200Hold||n.ai.st!=="custodia")l200Hold(n,"custodia");L205_DETAINED.set(n.ai.i,n);n.ai.hid=1;n.ai.hx=v.x;n.ai.hy=v.y;n.x=-9999;n.y=-9999}}
 l205Flags(p)
}
function l200PutInCar(c){
 const p=l195Pol(),v=l200Car();if(!v){l200Notice("Viatura indisponível. O Cidadão continua sob escolta.");return false}
 const n=c.n;if(!l205AddPrisoner(p,{kind:"cidadao",i:n.ai.i,nm:n.ai.nm,justa:c.justa,penalty:c.penalty||0}))return false;
 l200Hold(n,"custodia");n.ai.hid=1;n.ai.hx=v.x;n.ai.hy=v.y;n.x=-9999;n.y=-9999;L205_DETAINED.set(n.ai.i,n);L200_C.case=null;
 l200Notice("🚔 Cidadão na viatura · "+l205Custody(p).length+" detido(s). "+(c.justa?"Entrega: +R$ 5.000.":"Prisão indevida já penalizada."));l200Save("Cidadão detido: "+n.ai.nm);l203Status();return true;
}
function l200Capture(c){
 if(!c||c!==L200_C.case)return;const n=c.n,v=l200Car();
 c.phase="escort";c.elapsed=0;c.last={x:n.x,y:n.y};c.trail=[];c.route=[];c.replan=0;c.stuck=0;c.lastPlayer={x:L141.pl.x,y:L141.pl.y};l200Hold(n,"detido");
 // A prisão indevida é penalizada no momento da captura, mesmo se abandonar a escolta.
 if(!c.justa&&!c.penalized){c.penalized=true;const balance=Math.max(0,Number(S.money)||0);c.penalty=Math.min(balance,L201_FINE);S.money=balance-c.penalty;const p=l195Pol();p.patente=Math.max(0,p.patente-3);l200Notice("⚠ Prisão indevida: −R$ "+c.penalty);l200Save("Prisão indevida: -"+c.penalty)}
 l183Say(n,"Estou rendido.",3);
 if(v&&l200Dist(v,n)<=130&&l200Dist(L141.pl,v)<=160)l200PutInCar(c);else l200Notice("Cidadão rendido! Ele seguirá você até a viatura.");l203Status();
}
function l200Start(n){
 l200Rebind();
 if(!l200Officer()||l144St().drv||!l200Near(n,185))return l200Notice("Em ronda, saia da viatura e aproxime-se do Cidadão.");
 if(!l200Car()&&!l203EnsureCruiser())return l200Notice("Viatura indisponível. Volte à Delegacia para recuperar a viatura da ronda.");
 if(n.ai.l200Hold||n.ai.st==="ferido")return l200Notice("Este Cidadão não está disponível agora.");
 const p=l195Pol();if(L200_C.case)return l200Notice("Conclua a escolta ou a perseguição em andamento.");
 // Avalia os medidores no momento da abordagem e congela o resultado.
 const justa=l200Eligible(n);l201DetachRecruit(n,p);
 const flee=Math.max(.16,Math.min(.78,.24+l200Illegal(n.ai)*.43-(p.patente||0)*.002));
 const c={n,justa,penalized:false,penalty:0,phase:"chase",elapsed:0,last:{x:n.x,y:n.y},point:null,choose:0,speed:175+60*l200Illegal(n.ai)};L200_C.owner=l203Account();L200_C.case=c;l200Hold(n,"fugindo");
 if(Math.random()<flee){l183Say(n,"Não vou ser preso!",2.5);l200Notice("🏃 O Cidadão está fugindo! Corra atrás e aproxime-se.")}
 else l200Capture(c);l203Status();return true;
}
function l200Delivery(){
 const p=l195Pol(),v=l200Car(),st=l144St(),del=l205NearestDel(v),records=l205Custody(p);
 if(!p.ronda||!records.length||!v||!st.drv||!del||l200Dist(v,{x:del.dx,y:del.dy})>=100)return false;
 // Esgota todos antes de creditar, evitando pagamento duplicado.
 p.l205Custody=[];l205Flags(p);p.bandidoT=180;let reward=0,valid=0;
 for(const q of records){if(q.kind==="cidadao"){
   const n=L205_DETAINED.get(q.i)||L141.npcs.find(n=>n.ai?.i===q.i);
   L205_DETAINED.delete(q.i);if(n?.ai){delete n.ai.l200Hold;n.ai.hid=1;const ret=del.dy<0?L141_P.find(p=>p.k==="del")||del:del;n.ai.hx=ret.dx;n.ai.hy=ret.dy+32;n.ai.wait=120;n.ai.ctl=1;n.ai.st="ferido";n.ai.preso=1;n.ai.cr=Math.max(0,l200Clamp(n.ai.cr)-.2);n.ai.me=Math.max(0,l200Clamp(n.ai.me)-.2);n.x=-9999;n.y=-9999}
   if(q.justa!==false){reward+=L201_REWARD;valid++}
  }else{reward+=2500+Math.floor(Math.random()*2000)}
  if(!q.counted)p.presos=(p.presos||0)+1
 }
 p.patente=Math.min(100,(p.patente||0)+valid*3);S.money=(Number(S.money)||0)+reward;
 l200Notice("👮 "+records.length+" detido(s) entregue(s) · +R$ "+reward);l200Save("Entrega coletiva: "+records.length+" · +"+reward);l203Status();return true;
}
function l200Rebind(){
 const p=l195Pol(),uid=l203Account();
 if(L200_C.owner!==uid){if(L200_C.case){const c=L200_C.case;L200_C.case=null;l200Restore(c.n,c.last)}for(const n of L205_DETAINED.values())if(n.ai?.l200Hold)l200Restore(n,{x:n.ai.hx,y:n.ai.hy});L205_DETAINED.clear();l203Unselect();L200_C.owner=uid}
 l205BindCustody(p)
}
function l203Escort(c,dt,v,driver){
 const n=c.n,pl=L141.pl,d=l200Dist(n,pl);
 if(!v){n.mv=false;return}
 if(l200Dist(n,v)<=130&&l200Dist(pl,v)<=160&&(!driver||Math.abs(v.v||0)<40)){l200PutInCar(c);return}
 if(driver){n.mv=false;return}
 const point={x:pl.x,y:pl.y};c.trail=c.trail||[];c.route=c.route||[];
 const prev=c.lastPlayer||point;
 // Táxi ou mudança instantânea não deve criar uma reta atravessando o mapa.
 if(l200Dist(prev,point)>500){c.trail=[];c.route=[];c.replan=0}
 c.lastPlayer=point;
 const tail=c.trail[c.trail.length-1];
 if(!tail||l200Dist(tail,point)>=24)c.trail.push(point);
 // Evita acumular memória durante esperas longas.
 if(c.trail.length>180)c.trail.splice(0,c.trail.length-180);
 if(d<=40){while(c.trail.length>1)c.trail.shift();c.route=[];n.mv=false;return}
 // Se há linha livre, siga diretamente; caso contrário, reproduza as curvas do jogador.
 let target=null;
 if(d<=1000&&l183Clear(n.x,n.y,pl.x,pl.y)){target=point;c.route=[];c.trail=[point]}
 else {
  for(let i=c.trail.length-1;i>=0;i--){const q=c.trail[i];if(l200Dist(n,q)<=380&&l183Clear(n.x,n.y,q.x,q.y)){c.trail.splice(0,i);target=q;break}}
  if(!target){
   c.replan=(c.replan||0)-dt;
   if((!c.route.length||c.stuck>1)&&c.replan<=0){
    c.replan=1.2;
    const dest=c.trail[0]||point;
    const route=typeof l183Route==="function"?l183Route(n.x,n.y,dest.x,dest.y).map(([x,y])=>({x,y})):[];
    let from=n; c.route=[];
    for(const q of route){if(!l183Clear(from.x,from.y,q.x,q.y))break;if(l200Dist(from,q)>3)c.route.push(q);from=q}
   }
   target=c.route[0]||null;
  }
 }
 if(!target){n.mv=false;return}
 const before={x:n.x,y:n.y};
 // Recupera o atraso sem perder a escolta ao correr ou contornar esquinas.
 const speed=Math.min(510,Math.max(165,150+d*1.35));
 if(l200Walk(n,target,dt,speed)){if(c.route[0]===target)c.route.shift();if(c.trail[0]===target&&c.trail.length>1)c.trail.shift()}
 c.stuck=l200Dist(n,before)<.1?(c.stuck||0)+dt:0;c.last={x:n.x,y:n.y};
}
function l203Status(){
 const c=L200_C.case,p=l195Pol(),v=l200Car(),pl=L141.pl;
 if(!L141.on||!p.ronda||(!c&&!p.bandidoNoCarro)||!L141.el){L200_C.status?.remove();L200_C.status=null;return}
 let el=L200_C.status;
 if(!el){el=document.createElement("div");el.className="l203-custody";el.setAttribute("role","status");el.innerHTML='<b data-custody-title></b><small data-custody-text></small><button type="button" data-custody-cancel>Abandonar abordagem</button>';
 el.addEventListener("click",e=>{e.preventDefault();e.stopPropagation();if(e.target.closest?.("[data-custody-cancel]")&&L200_C.case?.phase!=="custody"){l200Cancel("Abordagem encerrada.");l203Status()}});
 L141.el.appendChild(el);L200_C.status=el}
 const title=el.querySelector?.("[data-custody-title]"),body=el.querySelector?.("[data-custody-text]"),btn=el.querySelector?.("[data-custody-cancel]");
 if(!title||!body||!btn)return;
 if(c?.phase==="chase"){title.textContent="🏃 Cidadão em fuga";body.textContent="Aproxime-se para capturar · "+Math.round(l200Dist(c.n,pl))+" m";btn.hidden=false}
 else if(c?.phase==="escort"){title.textContent="👮 Cidadão detido · escolta";body.textContent=!v?"Viatura indisponível · volte à Delegacia.":l144St().drv?"Pare e saia da viatura; aguarde o detido.":"Conduza-o à viatura · "+Math.round(l200Dist(pl,v))+" m · detido a "+Math.round(l200Dist(c.n,pl))+" m";btn.hidden=false}
 else {const total=l205Custody(p).length;title.textContent="🚔 "+total+" detido(s) na viatura";body.textContent="Leve todos à Delegacia mais próxima para concluir as prisões.";btn.hidden=true}
}
function l200CaseStep(dt){
 if(!L141.on)return;l200Rebind();const p=l195Pol(),c=L200_C.case;
 if(c){
  const n=c.n,v=l200Car(),driver=l144St().drv;
  if(!p.ronda){L200_C.case=null;l200Restore(n,c.last);l203Status();return}
  {c.elapsed+=dt;const d=l200Dist(n,L141.pl);
   if(c.phase==="chase"){
    if(c.elapsed>35||d>1050||driver){l200Cancel("O Cidadão escapou da abordagem.")}
    else if(c.elapsed>.85&&d<65){l200Capture(c)}
    else{c.choose-=dt;if(!c.point||c.choose<=0){c.point=l200Point(n);c.choose=1.3}if(l200Walk(n,c.point,dt,c.speed))c.point=null;c.last={x:n.x,y:n.y}}
   }else if(c.phase==="escort"){l203Escort(c,dt,v,driver)}
  }
 }
 l200Delivery();l203Status();
}
function l200Action(n,k){
 l183RadClose();if(!l200Officer()||l144St().drv||!l200Near(n,220))return l200Notice("Aproxime-se do Cidadão a pé.");
 if(n.ai.l200Hold)return l200Notice("Este Cidadão já está em abordagem.");
 const p=l195Pol(),a=n.ai,eligible=l200Eligible(n);
 if(k==="prender")return l200Start(n);
 if(k==="documento"){l200Notice("Documento: "+a.nm+" · "+((a.cop?"Policial · ":"")+(eligible?"Roubo e mercado ilegal altos":"Indicadores abaixo do critério")));l183Say(n,"Aqui está meu documento.");return}
 if(k==="revistar"){l200Notice(eligible?"Revista: os dois indicadores ilegais estão altos.":"Revista: prisão indevida gera penalidade em dinheiro.");l183Say(n,eligible?"Tudo bem...":"Não devo nada.");return}
 if(k==="liberar"){l183Say(n,"Obrigado, oficial.");l200Notice("Cidadão liberado.");return}
 if(k==="ameacar"){if(!a.l200Threatened||Date.now()-a.l200Threatened>60000){a.l200Threatened=Date.now();p.patente=Math.max(0,p.patente-2);l200Save("Advertência abusiva: -2 patente.")}l183Say(n,"Vou embora!");l200Notice("Ameaça: atitude abusiva reduz a patente.");return}
 if(k==="matar"){
  // Ação fictícia com penalidade; nenhum dinheiro ou progresso por agressão.
  if(a.cop||n.recrutado)return l200Notice("Ação bloqueada contra policial em serviço.");
  p.patente=Math.max(0,p.patente-20);S.heat=Math.min(100,(Number(S.heat)||0)+15);
  l183Take(n);a.adv=null;a.then=null;a.path=null;a.st="ferido";a.wait=90;a.hid=1;a.hx=n.x;a.hy=n.y;n.x=-9999;n.y=-9999;n.cr=null;l200Notice("Ação extrema: patente e reputação penalizadas.");l200Save("Ação extrema contra cidadão.");return;
 }
}
function l200Bar(label,v,kind){const value=Math.round(l200Clamp(v)*100);return '<div class="l200-meter '+kind+'"><span>'+label+'</span><b>'+value+'%</b><i><em style="width:'+value+'%"></em></i></div>'}
function l200Rad(n){
 if(!l200Officer())return false;
 if(!l201Citizen(n)||!L141.el)return true;
 if(l144St().drv||!l200Near(n,185)){l200Notice("Saia da viatura e aproxime-se do Cidadão.");return true}
 if(n.ai.l200Hold){l200Notice("Este Cidadão já está em abordagem.");return true}
 try{l147RadClose();l195BlitzCloseMenu()}catch(_){}l183RadClose();L141.keys={};L141.joy=null;const a=n.ai,eligible=l200Eligible(n);
 L183.rad={n};l203Select(n);const el=document.createElement("div");el.className="l183-rad l200-rad";el.setAttribute("role","dialog");el.setAttribute("aria-label","Abordagem do Cidadão");el.setAttribute("aria-modal","true");
 const acts=[["prender","🚔","Prender",a.st==="ferido"],["revistar","🔎","Revistar"],["documento","🪪","Pegar documento"],["ameacar","⚠️","Ameaçar"],["liberar","✓","Liberar cidadão"],["matar","⚠","Matar cidadão",a.cop||n.recrutado]];
 const width=Math.min(window.innerWidth||400,window.innerHeight||400),radius=Math.max(96,Math.min(137,(width-88)/2)),size=Math.min(78,Math.max(55,radius*.60));
 el.innerHTML='<div class="l183-ring l200-ring" style="--r:'+radius+'px;--button:'+size+'px">'+acts.map(([k,ic,label,disabled],i)=>{const ang=-Math.PI/2+i*Math.PI/3;return '<button type="button" class="l183-rb l200-rb '+k+'" data-m="l204cid" data-k="'+k+'" data-cid="'+k+'" '+(disabled?"disabled":"")+' style="left:calc(50% + '+Math.round(Math.cos(ang)*radius)+'px);top:calc(50% + '+Math.round(Math.sin(ang)*radius)+'px)"><span>'+ic+'</span><small>'+label+'</small></button>'}).join("")+
 '<section class="l200-center"><b>Cidadão · '+esc(a.nm)+'</b><small class="'+(eligible?"suspect":"honest")+'">'+(eligible?"Prisão válida: +R$ 5.000":"Prisão indevida: −R$ 2.500")+'</small>'+l200Bar("Roubo",a.cr,"crime")+l200Bar("Mercado",a.me,"crime")+l200Bar("Lei",a.lei,"law")+l200Bar("Fumo",a.fu,"neutral")+'<button type="button" data-cid="close" aria-label="Fechar abordagem">✕ Fechar</button></section></div>';
 // Menu está fora do stacking context do mapa. Captura apenas eventos dos seus botões.
 let armed=null,done=false,timer;
 const action=(e,b)=>{
  if(done||L200_C.menu!==el||!b||b.disabled)return;
  done=true;if(typeof clearTimeout==="function")clearTimeout(timer);
  e?.preventDefault?.();e?.stopImmediatePropagation?.();
  const k=b.dataset.cid;
  if(k==="close")return l183RadClose();
  try{l200Action(n,k)}catch(err){console.error("[Lote 204 ação]",err);l183RadClose();l200Notice("Falha ao executar "+k+". Tente novamente.")}
 };
 el.addEventListener("pointerdown",e=>{const b=e.target.closest?.("[data-cid]");armed=b&&!b.disabled?{b,id:e.pointerId,x:e.clientX,y:e.clientY}:null;e.stopPropagation()});
 el.addEventListener("pointercancel",()=>{armed=null});
 el.addEventListener("pointerup",e=>{e.stopPropagation();const b=e.target.closest?.("[data-cid]"),a=armed;armed=null;
  // Clique sem movimento: redundância se algum manipulador externo consumir o click.
  if(a&&a.b===b&&a.id===e.pointerId&&Math.hypot(a.x-e.clientX,a.y-e.clientY)<18&&typeof setTimeout==="function")timer=setTimeout(()=>action(null,b),90);
 });
 el.addEventListener("click",e=>{e.stopPropagation();const b=e.target.closest?.("[data-cid]");if(b)action(e,b)},true);
 (document.body||L141.el).appendChild(el);L200_C.menu=el;if(L195_BL.ui)L195_BL.ui.style.visibility="hidden";return true;
}
// O botão de proximidade também funciona quando o NPC é pequeno ou o canvas está em 2.5D.
function l204Nearby(){
 if(!l200Officer()||l144St().drv||L200_C.menu||L195_BL.menu||L141.el?.querySelector?.(".l141-pan")?.hidden===false)return null;
 let best=null,d=185;
 for(const n of L141.npcs){if(!l201Citizen(n)||n.ai.l200Hold||n.ai.st==="ferido")continue;const dist=l200Dist(n,L141.pl);if(dist<d){best=n;d=dist}}
 return best;
}
function l204NearbyUI(){
 if(!document.body)return;
 const n=l204Nearby();L200_C.nearTarget=n;
 if(!n){L200_C.nearButton?.remove();L200_C.nearButton=null;return}
 let b=L200_C.nearButton;if(!b){b=document.createElement("button");b.type="button";b.className="l204-near";b.addEventListener("click",e=>{e.preventDefault();e.stopPropagation();const t=l204Nearby();if(t)l200Rad(t);else l200Notice("Aproxime-se de um Cidadão.")});document.body.appendChild(b);L200_C.nearButton=b}
 b.textContent="👮 Abordar Cidadão · "+n.ai.nm+" · "+Math.round(l200Dist(n,L141.pl))+" m";
}
function l200Danger(b){
 if(!b)return null;let best=null,dist=Infinity;
 for(const d of L141_D){if(!/Morro|Zona Industrial|Beco/i.test(d[2]))continue;const x=l141O(d[0]),y=l141O(d[1]),dx=Math.max(x-b.x,0,b.x-(x+L141_B)),dy=Math.max(y-b.y,0,b.y-(y+L141_B)),dd=Math.hypot(dx,dy);if(dd<320&&dd<dist){best=d;dist=dd}}
 return best;
}
function l200BlitzThreat(f){return !!(L195_BL.run&&L200_C.zone&&L200_C.alerted.has(f)&&!f.dead&&!f.ally&&!f.cop&&!f.T?.[2])}
function l200ThreatStep(dt){
 const b=L195_BL.run,d=l200Danger(b);
 if(!b||!d){if(L200_C.zone){for(const f of L200_C.alerted)if(f.st==="chase")f.st="back";L200_C.alerted.clear();L200_C.zone=null;L200_C.nextAlert=0}return}
 const zone=d[2];if(L200_C.zone!==zone){L200_C.zone=zone;L200_C.alerted.clear();L200_C.nextAlert=2;l200Notice("⚠ Blitz em área perigosa: bandidos da região podem reagir!")}
 L200_C.nextAlert-=dt;if(L200_C.nextAlert>0)return;L200_C.nextAlert=9;
 if(L200_C.alerted.size>=3)return;
 // Reutiliza os inimigos existentes, sem gerar ondas infinitas ou recompensas novas.
 const candidates=L142.foes.filter(f=>!f.dead&&!f.ally&&!f.cop&&!f.T?.[2]&&["trafic","ladrao","capanga","chefe","assalt"].includes(f.ty)&&!L200_C.alerted.has(f)&&l200Dist(f,b)<1550&&(!f.night||l141Night())&&(typeof l149IsPup!=="function"||!l149IsPup(f))).sort((a,c)=>l200Dist(a,b)-l200Dist(c,b));
 const f=candidates[0];if(f){L200_C.alerted.add(f);f.st="chase";f.cd=Math.max(1,f.cd||0);l142Say(f,"A blitz chamou atenção!");l200Notice("⚠ Bandido da região reagiu à Blitz.")}
}
(function(){
 const closeRad=l183RadClose;l183RadClose=function(){l203Unselect();L200_C.menu?.remove();L200_C.menu=null;if(L195_BL.ui)L195_BL.ui.style.visibility="";return closeRad.apply(this,arguments)};
 const openRad=l183RadOpen;l183RadOpen=function(n){if(l200Rad(n))return;const r=openRad.apply(this,arguments);const label=L141.el?.querySelector(".l183-rc b");if(label)label.textContent="Cidadão · "+n.ai.nm;return r};
 const step=l141Step;l141Step=function(dt){if(L141.on){try{l200ThreatStep(dt)}catch(e){console.error("[Lote 203 Blitz]",e)}}let r;try{r=step.apply(this,arguments)}catch(e){console.error("[Lote 204 passo do mapa]",e)}if(L141.on){try{l200CaseStep(dt);if(L200_C.menu&&!l200Officer()){l183RadClose();l200Notice("Abordagem encerrada: ronda indisponível.")}L200_C.nextUI-=dt;if(L200_C.nextUI<=0){L200_C.nextUI=.2;l204NearbyUI()}}catch(e){console.error("[Lote 200 cidadãos]",e)}}return r};
 const close=l141Close;l141Close=function(){l183RadClose();if(L200_C.case?.phase!=="custody")l200Cancel(null,true);L200_C.status?.remove();L200_C.status=null;L200_C.nearButton?.remove();L200_C.nearButton=null;L200_C.feedback?.remove();L200_C.feedback=null;L200_C.alerted.clear();L200_C.zone=null;L200_C.warning?.remove();L200_C.warning=null;return close.apply(this,arguments)};
 const faint=l142Faint;l142Faint=function(){l195BlitzEnd(true);l183RadClose();if(L200_C.case?.phase!=="custody")l200Cancel(null,true);return faint.apply(this,arguments)};
 const top=L141.hookTop;L141.hookTop=function(c,vis,t,z){if(top)top.apply(this,arguments);if(!L141.pl)return;c.save();try{c.textAlign="center";c.font="bold "+Math.max(11,10/(z||1))+"px system-ui";for(const n of L141.npcs){if(!n.ai||n.ai.hid||!vis(n.x-45,n.y-85,90,95))continue;const p=L200_C.case;if(p?.n!==n&&l200Dist(n,L141.pl)>150)continue;const label=p?.n===n?(p.phase==="chase"?"🏃 FUGINDO":p.phase==="escort"?"👮 DETIDO":"Cidadão"):"Cidadão · "+n.ai.nm;c.strokeStyle="#111b";c.lineWidth=4;c.strokeText(label,n.x,n.y-83);c.fillStyle=p?.n===n?"#ffdb73":"#f0f5ff";c.fillText(label,n.x,n.y-83)}}finally{c.restore()}};
 const oldOpen=L141.hookOpen;L141.hookOpen=function(el){if(oldOpen)oldOpen.apply(this,arguments);l200Rebind();const h=el.querySelector(".l141-help");if(h)h.textContent=h.textContent.replace(/pedestre/g,"Cidadão");};
 const st=document.createElement("style");st.textContent=`
 .l200-rad{position:fixed!important;inset:0!important;z-index:2147483000!important;display:flex;align-items:center;justify-content:center;background:radial-gradient(circle,#0a142bc9 0,#0005 68%);pointer-events:auto;touch-action:manipulation}
 body:has(.l200-rad) .l195-bl-panel,body:has(.l200-rad) #btn-ronda,body:has(.l200-rad) #btn-recrutar-pol{visibility:hidden;pointer-events:none}
 .l203-custody{position:absolute;top:clamp(160px,24vh,220px);left:50%;transform:translateX(-50%);z-index:9;width:min(88vw,370px);display:grid;gap:4px;padding:9px 12px;background:#132437f2;color:#f1f6fb;border:1px solid #e0bb55;border-radius:10px;text-align:center;pointer-events:none}.l203-custody small{color:#c6d8eb}.l203-custody button{pointer-events:auto;margin:auto;padding:4px 8px;border:1px solid #9eafbf;border-radius:6px;color:#e5eef9;background:#253b51;font-size:11px}.l203-custody [hidden]{display:none!important}
 .l204-feedback{position:fixed;z-index:2147483001;top:clamp(76px,12vh,120px);left:50%;transform:translateX(-50%);width:max-content;max-width:min(88vw,510px);padding:13px 18px;background:#13283e;color:#f8fafc;border:1px solid #edc46f;border-radius:12px;box-shadow:0 5px 22px #0009;text-align:center;font:700 14px/1.45 system-ui;pointer-events:none}
 .l204-near{position:fixed;z-index:1000001;bottom:calc(215px + env(safe-area-inset-bottom));left:50%;transform:translateX(-50%);max-width:90vw;padding:10px 14px;background:#1c4770;color:white;border:1px solid #91b9db;border-radius:9px;font:700 13px system-ui;box-shadow:0 3px 12px #0008}
 body:has(.l200-rad) .l204-near{visibility:hidden;pointer-events:none}
 .l200-ring{width:calc(var(--r)*2 + var(--button));height:calc(var(--r)*2 + var(--button));pointer-events:auto}
 .l200-rb{width:var(--button);height:var(--button);margin:calc(var(--button)*-.5) 0 0 calc(var(--button)*-.5);background:#243f59;border-color:#86aac9}
 .l200-rad button{pointer-events:auto!important;touch-action:manipulation;cursor:pointer}.l200-rb small{font-size:clamp(9px,2.6vw,11px)}.l200-rb span{font-size:19px}.l200-rb.prender{background:#24547b}.l200-rb.liberar{background:#1b6b51}.l200-rb.matar,.l200-rb.ameacar{background:#70393d}.l200-rb:disabled{background:#27303b;border-color:#68727d;opacity:.48;cursor:not-allowed;transform:none}
 .l200-center{position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);box-sizing:border-box;width:min(154px,calc(var(--r)*2 - var(--button) - 8px));background:#111d2c;border:2px solid #8dacc9;border-radius:17px;color:#fff;padding:8px;display:grid;gap:3px;text-align:center;box-shadow:0 3px 18px #000b}.l200-center>b{font-size:11px;overflow-wrap:anywhere}.l200-center>small{font-size:9px;font-weight:800}.l200-center .suspect{color:#ffc06c}.l200-center .honest{color:#aeeac4}
 .l200-meter{display:grid;grid-template-columns:1fr auto;gap:1px;color:#cbd9e5;font-size:9px;text-align:left}.l200-meter i{grid-column:1/-1;height:4px;border-radius:5px;background:#324357;overflow:hidden}.l200-meter em{display:block;height:100%;background:#f19459}.l200-meter.law em{background:#62c8e6}.l200-meter.neutral em{background:#9ea6b8}.l200-center button{background:#24374a;border:1px solid #647e95;border-radius:7px;color:#fff;font-size:10px;padding:4px}
 `;document.head.appendChild(st);
 try{L81_LOG.unshift(["Lote 200","21/12/2026","Cidadãos e profissão policial","NPCs de calçada são Cidadãos. Prisão só com roubo ou mercado ilegal ≥55% e superior à lei; menu radial, revista, documento, perseguição, rendição, escolta, viatura e entrega. Blitz perto do Morro ou Zona Industrial atrai bandidos existentes. Correções de entrega, estados e colisões da abordagem."]);L81_LOG.unshift(["Lote 201","21/12/2026","Blitz em qualquer rua e prisão de cidadãos","A Blitz detecta a faixa mais próxima da posição do policial, ajusta o sentido e desloca a marcação para fora da faixa de pedestres. Qualquer Cidadão visível pode ser preso; roubo e mercado ilegal ≥55% dão R$ 5.000 na entrega. Demais prisões têm multa de até R$ 2.500 na captura."])}catch(e){}
})();
