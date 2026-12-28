/* ===== Lote 233 · economia produtiva validada ===== */
var L233={uid:null,q:null,stamp:0,loading:false,error:"",active:false};
const L233_VIEWS=["neg","brw","job","cas","sys"];
function l233Enabled(){return L233.q?.enabled===true&&!L233.q?.no_save&&L233.uid===l43Sess()?.uid}
function l233Now(){const n=Date.parse(L233.q?.server_time||"");return Number.isFinite(n)?n+Math.max(0,Date.now()-L233.stamp):Date.now()}
function l233Price(c,a){const lv=Number(a?.level)||0;return c.kind==="biz"?Math.floor(c.base_price*.65*Math.pow(1.7,lv)):Math.round(c.base_price*.6*Math.pow(1.45,lv))}
function l233Assets(){return L233.q?.assets||{}}
function l233Catalog(kind){return (L233.q?.catalog||[]).filter(c=>c.kind===kind)}
function l233Due(){return Object.values(l233Assets()).reduce((a,b)=>a+Number(b.due||0),0)}
function l233Ready(t){return Date.parse(t)<=l233Now()}
function l233Availability(){return L233.error?esc(L233.error):L233.q?.no_save?"Faça o primeiro salvamento em Sistema.":l233Enabled()?"Servidor ativo.":L233.q?"Pagamentos ainda em manutenção.":"Consultando o servidor…"}
async function l233Refresh(force=false){
 const s0=l43Sess();if(!s0){L233.uid=null;L233.q=null;return null}
 if(L233.uid!==s0.uid){L233.uid=s0.uid;L233.q=null;L233.error="";L233.stamp=0;L233.loading=false}
 if(L233.loading||(!force&&Date.now()-L233.stamp<15000))return L233.q;
 L233.loading=true;L233.stamp=Date.now();
 try{const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l233_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)&&L233.uid===s.uid){L233.q=q;L233.stamp=Date.now();L233.error="";if(!L232.busy&&!L233.active&&!uiModalOpen()&&L233_VIEWS.includes(V))try{R(1)}catch(e){}}
  return q;
 }catch(e){if(L233.uid===s0.uid){L233.error="Servidor de produção indisponível. Atualize o painel.";L233.stamp=Date.now()}return null}
 finally{if(L233.uid===s0.uid)L233.loading=false}
}
{const old=l232Why;l232Why=function(e){const t=String(e?.message||e||"");
 if(/CD3_L233_NOT_READY/.test(t))return "Operação ainda não disponível, já recebida ou em outro slot.";
 if(/CD3_L233_COLLECT_FIRST/.test(t))return "Receba o rendimento anterior antes de melhorar.";
 if(/CD3_L233_BATCH_WAIT/.test(t))return "Finalize o lote em produção antes de iniciar outro.";
 if(/CD3_L233_NO_STOCK/.test(t))return "Sem estoque comprovado para vender.";
 if(/CD3_L233_FACTORY_REQUIRED/.test(t))return "Construa a linha industrial verificada primeiro.";
 return old(e)}}
