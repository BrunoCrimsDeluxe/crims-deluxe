/* ===== Lote 246 · economia híbrida controlada =====
 * Animações e resultados locais não alteram saldos. Somente RPCs postam reais.
 * Origem local = comprovação parcial (não é anticheat integral de minigame).
 */
const L246={key:"",queue:[],batch:null,busy:false,last:0,stats:null,statsAt:0,statsBusy:false,poolBusy:false};
const L246_TAGS=new Set(["mapa__l200Delivery","mapa__l195BlitzAction","mapa__l200Capture","mapa__l142Faint","mapa__l144Busted","mapa__l142Win","mapa__l144MWin","mapa__l145CopDown","mapa__l147RetStep","rpg__rpgVictory","rpg__l22Reward","rpg__dunDoor","basquete__l190BbEnd"]);
function l246Key(){const u=l43Sess()?.uid;return u?"cd3_l246_"+u+"_"+CD3_SLOT:""}
function l246Context(){
 const k=l246Key();if(k===L246.key)return k;
 L246.key=k;L246.queue=[];L246.batch=null;L246.stats=null;L246.statsAt=0;
 if(k)try{const p=JSON.parse(localStorage.getItem(k)||"{}");L246.queue=Array.isArray(p.queue)?p.queue.slice(0,64):[];L246.batch=p.batch&&typeof p.batch.id==="string"&&Array.isArray(p.batch.entries)?p.batch:null}catch(e){}
 return k
}
function l246Persist(k){if(k&&k===L246.key)try{localStorage.setItem(k,JSON.stringify({queue:L246.queue,batch:L246.batch}))}catch(e){console.warn("Fila monetária local indisponível")}}
function l246Queue(tag,delta){
 const k=l246Context();if(!k||!L246_TAGS.has(tag)||!Number.isFinite(delta)||!delta)return false;
 delta=Math.round(Math.max(-1e8,Math.min(1e8,delta))*100)/100;if(!delta)return false;
 // Combine multiple rewards from a single local result, before the next flush.
 const last=L246.queue[L246.queue.length-1];
 if(last&&last[0]===tag&&Math.sign(last[1])===Math.sign(delta))last[1]=Math.round(Math.max(-1e8,Math.min(1e8,last[1]+delta))*100)/100;
 else if(L246.queue.length<64)L246.queue.push([tag,delta]);
 else {toast("Fila econômica cheia. Aguarde a conexão.");return false}
 l246Persist(k);return true
}
// Intercept ONLY the explicitly listed local monetary sites. Other wallet writes
// still pass through the strict L245 rollback and receipt guard.
{const old=l227T;l227T=function(tag,x){
 if(!l245Online()||x!==S||!L246_TAGS.has(tag)||L224_SUSPEND)return old.apply(this,arguments);
 return new Proxy(x,{set(t,k,v){
  if(k!=="money")return Reflect.set(t,k,v);
  const d=Number(v)-Number(t.money);if(d)l246Queue(tag,d);
  return true;
 }});
}}
async function l246Flush(){
 const k=l246Context(),sess=l43Sess();if(!k||!sess||L246.busy||L243.busy||L43.busy||L232.busy||L238.busy||L43.paused)return;
 if(Date.now()-L246.last<5500||!L246.batch&&!L246.queue.length)return;
 const pend=l243Pending(sess.uid,+CD3_SLOT);
 if(pend){if(L246.batch?.id===pend.p_request){L246.batch=null;l246Persist(k)}return}
 if(!L246.batch){L246.batch={id:l231Uuid(),entries:L246.queue.splice(0,16)};l246Persist(k)}
 const b=L246.batch;L246.busy=true;L246.last=Date.now();
 try{
  const o=await l243Run("l246_hybrid",null,JSON.stringify(b.entries),b.id);
  if(k!==l246Context()||L246.batch?.id!==b.id)return;
  // Unknown response is owned by the existing durable recovery protocol.
  const pending=l243Pending(sess.uid,+CD3_SLOT);
  L246.batch=null;l246Persist(k);
  if(o){L246.stats={...(L246.stats||{}),cap:o.daily_cap,used:o.daily_used};L246.statsAt=Date.now();
    if(o.money)toast("💰 Resultado local confirmado dentro dos limites: "+M(Number(o.money)));
    if(o.entries?.some(x=>Number(x.requested)!==Number(x.paid)))toast("🛡️ Recompensa ou multa ajustada ao limite do servidor.");
  }else if(!pending)toast("Não foi possível confirmar este lote de resultados locais. Nenhum ganho foi lançado.");
 }finally{L246.busy=false}
}
setInterval(()=>{l246Flush().catch(e=>console.warn("L246 fila",e))},5500);
async function l246Stats(force=false){
 const k=l246Context();if(!k||L246.statsBusy||!force&&L246.statsAt&&Date.now()-L246.statsAt<60000)return L246.stats;
 L246.statsBusy=true;L246.statsAt=Date.now();
 try{const s=await l43Tok();if(!s||k!==l246Key())return null;
  const q=await l43Fetch("/rest/v1/rpc/economy_hybrid_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:8000});
  if(k===l246Key()){L246.stats=q;return q}
 }catch(e){return null}finally{L246.statsBusy=false}
}
async function l246Service(k){
 const o=await l243Run("l246_service",null,k);if(o){toast("✅ Serviço confirmado · "+M(Number(o.cost)));try{R(1)}catch(e){}}
 return o
}
l245Bind("hsEat",async k=>{const x=FRIDGE.find(z=>z[0]===k);if(!x)return;return l246Service("fridge:"+k)});
l245Bind("hsBuy",async i=>{i=Number(i);const h=HS[i];if(i>=4)return toast("Moradia VIP: compra em CCoin permanece bloqueada até registro oficial.");if(!h||L16().casa.own>=i)return toast("Você já possui esta moradia ou uma melhor.");
 const owner=S;if(!await uiConfirm("Comprar "+h[1]+" por "+M(h[2])+"? Compra confirmada pelo servidor, sem crédito de troca não registrado." )||owner!==S)return;
 const o=await l246Service("house:buy:"+i);if(o)try{l48SyncCasa()}catch(e){}return o});
l245Bind("hsRef",async()=>{const o=await l246Service("house:ref");if(o)try{l48SyncCasa()}catch(e){}return o});
// In the restaurant the catalog prices are fixed online. Each order is paid
// before its effects, so a forged tab or unpaid bill cannot grant free services.
{const old=l24RestPrice;l24RestPrice=function(r,base){return l245Online()?Number(base):old.apply(this,arguments)}}
{const old=l24RestGen;l24RestGen=function(){const result=old.apply(this,arguments);if(l245Online())for(const r of L24().rest.list||[]){r.tk=75;r.mul=1}return result}}
l245Bind("l24RestEnter",async i=>{
 i=Number(i);const owner=S,R_=L24().rest;l24RestGen();const r=R_.list[i];if(!r||R_.at>=0)return;
 if(S.jail>0||S.hosp>0)return toast("Você não pode sair agora.");
 const o=await l246Service("rest:entry");if(!o||owner!==S)return;
 const q=L24().rest;q.at=i;q.bill=[];q.tab="comida";q.t0=Date.now();q.msg="Entrada paga. Pedidos são cobrados na hora.";log("🍽️ Entrou na "+r.n);save();R(1);
});
l245Bind("l24RestBuy",async p=>{
 const owner=S,r=l24RestCur();if(!r)return;
 const [tab,j0]=String(p).split("|"),j=Number(j0),it=(l24RestItems(r,tab)||[])[j];if(!it)return;
 const o=await l246Service("rest:"+(tab==="comida"?r.k:"all")+":"+tab+":"+j);if(!o||owner!==S)return;
 const q=L24().rest;if(q.at>=0){q.msg=it[1]+" "+it[0]+" · "+M(Number(o.cost))+" pago.";q.log.unshift("Dia "+S.day+": "+r.n+" · "+it[0]+" · "+M(Number(o.cost))+" pago");q.log=q.log.slice(0,6);save();R(1)}
});
l245Bind("l24RestPay",()=>toast("Os novos pedidos são pagos na hora. Não há cobrança adicional."));
l245Bind("l24RestLeave",async()=>{const q=L24().rest;if(q.bill?.length){if(!await uiConfirm("A comanda anterior à atualização será arquivada sem nova cobrança. Sair?"))return;q.legacyBill=(q.legacyBill||[]).concat(q.bill).slice(-40)}q.bill=[];q.at=-1;q.msg="";save();R(1)});
{const old=l147Buy;l147Buy=async function(i){
 if(!l245Online())return old.apply(this,arguments);
 const owner=S,f=L147_FOOD[+i];if(!f)return;
 const o=await l246Service("kiosk:"+Number(i));if(!o||owner!==S)return;
 if(!L141.on)return;
 const st=l144St();if(st.gf&&L146.g&&!L146.g.hid&&f[3]>0){st.gf.hp=Math.min(st.gf.mx,st.gf.hp+f[3]);L146.g.say="Obrigada!";L146.g.sayT=3}
 if(f[4]==="boost")L147.boost=60;if(f[4]==="smoke")L147.smoke=4;
 l141Msg(f[0]+" "+f[1]+" · pagamento confirmado",1600);try{save();l147Food()}catch(e){}
}}
function l246PoolLocal(id,bet){
 l208Local().game={on:true,bet,state:l208Rack(),res:"",l246Id:id,l246At:Date.now()};
 L208UI.st=l208Solo().state;L208UI.anim=null;L208UI.angle=0;L208UI.sx=L208UI.sy=0;L208UI.aiAt=0;save();l208Hud(true);
}
{const old=l208New;l208New=async function(){
 if(!l245Online())return old.apply(this,arguments);
 if(L246.poolBusy||l208Solo()?.on)return;
 const owner=S,bet=l15Bet();if(!Number.isFinite(bet)||bet<100||bet>10000||Math.round(bet*100)!==bet*100)return toast("Aposta solo online: R$ 100 a R$ 10.000.");
 L246.poolBusy=true;
 try{
  const q=await l246Stats(true);if(!q||owner!==S)return toast("Não foi possível consultar a partida registrada.");
  if(q.pool){
   const g=l208Solo();if(g?.l246Id===q.pool.id&&!g.on&&g.res){toast("Confirme o resultado da partida anterior antes de começar outra.");return;}
   if(!await uiConfirm("Existe uma aposta registrada. Retomar a partida sem nova cobrança?")||owner!==S)return;
   l246PoolLocal(q.pool.id,Number(q.pool.bet));return;
  }
  const o=await l243Run("l246_pool_start",bet);if(o&&owner===S){l246PoolLocal(o.id,Number(o.bet));L246.statsAt=0}
 }finally{L246.poolBusy=false}
}}
async function l246PoolFinish(g){
 if(!g?.l246Id||L246.poolBusy||g.l246Paid||!l245Online())return;
 const owner=S;const key=l246Key();L246.poolBusy=true;
 try{
  const wait=Math.max(0,15500-(Date.now()-Number(g.l246At||0)));
  if(g.res==="win"&&wait)await new Promise(r=>setTimeout(r,wait));
  if(owner!==S||key!==l246Key()||l208Solo()!==g)return;
  // Retain the finished match if another operation is busy; player may retry.
  if(L243.busy||L43.busy||L232.busy||L238.busy||L43.paused)return;
  const q=await l246Stats(true);if(!q||owner!==S||l208Solo()!==g)return;
  if(q.pool?.id!==g.l246Id){g.l246Paid=true;save();toast("🎱 Partida já encerrada no servidor. Consulte o extrato.");return}
  const o=await l243Run("l246_pool_end",null,g.l246Id+"|"+(g.res==="win"?"win":"lose"));
  if(o&&owner===S&&l208Solo()===g){g.l246Paid=true;g.l246Prize=Number(o.money)||0;save();toast("🎱 Sinuca: "+(o.win?"prêmio confirmado "+M(g.l246Prize):"partida encerrada"));l208Hud(true)}
 }finally{L246.poolBusy=false}
}
{const old=l208Settle;l208Settle=function(g){
 if(!l245Online())return old.apply(this,arguments);
 if(!g||!g.on||g.state.winner===null)return;
 g.on=false;g.res=g.state.winner===0?"win":"lose";
 try{l22CampRes("sin",g.res,0)}catch(e){}
 if(g.l246Id){toast("🎱 Resultado da sinuca aguardando confirmação.");void l246PoolFinish(g)}
 else toast("🎱 Partida anterior encerrada sem nova aposta ou prêmio.");
}}
setInterval(()=>{if(l245Online()){const g=l208Solo();if(g?.l246Id&&!g.on&&g.res&&!g.l246Paid&&!L246.poolBusy&&!L43.paused){void l246PoolFinish(g)}}},30000);
{const old=l232Why;l232Why=function(e){
 const s=String(e?.message||e);if(/L246_POOL_OPEN/.test(s))return "Já há uma partida de sinuca registrada.";
 if(/L246_POOL_CLOSED/.test(s))return "A partida já foi encerrada no servidor.";
 if(/L246_UNAVAILABLE/.test(s))return "Serviço indisponível neste momento.";
 if(/L246_COOLDOWN/.test(s))return "Aguarde alguns segundos antes de repetir.";
 return old.apply(this,arguments);
}}
{const old=l245Panel;l245Panel=function(section){
 const h=old.apply(this,arguments);return l245Online()?h.replace("Ações locais no mapa não pagam.","Resultados locais do mapa passam por limites e são comprovados parcialmente.").replace("Nenhum pagamento ou despesa local é autorizado.","Serviços oficiais e recompensas locais limitadas são lançados pelo servidor.").replace("As operações sem comprovação permanecem bloqueadas.","Operações sem regra segura permanecem bloqueadas."):h;
}}
A.l246Refresh=async()=>{await l246Stats(true);R(1)};
function l246Card(){
 if(!l245Online())return "";
 l246Context();if(!L246.statsBusy&&Date.now()-L246.statsAt>60000)l246Stats().then(()=>{if(V==="sys"||V==="bco")R(1)});
 const q=L246.stats;
 return C("🛡️ Economia híbrida",'<p>Saldo, banco, CCoin e patrimônio financeiro continuam sob controle do servidor. Resultados locais permitidos têm comprovação parcial e teto por conta (dia UTC).</p>'+(q?'<p>Recompensas locais: <b>'+M(Number(q.used||0))+' / '+M(Number(q.cap||0))+'</b></p>':'<p>Consulte o limite diário.</p>')+'<p>Fila local: '+(L246.queue.length+(L246.batch?.entries?.length||0))+' lançamento(s) aguardando confirmação.</p>'+B("Atualizar limites","l246Refresh","","s2"));
}
for(const k of ["sys","bco"]){const old=VW[k];if(typeof old==="function")VW[k]=function(){return l246Card()+old.apply(this,arguments)}}
try{L243_LABELS.l246_service="Serviço com preço oficial";L243_LABELS.l246_hybrid="Recompensa local limitada";L243_LABELS.l246_pool_start="Sinuca: ingresso";L243_LABELS.l246_pool_end="Sinuca: liquidação parcial"}catch(e){}
try{L81_LOG.unshift(["Lote 246","30/12/2026","Economia híbrida","Serviços com preços oficiais, recompensas locais limitadas, sinuca solo com entrada registrada e teto diário por conta. Banco, CCoin e saldo continuam protegidos."])}catch(e){}

{const old=l24RestInside;l24RestInside=function(r){
 if(!l245Online())return old.apply(this,arguments);
 const q=L24().rest,tab=q.tab||"comida",items=l24RestItems(r,tab)||[];
 return C("🍽️ "+esc(r.n),l24RestScene(r)+'<p>'+esc(q.msg||"Escolha um item. O servidor cobra o pedido na hora.")+'</p>'+B("Sair","l24RestLeave","","s2")
  +'<div class="l7-row">'+["comida","bebida","cigarro"].map(t=>B(t,"l24RestTab",t,t===tab?"y":"s2")).join("")+'</div>'
  +items.map((it,j)=>'<div class="it"><div><b>'+it[1]+' '+esc(it[0])+'</b><br><small>'+esc(fxText(it[3]))+'</small></div>'+B(M(it[2]),"l24RestBuy",tab+"|"+j,"y",S.money<it[2])+'</div>').join("")
  +'<p class="rpg-hint">Preços fixos, pedidos pagos imediatamente. Nenhuma cobrança adicional no caixa.</p>');
}}
{const old=l24RestList;l24RestList=function(){
 if(!l245Online())return old.apply(this,arguments);l24RestGen();const q=L24().rest;
 return C("🍽️ Restaurantes da cidade",'<p>Entrada R$ 75. Escolha um restaurante; os preços dos pedidos são fixos.</p>'+q.list.map((r,i)=>'<div class="it"><div><b>'+esc(r.n)+'</b><br><small>'+esc(BAI[r.b][2])+'</small></div>'+B("Entrar · R$ 75","l24RestEnter",i,"g",S.money<75)+'</div>').join(""));
}}
