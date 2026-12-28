/* ===== Lote 232 · pagamentos calculados e liquidados pelo Supabase ===== */
var L232={uid:null,status:null,stamp:0,loading:false,busy:false,err:"",lastOutcome:null,auto:false};
function l232Online(){return !!l43Sess()}
function l232Now(){return L232.status?.server_time?Date.parse(L232.status.server_time)+Math.max(0,Date.now()-L232.stamp):Date.now()}
function l232When(s){if(!s)return "—";const t=new Date(s);return Number.isNaN(+t)?"—":t.toLocaleString("pt-BR",{timeZone:"America/Sao_Paulo",dateStyle:"short",timeStyle:"short"})}
function l232Money(v){return M(Number(v)||0)}
function l232Why(e){
 const t=String(e?.message||e||"");
 if(/REVISION|SAVE_CONFLICT/.test(t))return "Outro dispositivo mudou o save. Carregue a cópia oficial em Sistema.";
 if(/FUNDS|CCOIN/.test(t))return "Saldo confirmado pelo servidor insuficiente.";
 if(/MAINTENANCE|STRICT_REQUIRED|schema cache|PGRST20/i.test(t))return "Pagamentos do servidor ainda em manutenção.";
 if(/FII_LOCK/.test(t))return "Cotas novas têm carência de 60 minutos no servidor.";
 if(/STOCK_LEGACY/.test(t))return "Só cotas compradas com débito comprovado nesta versão podem ser vendidas. As anteriores permanecem registradas.";
 if(/slippage/i.test(t))return "A cotação mudou. Atualize a Bolsa e confirme novamente.";
 if(/TICKET_LIMIT|NUMBER/.test(t))return "Número indisponível ou limite de dez bilhetes nesta rodada.";
 if(/LIMIT|AMOUNT/.test(t))return "Valor inválido ou limite de segurança atingido.";
 if(/COOLDOWN/.test(t))return "Aguarde três segundos para a próxima aposta.";
 if(/PRECISION|REVIEW|INVALID_SAVE|INVALID_RESULT/.test(t))return "Movimento precisa de revisão de precisão ou de saldo. Nenhum débito confirmado.";
 if(/CDB_NOT_FOUND/.test(t))return "Aplicação não encontrada ou já resgatada.";
 if(/LOGIN|NO_SAVE/.test(t))return "Entre na conta e faça o primeiro salvamento.";
 return e?.net?"Conexão interrompida. Confira o extrato e a cópia oficial antes de repetir.":"Pagamento não confirmado. Consulte o extrato do servidor.";
}
function l232Same(o,s){return S===o&&l207SameSession(s)}
function l232Equal(a,b){return JSON.stringify(a)===JSON.stringify(b)}
function l232Patch(owner,s,snapshot,r){
 if(!l232Same(owner,s)||!r?.revision||r.duplicate||!r.patch||!Array.isArray(r.removed))return false;
 const keys=[...new Set([...Object.keys(r.patch),...r.removed])];
 // Do not overwrite a local action or an admin change made while awaiting the server.
 if(keys.some(k=>!l232Equal(S[k],snapshot[k])))return false;
 L231.group=null;L224_SUSPEND++;
 try{for(const k of keys){if(Object.prototype.hasOwnProperty.call(r.patch,k))S[k]=r.patch[k];else delete S[k]}}
 finally{L224_SUSPEND--}
 l43Set(L43_MK,{at:r.revision,day:S.day,t:Date.now()});
 L43.last=l43Strip(JSON.stringify(r.data));L43.st="ok";L43.msg="";save();return true;
}
async function l232Refresh(force=false){
 const old=l43Sess();if(!old){L232.uid=null;L232.status=null;return null}
 if(L232.uid!==old.uid){L232.uid=old.uid;L232.status=null;L232.stamp=0;L232.err=""}
 if(L232.loading||(!force&&Date.now()-L232.stamp<30000))return L232.status;
 L232.loading=true;
 try{const s=await l43Tok();if(!s||!l207SameSession(s))return null;
  const r=await l43Fetch("/rest/v1/rpc/l232_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L232.status=r;L232.stamp=Date.now();L232.err="";if(!L232.busy&&!uiModalOpen()&&["bco","lot","sys","bol","fut","cas"].includes(V))try{R(1)}catch(e){}}
  return r;
 }catch(e){L232.err=l232Why(e);L232.stamp=Date.now();return null}finally{L232.loading=false}
}
async function l232Run(action,amount=null,item=null,quiet=false){
 if(!l232Online()){toast("Entre na conta para usar pagamentos do servidor.");return null}
 if(L232.busy||L43.busy){if(!quiet)toast("Aguarde a transação ou o salvamento em andamento.");return null}
 if(L43.paused||window.CD3_L223_QUARANTINE||window.CD3_L223_RECOVERED){if(!quiet)toast("Resolva o save da nuvem em Sistema antes de movimentar dinheiro.");return null}
 L232.busy=true;let locked=false,dispatched=false,s=null,owner=S;const request=l231Uuid();
 try{
  s=await l43Tok();if(!l232Same(owner,s))throw Error("CD3_L232_LOGIN");
  if(!L232.status?.enabled){const q=await l232Refresh(true);if(!q?.enabled)throw Error("CD3_L232_MAINTENANCE")}
  if(!await l43Up(false)||!l232Same(owner,s)||L43.paused)throw Error("CD3_L232_REVISION");
  const rev=l43Meta().at;if(!rev)throw Error("CD3_L232_NO_SAVE");
  L43.busy=1;locked=true;l231Settle();const snapshot=JSON.parse(JSON.stringify(S));
  dispatched=true;
  const r=await l43Fetch("/rest/v1/rpc/l232_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:rev,p_action:action,p_amount:amount,p_item:item==null?null:String(item)}});
  if(!l232Patch(owner,s,snapshot,r)){
   // The server may have committed. Never repeat the debit blindly or overwrite other progress.
   if(l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg="Pagamento registrado; confira o save oficial e o extrato.";save()}
   if(!quiet)toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");return null
  }
  L232.lastOutcome={action,outcome:r.outcome};
  const o=r.outcome||{};
  if(action==="roulette")toast(String(S.cm||"Roleta liquidada pelo servidor."));
  else if(action==="stock_buy"||action==="stock_sell")toast("📈 Ordem liquidada: "+o.quantity+" cotas · ₵ "+o.total_ccoin);
  else if(action==="lot_buy")toast("🎟️ Bilhete nº "+o.number+" confirmado.");
  else if(action==="lot_claim")toast("🎟️ Sorteios liquidados: "+l232Money(o.money)+" e ₵ "+(o.ccoin||"0"));
  else if(action==="league_claim"){if(o.count||!quiet)toast("⚽ Liga: "+l232Money(o.money)+" · "+o.count+" prêmio(s).")}
  else if(action==="fii_claim"||action==="cdb_claim"){if(Number(o.income)>0||Number(o.payout)>0||!quiet)toast("🏦 Crédito confirmado: "+l232Money(o.payout??o.income??0))}
  else toast("🏦 Operação confirmada pelo servidor.");
  return o;
 }catch(e){
  const msg=l232Why(e);L232.err=msg;
  // A network failure after dispatch is ambiguous. Pause sync and recover rather than retry with a new ID.
  if(dispatched&&e?.net&&l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg=msg;save()}
  if(!quiet||dispatched)toast("⚠️ "+msg);return null
 }finally{if(locked)L43.busy=0;L232.busy=false;L232.stamp=0;try{R(1)}catch(e){}if(l232Same(owner,s))l232Refresh(true).catch(()=>{})}
}
async function l232Amount(title,available,min=100,suggest=null){
 const value=await uiPrompt(title+"\nDisponível: "+M(available)+"\n0 = tudo (quando permitido).",String(suggest??Math.floor(Math.min(10000,available))));
 if(value==null)return null;const p=String(value).trim().replace(",",".");
 if(!/^\d+(?:\.\d{1,2})?$/.test(p)){toast("Use um valor em reais com até duas casas decimais.");return null}
 const a=Number(p)===0?Math.floor(available*100)/100:Number(p);
 if(!Number.isFinite(a)||a<min||a>available){toast("Valor fora do saldo disponível.");return null}return a;
}
{const old=step;step=function(){if(L232.busy)return;return old.apply(this,arguments)}}
{const old=check;check=function(){if(L232.busy)return;return old.apply(this,arguments)}}
document.addEventListener("click",e=>{if(L232.busy&&e.target.closest?.("[data-a]")&&!uiModalOpen()){e.preventDefault();e.stopImmediatePropagation();toast("Pagamento sendo confirmado. Aguarde.")}},true);
const L232_TERMS={3:.0008,7:.0010,14:.0012,30:.0015,60:.0018};
{const old=A.cdbApply;A.cdbApply=async function(days){if(!l232Online())return old.apply(this,arguments);if(!L232_TERMS[days])return;const a=await l232Amount("Aplicar CDB por "+days+" dias de servidor (20 minutos por dia).",S.bank);if(a!=null)return l232Run("cdb_open",a,days)}}
{const old=A.cdbBreak;A.cdbBreak=async function(id){if(!l232Online())return old.apply(this,arguments);if(!await uiConfirm("Resgatar aplicação? Antes do vencimento, somente o principal é devolvido."))return;return l232Run("cdb_close",null,id)}}
{const old=A.fiiApply;A.fiiApply=async function(){if(!l232Online())return old.apply(this,arguments);const a=await l232Amount("Aplicar no FII verificado. Rendimento 0,2% por período de 20 min.",S.money);if(a!=null)return l232Run("fii_open",a)}}
{const old=A.fiiAll;A.fiiAll=function(){if(!l232Online())return old.apply(this,arguments);return l232Run("fii_open",Math.floor(S.money*100)/100)}}
{const old=A.fiiHalf;A.fiiHalf=function(){if(!l232Online())return old.apply(this,arguments);return l232Run("fii_open",Math.floor(S.money*50)/100)}}
{const old=A.fiiRedeem;A.fiiRedeem=async function(){if(!l232Online())return old.apply(this,arguments);const a=await l232Amount("Resgatar principal. Novas cotas têm carência de 60 min.",S.fii?.principal||0,.01,Math.floor((S.fii?.principal||0)*100)/100);if(a!=null)return l232Run("fii_close",a)}}
A.l232CdbClaim=()=>l232Run("cdb_claim");
A.l232FiiClaim=()=>l232Run("fii_claim");
A.l232LeagueClaim=()=>l232Run("league_claim");
A.l232LotClaim=()=>l232Run("lot_claim");
A.l232Refresh=()=>l232Refresh(true);
{const old=A.rol;A.rol=function(c){if(!l232Online())return old.apply(this,arguments);return l232Run("roulette",Math.floor(l15Bet()*100)/100,c)}}
{const old=A.ltbuy;A.ltbuy=async function(p){if(!l232Online())return old.apply(this,arguments);let item="r";if(p!=="r"){const q=await uiPrompt("Escolha um número de 1 a 2.000:");if(q==null)return;if(!/^\d{1,4}$/.test(String(q).trim())||+q<1||+q>2000)return toast("Número inválido.");item=String(+q)}return l232Run("lot_buy",null,item)}}
// Unverified shop changes must not manipulate the shared market.
{const old=l96Diff;l96Diff=function(a){if(l232Online())return;return old.apply(this,arguments)}}
{const old=l75ShopSync;l75ShopSync=function(){const r=old.apply(this,arguments);if(l232Online())try{const n=L75_SHOP?.el?.querySelector(".l96-note");if(n)n.textContent="As operações locais de barras não alteram o preço da Bolsa até a validação pelo servidor."}catch(e){}return r}}
// Retire the previous browser-side settlement path, which could mark the prize
// seen even though the strict financial gate rejected the local money.
l56Premios=async function(){if(l232Online())await l232Refresh(false)};
{const old=A.l95Trade;A.l95Trade=async function(side){
 if(!l232Online())return old.apply(this,arguments);
 if(L95B.busy||L232.busy)return;
 const k=L95B.sel,a=l95BA(k),n=L95B.q;if(!a||!Number.isInteger(n)||n<1||n>5000)return toast("Selecione cotas válidas.");
 const buy=side==="c",q=buy?l95Buy(a,n):l95Sell(a,n);
 if(!q)return toast("Não há liquidez para esta ordem.");
 if(!buy&&n>Number(L232.status?.stock?.[k]||0))return toast("Venda indisponível: cotas antigas aguardam validação. Compre novas cotas pelo servidor.");
 const limit=buy?q.tot*(1+L95_SLIP):q.tot*(1-L95_SLIP);
 if(!Number.isFinite(limit)||limit<0)return toast("Cotação inválida.");
 L95B.busy=1;try{await l232Run(buy?"stock_buy":"stock_sell",n,k+"|"+limit.toPrecision(12));await l95BLoad(true)}finally{L95B.busy=0;try{R(1)}catch(e){}}
}}
function l232BankCard(){
 const q=L232.status||{},enabled=q.enabled===true,legacy=Number(q.fii_legacy)||0,verified=Number(q.fii_verified)||0;
 const apps=(S.cdb||[]).map(x=>{const c=(q.cdb||[]).find(a=>String(a.id)===String(x.id));return `<div class="l232-row"><div><b>${l232Money(x.principal)}</b><small>${c?"Vence "+l232When(c.due_at):"Aplicação anterior · principal preservado"}</small></div>${B("Resgatar","cdbBreak",String(x.id),"s2",!enabled)}</div>`}).join("");
 return `<div class="card l232-card"><h2>🏦 Investimentos validados</h2><p class="rpg-hint">${enabled?"Servidor ativo · 1 dia de rendimento = 20 minutos reais.":"O servidor ainda não confirmou a disponibilidade."} Aplicações novas têm comprovante individual. Capital anterior continua disponível para resgate, sem rendimento retroativo não comprovado.</p>
 <div class="l232-grid"><div><small>FII comprovado</small><b>${l232Money(verified)}</b></div><div><small>FII anterior</small><b>${l232Money(legacy)}</b></div><div><small>Rendimento a receber</small><b>${l232Money(q.fii_due)}</b></div></div>
 <div class="l232-actions">${B("Aplicar FII","fiiApply","","g",!enabled)}${B("Resgatar FII","fiiRedeem","","s2",!enabled)}${B("Receber rendimento","l232FiiClaim","","y",!enabled)}</div>
 <h3>CDB · contratos do servidor</h3><div class="l232-actions">${Object.entries(L232_TERMS).map(([days,rate])=>B(days+" dias · "+(rate*100).toFixed(2).replace(".",",")+"%/dia","cdbApply",days,"s2",!enabled)).join("")}</div>${apps||"<p class='rpg-hint'>Nenhuma aplicação registrada no save.</p>"}${B("Receber CDBs vencidos","l232CdbClaim","","g",!enabled)}${B("Atualizar extrato","l232Refresh","","s2")}</div>`
}
{const old=VW.bco;VW.bco=function(){const h=old.apply(this,arguments);if(!l232Online()||!h.includes("bank-hero"))return h;
 l232Refresh();try{const t=document.createElement("template");t.innerHTML=h;
  // Existing account, factory, tax and own-bank cards are untouched. Replace only CDB/FII cards.
  for(const c of t.content.querySelectorAll(".l97-cdb,.l97-fii"))c.remove();
  for(const s of t.content.querySelectorAll(".bank-grid .s")){if(s.querySelector("small")?.textContent.includes("Rendimento imobiliário/dia")){s.querySelector("small").textContent="Rendimento FII comprovado/dia";const b=s.querySelector("b");if(b)b.textContent=l232Money((Number(L232.status?.fii_verified)||0)*.002)}}
  return t.innerHTML+l232BankCard();
 }catch(e){return h+l232BankCard()}
}}
{const old=VW.lot;VW.lot=function(){if(!l232Online())return old.apply(this,arguments);l232Refresh();const q=L232.status||{},en=q.enabled===true;
 return `<div class="card l232-card"><h2>🎟️ Loteria online</h2><div class="l232-grid"><div><small>Prêmio em CCoin</small><b>₵ ${Number(q.prize_cc||0).toLocaleString("pt-BR")}</b></div><div><small>Sorteio do servidor</small><b>${l232When(q.draw_at)}</b></div><div><small>Bilhetes / conta</small><b>${(q.tickets||[]).length}/10</b></div></div><p class="rpg-hint">R$ 5.000 por bilhete. Números de 1 a 2.000. Sorteio a cada 3h20 (10 dias de servidor). Acerto exato paga CCoin; diferença de até 10 paga R$ 10.000. Bilhetes antigos não comprovados não são usados nesta rodada.</p><p><b>Seus números:</b> ${(q.tickets||[]).join(", ")||"—"}</p><div class="l232-actions">${B("Bilhete aleatório","ltbuy","r","y",!en)}${B("Escolher número","ltbuy","n","s2",!en)}${B("Receber sorteios ("+(q.lot_pending||0)+")","l232LotClaim","","g",!en)}${B("Atualizar","l232Refresh","","s2")}</div></div>`
}}
function l232LeagueCard(){const q=L232.status||{};return `<div class="card l232-card"><h2>⚽ Prêmios oficiais da Liga</h2><p>Pagamentos pendentes desde a ativação do bloqueio rigoroso: <b>${q.league_pending||0}</b> · ${l232Money(q.league_money)}.</p><p class="rpg-hint">Prêmio calculado pela Liga no Supabase, pago uma vez. Valores anteriores ao bloqueio ficam para revisão.</p>${B("Receber prêmios","l232LeagueClaim","","g",!q.enabled)}${B("Atualizar","l232Refresh","","s2")}</div>`}
{const old=VW.fut;if(old)VW.fut=function(){const h=old.apply(this,arguments);if(!l232Online())return h;l232Refresh();return h+l232LeagueCard()}}
{const old=VW.bol;VW.bol=function(){const h=old.apply(this,arguments);if(!l232Online())return h;l232Refresh();const entries=Object.entries(L232.status?.stock||{}).filter(([k,n])=>n>0).map(([k,n])=>esc(k)+": "+Number(n)).join(" · ");
 return h+`<div class="card l232-card"><h2>📈 Cotas comprovadas neste slot</h2><p>${entries||"Nenhuma compra validada nesta versão."}</p><small>As cotas anteriores continuam na carteira original, mas estão congeladas para venda até a revisão dos débitos. Ordens novas têm preço, débito e crédito confirmados pelo servidor.</small></div>`
}}
function l232ReceiptCard(){const q=L232.status||{},items=q.receipts||[];return `<div class="card l232-card"><h2>🧾 Comprovantes do servidor</h2><p>${q.enabled?"Transações online ativas.":"Consultando ativação do servidor…"} O bloqueio rigoroso continua ativo. Os demais ganhos locais permanecem em validação.</p>${B("Atualizar comprovantes","l232Refresh","","s2")}${l232LeagueCard()}<div class="l232-receipts">${items.map(x=>`<div class="l232-row"><div><b>${esc(({cdb_open:"Aplicação CDB",cdb_claim:"Vencimento CDB",cdb_close:"Resgate CDB",fii_open:"Aplicação FII",fii_claim:"Rendimento FII",fii_close:"Resgate FII",roulette:"Roleta",lot_buy:"Bilhete",lot_claim:"Loteria",league_claim:"Liga Nacional",stock_buy:"Compra na Bolsa",stock_sell:"Venda na Bolsa"})[x.action]||x.action)}</b><small>${l232When(x.at)}</small></div><span>${esc(x.outcome?.total_ccoin!=null?"₵ "+x.outcome.total_ccoin:l232Money(x.outcome?.money??x.outcome?.payout??x.outcome?.income??x.outcome?.principal??x.outcome?.paid??0))}</span></div>`).join("")||"<p class='rpg-hint'>Nenhuma transação validada neste slot.</p>"}</div></div>`}
{const old=VW.sys;VW.sys=function(){const h=old.apply(this,arguments);if(!l232Online())return h;l232Refresh();return h+l232ReceiptCard()}}
async function l232Auto(){
 if(L232.auto||L232.busy||L43.busy||L43.paused||document.hidden||uiModalOpen()||!l232Online()||!["ini","bco","sys","fut","lot"].includes(V))return;
 L232.auto=true;try{const q=await l232Refresh(true);if(!q?.enabled||q.no_save||L43.paused||L232.busy)return;
  if((q.cdb||[]).some(c=>Date.parse(c.due_at)<=l232Now()))await l232Run("cdb_claim",null,null,true);
  else if(Number(q.fii_due)>0)await l232Run("fii_claim",null,null,true);
  else if(Number(q.league_pending)>0)await l232Run("league_claim",null,null,true);
  else if(Number(q.lot_pending)>0)await l232Run("lot_claim",null,null,true);
 }catch(e){}finally{L232.auto=false}
}
setTimeout(()=>l232Refresh(true),2000);
setInterval(l232Auto,45000);
try{L81_LOG.unshift(["Lote 232","28/12/2026","Pagamentos validados pelo servidor","ECONOMIA ONLINE\n- CDB, FII, roleta, loteria, Liga Nacional e novas cotas da Bolsa: operações atômicas e comprovantes do Supabase.\n- Soma exata de CCoin, prêmios únicos e tempo de investimento do servidor.\n- Saldos e posições antigos preservados; rendimentos/ativos sem comprovação não geram créditos novos.\n- Bloqueio rigoroso permanece ativo. Outras fontes serão migradas por sistema."])}catch(e){}
