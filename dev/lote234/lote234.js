/* ===== Lote 234 · rebalanceamento de negócios e fábricas ===== */
function l233BatchCost(pr,lv){lv=Number(lv)||0;return lv?(Number(pr.base_price)+50)*lv:0}
function l233BatchSecs(pr,lv){lv=Number(lv)||0;return lv?Math.max(10,Math.round(Number(pr.duration)*lv/(1+0.08*(lv-1)))):0}
function l233QuotaLeft(){const q=L233.q?.quota;if(!q)return null;const started=Number(q.started)||0,limit=Number(q.limit)||6;return Math.max(0,limit-started)}
{const old=l232Why;l232Why=function(e){const t=String(e?.message||e||"");
 if(/CD3_L233_QUOTA/.test(t))return "Limite de 6 lotes industriais a cada 20 minutos nesta conta.";
 return old(e)}}
l233BizCard=function(){
 const a=l233Assets(),en=l233Enabled(),due=l233Due();
 let h=l233Header("🏢 Negócios verificados","Novas compras e renda calculadas no servidor. Patrimônio antigo preservado abaixo; não gera crédito automático sem comprovação.");
 h+='<div class="l232-grid"><div><small>Renda disponível</small><b>'+l233Cash(due)+'</b></div><div><small>Período de renda</small><b>20 min</b></div></div>'+B("Receber renda","l233BizClaim","","g",!en||due<=0);
 h+='<div class="l233-list">'+l233Catalog("biz").map(c=>{const x=a[c.k]||{},lv=Number(x.level)||0;return '<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>Nível verificado '+lv+'/10 · Rendimento '+l233Cash(x.income)+'/dia</small></div>'+B(lv>=10?"Nível máximo":"Comprar "+l233Cash(l233Price(c,x)),"l233BizBuy",c.k,"y",!en||lv>=10)+'</div>'}).join("")+'</div>';
 return h+'<p class="rpg-hint">Cada período de 20 min paga 45% da fórmula original por dia (nível e capital efetivamente pago), sem multiplicadores locais. No nível 1 o retorno fica em cerca de 3 a 4 horas de jogo. Até 72 períodos por coleta; períodos adicionais continuam pendentes.</p></div>';
};
l233FactoryCard=function(){
 const a=l233Assets(),q=L233.q||{},en=l233Enabled(),p=l233Catalog("product"),b=q.batches||{},stock=q.stock||{},left=l233QuotaLeft(),used=q.quota?Number(q.quota.started)||0:null;
 let h=l233Header("🏭 Indústria verificada","Construa linhas, produza, recolha e venda com débito e estoque confirmados no servidor. O custo do lote acompanha a quantidade.");
 h+='<div class="l232-grid"><div><small>Estoque verificado</small><b>'+Object.values(stock).reduce((s,x)=>s+Number(x||0),0)+' / 500</b></div><div><small>Lotes em produção</small><b>'+Object.keys(b).length+'</b></div><div><small>Lotes neste ciclo</small><b>'+(used==null?"—":used+" / 6")+'</b></div></div><div class="l233-list">';
 for(const c of l233Catalog("factory")){const x=a[c.k]||{},lv=Number(x.level)||0,bt=b[c.k];h+='<div class="l233-factory"><div class="l233-row"><div><b>'+esc(c.label)+'</b><small>Nível '+lv+'/10'+(bt?' · Lote de '+bt.qty+' un. pronto '+l232When(bt.ready_at):'')+'</small></div>'+B(lv>=10?"Nível máximo":"Construir "+l233Cash(l233Price(c,x)),"l233FactoryBuy",c.k,"y",!en||lv>=10||!!bt)+'</div>';
  if(bt)h+=B("Recolher lote","l233FactoryCollect",c.k,"g",!en||!l233Ready(bt.ready_at));
  for(const pr of p.filter(z=>z.parent===c.k)){const qty=Number(stock[pr.k]||0),cost=l233BatchCost(pr,lv),secs=l233BatchSecs(pr,lv);h+='<div class="l233-row l233-product"><div><b>'+esc(pr.label)+'</b><small>'+qty+' un. estocadas · Venda '+l233Cash(Math.round(pr.base_income*.85))+'/un.'+(lv?' · Lote '+(lv*10)+' un. · '+secs+' s':'')+'</small></div><div class="l232-actions">'+B("Produzir "+(lv?l233Cash(cost):""),"l233FactoryStart",pr.k,"s2",!en||!lv||!!bt||left===0)+B("Vender "+qty,"l233FactorySell",pr.k,"g",!en||!qty)+'</div></div>'}
  h+='</div>';
 }
 return h+'</div><p class="rpg-hint">Cada linha produz 10 unidades por nível. O custo do lote é (receita + R$ 50) × nível, para a margem ficar estável. O tempo cresce com o tamanho do lote. A conta inicia no máximo 6 lotes a cada 20 minutos. O estoque legado separado permanece preservado.</p></div>';
};
for(const [view,card] of [["neg",l233BizCard],["brw",l233FactoryCard]]){
 const prev=VW[view];
 if(typeof prev==="function")VW[view]=function(){
  const html=prev.apply(this,arguments);
  if(!l232Online())return html;
  const legacy=html.indexOf('<div class="card l233-legacy">');
  if(legacy<0)return html;
  return card()+html.slice(legacy);
 };
}
try{L81_LOG.unshift(["Lote 234","29/12/2026","Negócios e fábricas rebalanceados","ECONOMIA ONLINE\n- Negócios verificados passam a pagar cerca de 3 a 4 horas de retorno no nível 1; melhorias alongam o prazo.\n- Custo do lote industrial acompanha a quantidade; margem por lote fica estável.\n- Tempo de produção cresce com o nível e a conta inicia no máximo 6 lotes a cada 20 minutos.\n- Dardos, expedientes, saldos e patrimônio já construído não foram alterados retroativamente."]);}catch(e){}
