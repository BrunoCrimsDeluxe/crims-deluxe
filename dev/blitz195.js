/* Lote 195 — Blitz: abordagem do tráfego real, sem carros fictícios. */
const L195_BL={run:null,menu:null,ui:null,seen:null};
function l195Pol(){if(!S.policia||typeof S.policia!=="object")S.policia={};const p=S.policia;if(!Number.isFinite(p.patente))p.patente=50;if(!Number.isFinite(p.presos))p.presos=0;return p}
function l195Viatura(){const s=l144St();return L141.on&&l195Pol().ronda&&s.car&&s.car.policial&&!s.drv?s.car:null}
// Lote 201: a Blitz depende da posição do policial, não da distância à viatura.
function l195City(p){return !!(p&&Number.isFinite(p.x)&&Number.isFinite(p.y)&&p.x>=0&&p.y>=0&&p.x<=L141_WX&&p.y<=L141_WY)}
// A ronda, e não a existência da viatura, habilita a Blitz a pé.
function l195Account(){try{return typeof l43Sess==="function"?(l43Sess()?.uid||"local"):"local"}catch(e){return "local"}}
function l195Duty(){return !!(L141.on&&l195Pol().ronda)}
function l195Near(){return !!(l195Duty()&&!l144St().drv&&!L146.ride&&l195City(L141.pl))}
function l195RunValid(b){const pl=L141.pl;return !!(b&&l195Duty()&&b.uid===l195Account()&&l195City(pl)&&Math.hypot(pl.x-b.x,pl.y-b.y)<=(b.reach||520))}
function l195SyncRun(){const b=L195_BL.run;if(!b)return;if(!l195RunValid(b)){l195BlitzEnd(true);return}const p=l195Pol();if(!p.blitz||p.blitz.x!==b.x||p.blitz.y!==b.y||!p.blitz.ativo)p.blitz={ativo:true,x:b.x,y:b.y,hz:b.hz,l:b.l,dir:b.dir}}
function l195StartHint(){if(!l195Duty())return "Inicie a ronda policial.";if(L146.ride)return "Desça do transporte antes de iniciar.";if(!l195City(L141.pl))return "Volte às ruas da Cidade.";if(l144St().drv)return "Pare a viatura e saia para montar a Blitz.";return ""}
function l195Lane(c){return c.l*L141_ST+(c.hz?(c.dir>0?L141_RW*.7:L141_RW*.3):(c.dir>0?L141_RW*.3:L141_RW*.7))}
function l195Same(c,b){return c.hz===b.hz&&c.l===b.l&&c.dir===b.dir}
function l195XY(b,p){return b.hz?[p,b.lane]:[b.lane,p]}
function l195Place(pos,v){
 // Geometria real: 6 ruas horizontais/verticais, duas faixas por rua, mesmo sem carro visível.
 if(!l195City(pos))return null;
 const picks=[],margin=100,face=pos.dir;
 for(const hz of [true,false])for(let l=0;l<=(hz?L141_NY:L141_NX);l++)for(const dir of [1,-1]){
  const lane=l195Lane({hz,l,dir}),per=Math.abs((hz?pos.y:pos.x)-lane),axis=hz?pos.x:pos.y;
  const sameDir=face===(hz?(dir>0?"r":"l"):(dir>0?"d":"u"));
  for(let seg=0;seg<(hz?L141_NX:L141_NY);seg++){
   const lo=seg*L141_ST+L141_RW+margin,hi=(seg+1)*L141_ST-margin;
   if(lo>hi)continue;
   let p=Math.max(lo,Math.min(hi,axis+dir*45));
   // Se a viatura está na mesma faixa, posicione a barreira antes dela para não bloquear o primeiro carro.
   if(v&&Math.abs((hz?v.y:v.x)-lane)<56&&Math.abs((hz?v.x:v.y)-p)<145){
    const avoid=(hz?v.x:v.y)-dir*115;
    if(avoid>=lo&&avoid<=hi)p=avoid;else continue;
   }
   const [x,y]=l195XY({hz,lane},p),dist=Math.hypot(x-pos.x,y-pos.y);
   // A direção de caminhada desempata somente quando as faixas ficam quase equidistantes.
   picks.push({hz,l,dir,lane,p,x,y,dist,vx:v?.x,vy:v?.y,score:dist+per*.6+(sameDir?0:12)});
  }
 }
 return picks.sort((a,b)=>a.score-b.score)[0]||null;
}
function l195Direction(b){return b.hz?(b.dir>0?"→ Leste":"← Oeste"):(b.dir>0?"↓ Sul":"↑ Norte")}
function l195BlitzStart(){
 l195SyncRun();
 if(L195_BL.run){toast("Encerre a Blitz atual antes de montar outra.");return false}
 const hint=l195StartHint();if(hint){toast(hint);return false}
 const p=l195Pol(),v=l195Viatura(),b=l195Place(L141.pl,v);if(!b)return toast("Não encontrei uma faixa de circulação nesta região.");
 // Reconciliar a posição visual do anfitrião com a simulação local antes de iniciar a fila.
 if(typeof L167!=="undefined"&&L167.on)for(const c of L141.cars){
  if(!l195Same(c,b)||c.off||c.l167off||!Number.isFinite(c.x)||!Number.isFinite(c.y))continue;
  const axis=b.hz?c.x:c.y;if(axis>=-80&&axis<=(b.hz?L141_WX:L141_WY)+80){c.p=axis;c.cv=Number.isFinite(c.cv)?c.cv:c.v}
 }
 L195_BL.run={...b,reach:Math.max(520,b.dist+230),uid:l195Account(),queue:new Map(),released:new Set(),done:0};
 p.blitz={ativo:true,x:b.x,y:b.y,hz:b.hz,l:b.l,dir:b.dir};
 toast("🚨 Blitz ativa · "+l195Direction(b)+". Vá até a marcação e aborde a fila.");l195BlitzUI();return true;
}
function l195BlitzCloseMenu(){if(L195_BL.menu)L195_BL.menu.remove();L195_BL.menu=null}
function l195BlitzEnd(silent=false){
 const b=L195_BL.run;
 L195_BL.run=null;
 // Uma troca real de conta não pode apagar os dados do novo usuário.
 if(!b||b.uid===l195Account())l195Pol().blitz=null;
 l195BlitzCloseMenu();
 if(!silent&&b)toast("🚨 Blitz encerrada. Trânsito liberado.");
}
function l195BlitzHead(b=L195_BL.run){if(!b)return null;return [...b.queue.values()].filter(q=>!q.car.off&&L141.cars.includes(q.car)).sort((a,c)=>(c.car.p-a.car.p)*b.dir)[0]||null}
function l195BlitzStop(c,lane){
 const b=L195_BL.run;if(!b||!l195Same(c,b))return null;
 const d=(b.p-c.p)*c.dir;
 if(b.released.has(c)){if(d<-420||d>1000)b.released.delete(c);else return null}
 if(d<-1||d>850)return null;
 // O carro à frente já foi processado pelo motor de tráfego.
 if(d<=Math.max(220,c.cv*.8+95)||b.queue.has(c)){
  if(!b.queue.has(c))b.queue.set(c,{car:c,kind:Math.random()<.28?"irregular":"regular",checked:false,threat:false});c.gh=0;
  return b.p;
 }
 return null;
}
function l195BlitzRelease(q){const b=L195_BL.run;if(!b||!b.queue.has(q.car))return;b.queue.delete(q.car);b.released.add(q.car);b.done++}
function l195Ready(q){const pl=L141.pl,b=L195_BL.run;return !!(b&&q&&pl&&l195Near()&&q===l195BlitzHead(b)&&Math.abs(q.car.cv)<6&&Math.hypot(pl.x-q.car.x,pl.y-q.car.y)<195)}
function l200CurrentCase(){try{return typeof L200_C!=="undefined"&&L200_C.case}catch(e){return null}}
function l195BlitzAction(q,k){
 // Fecha antes de qualquer validação, aviso ou gravação. Uma ação por abertura.
 l195BlitzCloseMenu();if(!l195Ready(q))return toast("Aproxime-se do primeiro carro parado.");
 const p=l195Pol(),ir=q.kind==="irregular",ok=Math.random()<Math.min(.95,.6+p.patente/200);let cash=0,rank=0,msg="",release=true;
 switch(k){
 case "documento":release=false;if(q.checked)return toast(ir?"Já verificado: irregularidade encontrada.":"Já verificado: documentação regular.");q.checked=true;msg=ir?"Documentação irregular. Decida a abordagem.":"Documentos regulares.";break;
 case "ameacar":release=false;if(q.threat)return toast("Esta abordagem já foi realizada.");q.threat=true;rank=-2;msg="Advertência aplicada; patente reduzida.";break;
 case "deixar":rank=q.checked&&!ir?1:0;msg="Veículo liberado.";break;
 case "multar":if(!q.checked)return toast("Confira os documentos primeiro.");if(!ir){rank=-2;msg="Multa indevida; veículo liberado."}else{rank=ok?2:-1;cash=ok?400+Math.floor(Math.random()*600):0;msg=ok?"Multa aplicada.":"Multa contestada."}break;
 case "apreender":if(!q.checked||!ir)return toast("É necessário confirmar uma irregularidade.");rank=ok?3:-2;cash=ok?1500:0;if(ok){q.car.l204ImpoundUntil=Date.now()+30000;q.car.off=true;q.car.x=-9999;q.car.y=-9999;q.car.cv=0}msg=ok?"Veículo apreendido por 30 segundos.":"Apreensão não concluída; via liberada.";break;
 case "prender":if(!l195Viatura())return toast("É necessária uma viatura disponível para transportar o detido.");if(p.bandidoNoCarro||(typeof l200CaseStep==="function"&&l200CurrentCase()))return toast("Conclua primeiro a abordagem ou entregue o detido na delegacia.");if(!q.checked||!ir)return toast("Confira se há irregularidade antes de prender.");if(ok){p.presos++;p.bandidoNoCarro=true;p.marcacao=true;p.bandidoCarro=null;rank=3;msg="Detido na viatura. Leve-o à delegacia."}else{rank=-3;msg="Não foi possível prender; veículo liberado."}break;
 case "matar":rank=-15;cash=-1000;msg="Ação extrema. Patente reduzida.";break;
 default:return;
 }
 if(release)l195BlitzRelease(q);p.patente=Math.max(0,Math.min(100,p.patente+rank));if(cash)S.money=Math.max(0,S.money+cash);
 msg+=(cash?" "+(cash>0?"+":"−")+"R$ "+Math.abs(cash):"");toast(msg);try{log("🚨 Blitz: "+msg);save()}catch(e){console.error("Blitz save",e)}
 l195BlitzUI();
}
function l195BlitzMenu(){
 const q=l195BlitzHead();if(!l195Ready(q))return toast("Espere o primeiro carro parar e aproxime-se.");
 l195BlitzCloseMenu();const menu=document.createElement("div");menu.className="l195-bl-modal";menu.setAttribute("role","dialog");menu.setAttribute("aria-modal","true");
 menu.innerHTML='<section><header><b>🚔 Abordagem policial</b><button data-act="close" aria-label="Fechar">✕</button></header><p>'+(!q.checked?"Documentos ainda não conferidos":q.kind==="irregular"?"⚠ Irregularidade confirmada":"✓ Documentação regular")+' · Patente '+l195Pol().patente+'</p><div class="l195-bl-actions">'+[["documento","Conferir documentos"],["multar","Multar"],["prender","Prender"],["apreender","Apreender"],["ameacar","Ameaçar"],["deixar","Liberar veículo"],["matar","Ação extrema"]].map(([k,n])=>'<button data-act="'+k+'" class="'+(k==="deixar"?"good":k==="matar"?"danger":"")+'">'+n+'</button>').join("")+'</div></section>';
 menu.addEventListener("click",e=>{e.stopPropagation();const k=e.target.closest("[data-act]")?.dataset.act;if(k==="close"||e.target===menu)return l195BlitzCloseMenu();if(k)l195BlitzAction(q,k)});
 document.body.appendChild(menu);L195_BL.menu=menu;
}
function l195BlitzUI(){
 const b=L195_BL.run, duty=l195Duty();
 if(!duty){L195_BL.ui?.remove();L195_BL.ui=null;return}
 if(!L195_BL.ui){
  const el=document.createElement("div");el.className="l195-bl-panel";
  el.innerHTML='<b data-bl-title></b><small data-bl-status></small><div><button data-bl="start">Fazer Blitz aqui</button><button data-bl="approach">Abordar próximo</button><button data-bl="end">Encerrar</button></div>';
  el.addEventListener("click",e=>{e.stopPropagation();const k=e.target.closest("[data-bl]")?.dataset.bl;if(k==="start")l195BlitzStart();if(k==="approach")l195BlitzMenu();if(k==="end")l195BlitzEnd();l195BlitzUI()});
  document.body.appendChild(el);L195_BL.ui=el;
 }
 const el=L195_BL.ui,q=l195BlitzHead(b),ready=l195Ready(q);
 const title=el.querySelector?.("[data-bl-title]"),status=el.querySelector?.("[data-bl-status]");
 if(!title||!status)return;
 const hint=l195StartHint();
 title.textContent=b?"🚨 Blitz ativa · "+l195Direction(b):"🚔 Ronda policial";
 const dist=b&&L141.pl?Math.round(Math.hypot(b.x-L141.pl.x,b.y-L141.pl.y)):0;
 status.textContent=b?b.queue.size+" na fila · "+b.done+" abordados · "+dist+" m da marcação"+(l144St().drv?" · Saia da viatura para abordar":""):(hint||"Posicione-se onde deseja montar a Blitz.");
 const start=el.querySelector('[data-bl="start"]'),approach=el.querySelector('[data-bl="approach"]'),end=el.querySelector('[data-bl="end"]');
 start.hidden=!!b;start.disabled=!!hint;approach.hidden=!b;approach.disabled=!ready;end.hidden=!b;
}