async function l233Run(action,item=null,amount=null){
 if(L233.active||L232.busy){toast("Aguarde a operação em andamento.");return null}
 if(!l233Enabled()){await l233Refresh(true);if(!l233Enabled()){toast("Pagamento do Lote 233 ainda indisponível.");return null}}
 L233.active=true;
 try{
  const out=await l232Run("l233_"+action,amount,item);
  if(out){
   if(action==="biz_buy")toast("🏢 Nível "+out.level+" confirmado. Custo "+l232Money(out.cost));
   else if(action==="biz_claim")toast("🏢 Renda comprovada: "+l232Money(out.income));
   else if(action==="factory_buy")toast("🏭 Instalação confirmada: nível "+out.level);
   else if(action==="factory_start")toast("🏭 Lote de "+out.quantity+" unidades iniciado. Pronto em "+l232When(out.ready_at));
   else if(action==="factory_collect")toast("📦 "+out.quantity+" unidades no estoque verificado.");
   else if(action==="factory_sell")toast("💰 Venda comprovada: "+l232Money(out.money));
   else if(action==="job_start")toast("💼 Expediente iniciado. Receba depois de cinco segundos.");
   else if(action==="job_claim")toast("💼 Salário comprovado: "+l232Money(out.money));
   else if(action==="dart_throw")toast("🎯 "+out.points+" pontos · total "+out.score+(out.done?" · retorno "+l232Money(out.payout):""));
  }
  return out;
 }finally{L233.active=false;L233.stamp=0;await l233Refresh(true);try{R(1)}catch(e){}}
}
A.l233Refresh=()=>l233Refresh(true);
A.l233BizBuy=async k=>{const c=l233Catalog("biz").find(x=>x.k===k);if(!c)return;if(await uiConfirm(c.label+": comprar nível verificado por "+l232Money(l233Price(c,l233Assets()[k]))+"?"))return l233Run("biz_buy",k)};
A.l233BizClaim=()=>l233Run("biz_claim");
A.l233FactoryBuy=async k=>{const c=l233Catalog("factory").find(x=>x.k===k);if(!c)return;if(await uiConfirm(c.label+": construir ou melhorar por "+l232Money(l233Price(c,l233Assets()[k]))+"?"))return l233Run("factory_buy",k)};
A.l233FactoryStart=k=>l233Run("factory_start",k);
A.l233FactoryCollect=k=>l233Run("factory_collect",k);
A.l233FactorySell=k=>l233Run("factory_sell",k);
A.l233JobStart=k=>l233Run("job_start",k);
A.l233JobClaim=()=>l233Run("job_claim");
A.l233DartStart=()=>l233Run("dart_start",null,Math.floor(l15Bet()*100)/100);
A.l233DartThrow=k=>l233Run("dart_throw",k);
const l233Cash=v=>Number(v||0).toLocaleString("pt-BR",{style:"currency",currency:"BRL",minimumFractionDigits:2,maximumFractionDigits:2});
function l233Header(title,desc){return '<div class="card l232-card l233-card"><div class="l233-head"><h2>'+title+'</h2>'+B("Atualizar","l233Refresh","","s2")+'</div><p class="rpg-hint">'+desc+' '+l233Availability()+'</p>'}
function l233BizCard(){
 const a=l233Assets(),en=l233Enabled(),due=l233Due();
 let h=l233Header("🏢 Negócios verificados","Novas compras e renda calculadas no servidor. Patrimônio antigo preservado abaixo; não gera crédito automático sem comprovação.");
 h+='<div class="l232-grid"><div><small>Renda disponível</small><b>'+l233Cash(due)+'</b></div><div><small>Período de renda</small><b>20 min</b></div></div>'+B("Receber renda","l233BizClaim","","g",!en||due<=0);
 h+='<div class="l233-list">'+l233Catalog("biz").map(c=>{const x=a[c.k]||{},lv=Number(x.level)||0;return '<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>Nível verificado '+lv+'/10 · Rendimento '+l233Cash(x.income)+'/dia</small></div>'+B(lv>=10?"Nível máximo":"Comprar "+l233Cash(l233Price(c,x)),"l233BizBuy",c.k,"y",!en||lv>=10)+'</div>'}).join("")+'</div>';
 return h+'<p class="rpg-hint">Renda base por nível e capital efetivamente pago, sem multiplicadores locais de gerente, prestígio ou marketing. Até 72 períodos por coleta; períodos adicionais continuam pendentes.</p></div>';
}
function l233FactoryCard(){
 const a=l233Assets(),q=L233.q||{},en=l233Enabled(),p=l233Catalog("product"),b=q.batches||{},stock=q.stock||{};
 let h=l233Header("🏭 Indústria verificada","Construa linhas, produza, recolha e venda com débito e estoque confirmados no servidor. Preço-base da matéria-prima: R$ 50/un.");
 h+='<div class="l232-grid"><div><small>Estoque verificado</small><b>'+Object.values(stock).reduce((s,x)=>s+Number(x||0),0)+' / 500</b></div><div><small>Lotes em produção</small><b>'+Object.keys(b).length+'</b></div></div><div class="l233-list">';
 for(const c of l233Catalog("factory")){const x=a[c.k]||{},lv=Number(x.level)||0,bt=b[c.k];h+='<div class="l233-factory"><div class="l233-row"><div><b>'+esc(c.label)+'</b><small>Nível '+lv+'/10'+(bt?' · Lote de '+bt.qty+' un. pronto '+l232When(bt.ready_at):'')+'</small></div>'+B(lv>=10?"Nível máximo":"Construir "+l233Cash(l233Price(c,x)),"l233FactoryBuy",c.k,"y",!en||lv>=10||!!bt)+'</div>';
  if(bt)h+=B("Recolher lote","l233FactoryCollect",c.k,"g",!en||!l233Ready(bt.ready_at));
  for(const pr of p.filter(z=>z.parent===c.k)){const qty=Number(stock[pr.k]||0);h+='<div class="l233-row l233-product"><div><b>'+esc(pr.label)+'</b><small>'+qty+' un. estocadas · Venda '+l233Cash(Math.round(pr.base_income*.85))+'/un.</small></div><div class="l232-actions">'+B("Produzir "+(lv?l233Cash(pr.base_price+50*lv):""),"l233FactoryStart",pr.k,"s2",!en||!lv||!!bt)+B("Vender "+qty,"l233FactorySell",pr.k,"g",!en||!qty)+'</div></div>'}
  h+='</div>';
 }
 return h+'</div><p class="rpg-hint">As linhas comprovadas usam preços-base, tempo do servidor e 10 unidades por nível. O estoque legado separado permanece preservado. Cada linha aceita um lote por vez.</p></div>';
}
function l233JobCard(){
 const q=L233.q||{},en=l233Enabled(),sh=q.shift,local=sh&&Number(sh.slot)===Number(CD3_SLOT),pending=sh&&!sh.claimed_at,held=sh&&(pending||Date.parse(sh.started_at)+1200000>l233Now());
 let h=l233Header("💼 Expedientes verificados","Jardineiro e Pescador: um expediente de cinco segundos por conta a cada 20 minutos reais. Promoções usam somente experiência registrada no servidor.");
 if(pending)h+='<p>Expediente em andamento · '+esc(l233Catalog("job").find(c=>c.k===sh.k)?.label||sh.k)+' · slot '+sh.slot+' · pronto '+l232When(sh.ready_at)+'</p>'+B("Receber salário","l233JobClaim","","g",!en||!local||!l233Ready(sh.ready_at));
 for(const c of l233Catalog("job")){const xp=Number(q.xp?.[c.k]||0),m=xp>=360?3:xp>=180?2.2:xp>=90?1.7:xp>=30?1.3:1;h+='<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>'+xp+' XP verificado · '+l233Cash(c.base_income*20*m)+' por expediente</small></div>'+B("Iniciar expediente","l233JobStart",c.k,"y",!en||!!held)+'</div>'}
 return h+'<p class="rpg-hint">Diplomas e carreiras existentes continuam intactos. As profissões que exigem diploma e as atividades do Mapa 2D ainda não foram migradas.</p></div>';
}
function l233DartCard(){
 const q=L233.q||{},en=l233Enabled(),dr=q.dart,active=dr&&!dr.done_at,local=dr&&Number(dr.slot)===Number(CD3_SLOT),cool=dr?.done_at&&Date.parse(dr.done_at)+3000>l233Now();
 let h=l233Header("🎯 Dardos verificados","Três arremessos e apuração no servidor, sem aceitar pontuação ou probabilidade informada pelo navegador.");
 h+='<div class="l232-grid"><div><small>Arremessos</small><b>'+(dr?.shots||0)+'/3</b></div><div><small>Pontos</small><b>'+(dr?.score||0)+'</b></div><div><small>Aposta registrada</small><b>'+l233Cash(dr?.bet)+'</b></div></div>';
 if(dr?.done_at)h+='<p>Último retorno: <b>'+l233Cash(dr.payout)+'</b></p>';
 if(active){h+='<div class="l232-actions">'+[["center","Centro"],["triple","Triplo"],["double","Duplo"],["outer","Borda"]].map(([k,label])=>B(label,"l233DartThrow",k,"s2",!en||!local)).join("")+'</div>';if(!local)h+='<p>Continue a rodada no slot '+dr.slot+'.</p>'}
 else h+=B("Apostar "+l233Cash(l15Bet()),"l233DartStart","","y",!en||!!cool);
 return h+'<p class="rpg-hint">120+ pontos: 105% da aposta; 85+: 80%; 50+: 35%; abaixo de 50: sem retorno. Precisão-base do servidor: 68%.</p></div>';
}
function l233Legacy(){return '<div class="card l233-legacy"><b>Registros e interface legados</b><small>Patrimônio anterior preservado. Use o painel verificado acima para novas operações que movimentam dinheiro.</small></div>'}
for(const [view,card] of [["neg",l233BizCard],["brw",l233FactoryCard],["job",l233JobCard],["cas",l233DartCard]]){
 const old=VW[view];if(typeof old==="function")VW[view]=function(){const h=old.apply(this,arguments);if(!l232Online())return h;l233Refresh();return card()+l233Legacy()+h};
}
{const old=VW.sys;VW.sys=function(){const h=old.apply(this,arguments);if(!l232Online())return h;l233Refresh();return h+l233Header("💳 Economia verificada · Lote 233","8 negócios, 6 linhas industriais, 11 produtos, 2 profissões iniciais e dardos. Os demais pagamentos não comprovados continuam bloqueados.")+'<p>As operações ficam no extrato do servidor.</p></div>'}}
function l233LegacyAction(name,condition=()=>true){const old=A[name];if(typeof old==="function")A[name]=function(){if(l232Online()&&condition())return toast("Use o painel verificado desta aba. O patrimônio anterior foi preservado.");return old.apply(this,arguments)}}
// Avoid spending money or consuming historical stock on local payouts that cannot be confirmed.
for(const k of ["biz","bizSell","l33BizMgr","l33BizMk","l34BizAll","brbuild","fbuild","ffbuild","brew","fmake","ffmake","dbuy","dbuyQty","dsell","dsellall","dsellQty","dsellgroup","buyRawN","buyRaw","dartStart","dartThrow"])l233LegacyAction(k);
l233LegacyAction("jobShift",()=>["jar","pes"].includes(jobState().k));
{const old=l34BizAuto;l34BizAuto=function(){if(l232Online())return 0;return old.apply(this,arguments)}}
{const old=l23AutoSell;l23AutoSell=function(){if(l232Online())return 0;return old.apply(this,arguments)}}
setInterval(()=>{if(!document.hidden&&!uiModalOpen()&&!L232.busy&&!L233.active&&l232Online()&&L233_VIEWS.includes(V))l233Refresh(true)},15000);
try{L81_LOG.unshift(["Lote 233","28/12/2026","Empresas, produção e salários verificados","ECONOMIA ONLINE\n- 8 negócios, 6 linhas industriais, 11 produtos, 2 profissões básicas e dardos com dinheiro liquidado pelo servidor.\n- Patrimônio anterior preservado. Ganhos não comprovados permanecem bloqueados."]);}catch(e){}
