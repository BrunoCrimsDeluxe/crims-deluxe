/* Lote 244 — Paciência: o navegador desenha e envia intenção de jogada; nunca envia cartas ou prêmio. */
const L244P={key:"",hand:null,loaded:false,busy:false,legacy:false,legacyCost:0,error:"",offset:0,serial:0,again:false};
function l244PKey(){const s=l43Sess();return s?s.uid+":"+CD3_SLOT:""}
function l244PContext(){const key=l244PKey();if(L244P.key!==key){L244P.key=key;L244P.hand=null;L244P.loaded=false;L244P.legacy=false;L244P.error="";L244P.busy=false;L244P.again=false;L244P.serial++}return key}
function l244PShow(){if(L118.g==="pac"&&l118Body()){pacRender();try{l118Sal()}catch(e){}}}
function l244PSet(q){if(!q||!Object.prototype.hasOwnProperty.call(q,"hand"))throw Error("Resposta da Paciência inválida.");L244P.hand=q.hand||null;L244P.loaded=true;L244P.error="";if(q.server_time)L244P.offset=Number(q.server_time)-Date.now();if("legacy" in q){L244P.legacy=!!q.legacy;L244P.legacyCost=Number(q.legacy_cost)||0}if(L244P.hand)L244P.again=false}
async function l244PLoad(){
 const key=l244PContext();if(!key||L244P.busy)return;
 const seq=++L244P.serial;L244P.busy=true;
 try{const s=await l43Tok();if(!s||l244PKey()!==key)return;
  const q=await l43Fetch("/rest/v1/rpc/pacience_state",{m:"POST",tok:s.at,timeoutMs:12000,b:{p_slot:+CD3_SLOT}});
  if(l244PKey()===key&&seq===L244P.serial)l244PSet(q);
 }catch(e){if(l244PKey()===key&&seq===L244P.serial){L244P.error="Não foi possível consultar a mesa. Atualize e tente novamente.";L244P.loaded=false}}
 finally{if(l244PKey()===key&&seq===L244P.serial){L244P.busy=false;l244PShow()}}
}
async function l244PMove(move){
 const key=l244PContext(),h=L244P.hand;if(!key||!L244P.loaded||L244P.busy||!h||h.done)return false;
 L244P.busy=true;const serial=++L244P.serial;let retry=false;
 try{const s=await l43Tok();if(l244PKey()!==key)return false;
  const body={p_slot:+CD3_SLOT,p_hand:h.id,p_seq:h.seq,p_move:move};
  let q;
  try{q=await l43Fetch("/rest/v1/rpc/pacience_move",{m:"POST",tok:s.at,timeoutMs:12000,b:body})}
  catch(e){if(!e.net&&Number(e.st)<500&&/L244_MOVE/.test(String(e.message))){toast("Jogada inválida: confira a ordem e a cor das cartas.");return false}throw e}
  if(l244PKey()!==key||serial!==L244P.serial)return false;
  l244PSet(q);if(q.stale)toast("Mesa atualizada após uma jogada em outro aparelho.");return !q.stale;
 }catch(e){if(l244PKey()===key){retry=true;toast("Conferindo o estado oficial da mesa. Não repita a jogada.")}return false}
 finally{if(l244PKey()===key&&serial===L244P.serial){L244P.busy=false;if(retry){L244P.loaded=false;l244PLoad()}else l244PShow()}}
}
async function l244PMoney(action,amount=null,item=null){
 const key=l244PContext();if(!key||L244P.busy)return null;
 L244P.busy=true;const seq=++L244P.serial;
 try{const out=await l243Run(action,amount,item);
  if(l244PKey()!==key||seq!==L244P.serial)return null;
  if(out&&out.hand){l244PSet({hand:out.hand,legacy:false});L244P.again=false}
  if(out&&out.legacy){L244P.legacy=false;L244P.hand=null;L244P.again=true;toast("Aposta antiga devolvida pelo servidor: "+M(Number(out.refund)||0))}
  if(out&&action==="l244_pac_end")log("🂡 Paciência: "+M(Number(out.money)||0)+" confirmado pelas jogadas do servidor.");
  return out;
 }finally{if(l244PKey()===key&&seq===L244P.serial){L244P.busy=false;L244P.loaded=false;l244PLoad()}}
}
{const old=pacG;pacG=function(){if(!l243OnlineLocal())return old.apply(this,arguments);l244PContext();return L244P.again?null:L244P.hand}}
function l243OnlineLocal(){return !!l43Sess()}
{const old=l238PacWait;l238PacWait=function(P){if(P?.l244)return Math.max(0,Math.ceil((Number(P.started)+60000-Date.now()-L244P.offset)/1000));return old.apply(this,arguments)}}
{const old=pacDrop;pacDrop=function(src,a,r,dk,di){
 if(!l243OnlineLocal())return old.apply(this,arguments);
 const P=pacG();if(!P||!P.l244||P.done||L244P.busy||!L244P.loaded)return false;
 if(!["w","f","t"].includes(src)||!["f","t"].includes(dk))return false;
 l244PMove([src,Number(a)||0,Number(r)||0,dk,Number(di)||0].join("|"));return true
}}
{const old=pacStock;pacStock=function(){
 if(!l243OnlineLocal())return old.apply(this,arguments);
 const P=pacG();if(!P||P.done||L244P.busy||!L244P.loaded)return;
 if(P.stock.length)return l244PMove("stock");
 if(P.waste.length){const cost=Math.max(1,Math.round(P.bet*.10*P.pass*100)/100);if(S.money<cost)return toast("Saldo insuficiente para rodar o monte.");
  return l118Ask("Rodar o monte por "+M(cost)+"? O servidor confirma a cobrança.","Rodar",()=>l244PMoney("l244_pac_recycle",null,P.id))}
}}
{const old=pacAuto;pacAuto=async function(){
 if(!l243OnlineLocal())return old.apply(this,arguments);
 const key=l244PKey();
 for(let i=0;i<52;i++){
  const P=pacG();if(!P||P.done||!P.auto||L244P.busy||L118.g!=="pac"||key!==l244PKey())break;
  let best=null;P.tab.forEach((col,ci)=>{const t=col[col.length-1];if(t&&t.u&&pacFndOK(P,t.c)&&(!best||pacR(t.c)<pacR(best[2])))best=[ci,col.length-1,t.c]});
  if(!best)break;
  if(!await l244PMove(["t",best[0],best[1],"f",pacSu(best[2])].join("|")))break;
 }
 const P=pacG();if(P&&!P.done&&pacCount(P)===52&&l238PacWait(P)===0)pacEnd(true);
}}
{const old=pacEnd;pacEnd=function(){
 if(!l243OnlineLocal())return old.apply(this,arguments);
 const P=pacG();if(!P||P.done||!L244P.loaded||L244P.busy)return;
 if(l238PacWait(P)>0)return toast("Aguarde o tempo mínimo do servidor.");
 return l244PMoney("l244_pac_end",null,P.id)
}}
{const old=pacRules;pacRules=function(){
 if(!l243OnlineLocal())return old.apply(this,arguments);
 const md=pacMd();
 return '<p><b>Baralho oficial do servidor.</b> O prêmio depende exclusivamente das jogadas legais confirmadas. Aposta de R$ 100 a R$ 10.000; até 2× o custo em uma mesa completa, respeitando o limite diário.</p><div class="pac-mds">'+[1,3].map(k=>'<button class="'+(k===md?'y':'s2')+'" data-k="md" data-p="'+k+'">'+PAC_MODE[k].n+'<small>'+PAC_MODE[k].tx+' por carta antes do teto</small></button>').join('')+'</div><p>Arraste ou toque nas cartas. O monte fechado e as cartas viradas não saem do servidor. Você pode voltar à mesma mesa depois de sair.</p>'
}}
{const old=pacRender;pacRender=function(){
 if(!l243OnlineLocal())return old.apply(this,arguments);
 l244PContext();const b=l118Body();if(!b)return;
 if(!L244P.loaded){b.innerHTML='<div class="card" style="margin:auto;max-width:520px"><h2>🂡 Mesa online</h2><p>'+esc(L244P.error||"Buscando a mesa oficial...")+'</p><button class="s2" data-k="l244refresh" '+(L244P.busy?'disabled':'')+'>Atualizar</button></div>';return}
 if(L244P.legacy){b.innerHTML='<div class="card" style="margin:auto;max-width:520px"><h2>🂡 Mesa anterior à migração</h2><p>Devolução exata dos custos registrados: '+M(L244P.legacyCost)+'.</p><button class="y" data-k="l244refund" '+(L244P.busy?'disabled':'')+'>Recuperar aposta e começar nova mesa</button></div>';return}
 old.apply(this,arguments);
 const P=pacG();if(!P){
  if(l15Bet()>10000)S.cb=10000;
  const chips=b.querySelector(".l118-chips");if(chips)chips.innerHTML=[100,500,1000,5000,10000].map(v=>'<button class="l118-chip'+(l15Bet()===v?' on':'')+'" data-k="cb" data-p="'+v+'">'+M(v)+'</button>').join("");
  const go=b.querySelector('[data-k="go"]');if(go){go.textContent="▶ Começar · aposta "+M(l15Bet());go.disabled=S.money<l15Bet()}
 }
 if(P&&!P.done){
  const end=b.querySelector('[data-k="end"]');if(end){end.textContent=l238PacWait(P)>0?'Aguarde '+l238PacWait(P)+' s':'Encerrar · até '+M(l238PacPrize(P));end.disabled=L244P.busy||l238PacWait(P)>0}
  const div=b.querySelector('.pac-msg');if(div)div.textContent=L244P.busy?'Confirmando jogada…':'Cartas e jogadas conferidas pelo servidor.';
  const act=b.querySelector('.pac-act');if(act&&!act.querySelector('[data-k="l244abort"]'))act.insertAdjacentHTML('beforeend','<button class="s2" data-k="l244refresh">Sincronizar mesa</button><button class="s2" data-k="l244abort">Abandonar</button>');
 }
}}
{const G=L118_G.pac,old=G.click;
 G.render=function(){pacRender();if(l243OnlineLocal()&&!L244P.loaded&&!L244P.busy&&!L244P.error)l244PLoad()};
 G.click=function(k,p){
  if(!l243OnlineLocal())return old.apply(this,arguments);
  l244PContext();
  if(k==="l244refresh")return l244PLoad();
  if(L244P.busy)return;
  if(k==="l244refund"&&L244P.legacy)return l244PMoney("l244_pac_legacy_refund");
  if(!L244P.loaded||L244P.legacy)return;
  if(k==="md"){l118S().pacMd=+p===3?3:1;return pacRender()}
  if(k==="go"){if(pacG()&&!pacG().done)return pacRender();const bet=Math.min(10000,l15Bet());if(bet<100||S.money<bet)return toast("Saldo ou aposta inválidos.");return l244PMoney("l244_pac_start",bet,String(pacMd()))}
  if(k==="again"){L244P.again=true;return pacRender()}
  const P=pacG();if(!P||P.done)return;
  if(k==="stk")return pacStock();
  if(k==="auto")return pacAuto();
  if(k==="w")return pacTap("w");
  if(k==="f")return pacTap("f",+p);
  if(k==="t"){const [a,r]=String(p).split("|").map(Number);return pacTap("t",a,r)}
  if(k==="end"){if(l238PacWait(P)>0)return toast("Aguarde o tempo mínimo.");return l118Ask("Encerrar esta mesa? O servidor calcula até "+M(l238PacPrize(P))+" pelas fundações oficiais.","Encerrar",()=>pacEnd(false))}
  if(k==="abort"||k==="l244abort")return l118Ask("Abandonar a mesa sem premiação?","Abandonar",()=>l244PMoney("l244_pac_abort",null,P.id));
 };
 const leave=G.leave;G.leave=function(){if(!l243OnlineLocal())return leave?leave.apply(this,arguments):true;return true};
}
{const old=l118Open;l118Open=function(g){if(g==="pac"&&l243OnlineLocal()){l244PContext();L244P.error="";L244P.loaded=false;L244P.again=false}return old.apply(this,arguments)}}
try{L81_LOG.unshift(["Lote 244","30/12/2026","Paciência autoritativa","Baralho privado, sequência de jogadas validada, retomada de mesa e prêmio calculado somente pelas fundações no servidor."])}catch(e){}
{const old=l238Run;l238Run=function(action,amount,item,quiet){if(action==="l238_ach"&&["cr1","cr25","job50"].includes(item))action="l244_ach";return old.call(this,action,amount,item,quiet)}}
Object.assign(L243_LABELS,{l244_pac_start:"Paciência: aposta",l244_pac_recycle:"Paciência: nova volta",l244_pac_end:"Paciência: prêmio verificado",l244_pac_abort:"Paciência: abandono",l244_pac_legacy_refund:"Paciência: devolução de mesa antiga",l244_ach:"Conquista comprovada"});
{const old=l232Why;l232Why=function(e){const m=String(e?.message||e||"");if(/L244_UPGRADE/.test(m))return "Atualize a página para usar a Paciência validada no servidor.";if(/L244_HAND_OPEN/.test(m))return "Já existe uma mesa ativa. Sincronize para retomá-la.";if(/L244_LEGACY/.test(m))return "Recupere primeiro a aposta da mesa antiga.";if(/L244_HAND/.test(m))return "Mesa não encontrada ou encerrada. Atualize a mesa.";if(/L244_RECYCLE/.test(m))return "O monte ainda não pode ser recolocado.";return old.apply(this,arguments)}}
{const old=l238PacHud;l238PacHud=function(){const P=pacG();if(!P?.l244)return old.apply(this,arguments);if(P.done||L118.g!=="pac")return;const b=l118Body(),end=b?.querySelector('[data-k="end"]'),wait=l238PacWait(P);if(end){end.textContent=wait>0?"Aguarde "+wait+" s":"Encerrar · até "+M(l238PacPrize(P));end.disabled=wait>0||L244P.busy||!L244P.loaded}}}