(function(){
 const old=L141.hookO;L141.hookO=function(c,O,vis,t){if(old)old.apply(this,arguments);const b=L195_BL.run;if(!b||!vis(b.x-100,b.y-100,200,200))return;
 O.push({y:b.y,f:()=>{c.save();c.translate(b.x,b.y);if(!b.hz)c.rotate(Math.PI/2);if(b.dir<0)c.rotate(Math.PI);c.strokeStyle="#ffcf43";c.lineWidth=6;c.setLineDash([12,6]);c.beginPath();c.moveTo(37,-65);c.lineTo(37,65);c.stroke();c.setLineDash([]);for(const y of [-70,70]){c.fillStyle="#ff8b21";c.beginPath();c.moveTo(37,y-13);c.lineTo(25,y+12);c.lineTo(49,y+12);c.fill()}c.restore();c.save();c.font="bold 16px system-ui";c.textAlign="center";c.fillStyle="#ffdf6d";c.fillText("🚨 BLITZ "+l195Direction(b),b.x,b.y-85);c.restore()}})
 };
 if(typeof l141Mini==="function"){const oldMini=l141Mini;l141Mini=function(cv,big){const r=oldMini.apply(this,arguments),b=L195_BL.run;if(!b||!cv||!l195City(L141.pl))return r;try{const c=cv.getContext("2d"),m=l141MiniMap(cv);c.save();c.fillStyle="#ffcc36";c.strokeStyle="#101723";c.lineWidth=1.5;c.beginPath();c.arc(m.ox+b.x*m.s,m.oy+b.y*m.s,4,0,Math.PI*2);c.fill();c.stroke();c.restore()}catch(e){}return r}}
 const oldStep=l141Step;l141Step=function(dt){l195SyncRun();
  const r=oldStep.apply(this,arguments);l195SyncRun();const a=L195_BL.run;
  if(a){for(const [c] of a.queue){const d=(a.p-c.p)*c.dir;if(c.off||!L141.cars.includes(c)||d<-2||d>900)a.queue.delete(c)}}
  return r;
 };
 // Sincronização de NPCs do anfitrião: a faixa sob abordagem usa simulação local.
 const oldWorld=l149WorldStep;l149WorldStep=function(){const b=L195_BL.run;if(!b)return oldWorld.apply(this,arguments);const local=L141.cars.filter(c=>l195Same(c,b)).map(c=>[c,c.p,c.cv]);const r=oldWorld.apply(this,arguments);for(const [c,p,cv] of local){c.p=p;c.cv=cv}return r};
 const oldApply=l167Apply;l167Apply=function(){const b=L195_BL.run;if(!b)return oldApply.apply(this,arguments);const local=L141.cars.filter(c=>l195Same(c,b)).map(c=>[c,c.x,c.y]);const r=oldApply.apply(this,arguments);for(const [c,x,y] of local){c.x=x;c.y=y;c.l167off=c.off?1:0}return r};
 const close=l141Close;l141Close=function(){l195BlitzEnd(true);L195_BL.ui?.remove();L195_BL.ui=null;return close.apply(this,arguments)};
 document.addEventListener("keydown",e=>{if(e.key==="Escape"&&L195_BL.menu){e.preventDefault();e.stopImmediatePropagation();l195BlitzCloseMenu()}},true);
 setInterval(()=>{try{const p=l195Pol();if(!L195_BL.run&&p.blitz)p.blitz=null;l195SyncRun();l195BlitzUI()}catch(e){console.error("Blitz UI",e)}},300);
 const st=document.createElement("style");st.textContent='.l195-bl-panel{position:fixed;top:72px;left:50%;transform:translateX(-50%);z-index:1000000;max-width:min(92vw,400px);background:#101e2c;color:#f2f6fa;border:1px solid #51728b;border-radius:14px;padding:12px 16px;box-shadow:0 8px 25px #0009;display:grid;gap:7px;min-width:200px;text-align:center}.l195-bl-panel [hidden]{display:none!important}.l195-bl-panel small{color:#a9c0d0}.l195-bl-panel button,.l195-bl-modal button{border:1px solid #536b80;border-radius:9px;padding:10px 13px;background:#243a50;color:#fff;font-weight:700;cursor:pointer}.l195-bl-panel button+button{margin-left:6px}.l195-bl-panel button:disabled{opacity:.45;cursor:not-allowed}.l195-bl-modal{position:fixed;inset:0;z-index:1000001;background:#0009;display:grid;place-items:center;padding:16px}.l195-bl-modal section{width:min(420px,100%);background:#12202f;color:#fff;border:1px solid #65829a;border-radius:16px;padding:18px;box-shadow:0 16px 48px #0009}.l195-bl-modal header{display:flex;align-items:center;justify-content:space-between;gap:12px}.l195-bl-modal p{color:#b9cbd9}.l195-bl-actions{display:grid;grid-template-columns:1fr 1fr;gap:8px}.l195-bl-actions .good{background:#1c6550}.l195-bl-actions .danger{background:#64313b}';document.head.appendChild(st);
 try{L81_LOG.unshift(["Lote 195","21/12/2026","Blitz policial — tráfego real","Abordagem de veículos em circulação, fila física, liberação individual, menu único e documentos sem recompensas repetidas."])}catch(e){}
})();

