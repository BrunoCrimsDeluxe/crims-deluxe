/* Lote 243 — central econômica e comprovantes do servidor. */
const L243={uid:null,q:null,stamp:0,loading:false,busy:false,admin:null,adminBusy:false,error:"",pending:new Map()};
const l243FetchOriginal=l43Fetch;
const L243_TX=/^\/rest\/v1\/rpc\/(?:l232|l233|l238|l239|l240|l241)_transact$|^\/rest\/v1\/rpc\/economy_transact$/;
function l243Key(uid,slot=CD3_SLOT){return "crims3_econ_pending_"+uid+"_"+slot}
function l243Pending(uid,slot=CD3_SLOT){
 const k=l243Key(uid,slot);
 try{const x=JSON.parse(localStorage.getItem(k)||"null");if(x?.p_request)return x}catch(e){}
 return L243.pending.get(k)||null;
}
function l243SetPending(uid,slot,b){
 const k=l243Key(uid,slot);if(b){L243.pending.set(k,b);try{localStorage.setItem(k,JSON.stringify(b))}catch(e){}}else{L243.pending.delete(k);try{localStorage.removeItem(k)}catch(e){}}
}
function l243ClearIf(uid,slot,id){if(l243Pending(uid,slot)?.p_request===id)l243SetPending(uid,slot,null)}
function l243Ambiguous(e){return !!(e?.net||[408,429,500,502,503,504].includes(e?.st))}
function l243PendingErr(){const e=new Error("CD3_ECON_PENDING: há uma movimentação sem confirmação; use Central Econômica > Recuperar pendência.");e.pending=1;return e}
l43Fetch=async function(path,o={}){
 if(path==="/rest/v1/rpc/l224_statement")return l243FetchOriginal.call(this,"/rest/v1/rpc/economy_statement",o);
 if(!L243_TX.test(path)||!o.b?.p_request)return l243FetchOriginal.apply(this,arguments);
 const s=l43Sess();if(!s)return l243FetchOriginal.apply(this,arguments);
 const b=o.b,slot=b.p_slot,old=l243Pending(s.uid,slot);
 if(old&&old.p_request!==b.p_request)throw l243PendingErr();
 l243SetPending(s.uid,slot,b);
 let uncertain=false;
 try{
  let r;
  try{r=await l243FetchOriginal.call(this,"/rest/v1/rpc/economy_transact",o)}
  catch(e){if(!l243Ambiguous(e))throw e;uncertain=true;await new Promise(ok=>setTimeout(ok,300));if(!l207SameSession(s))throw e;r=await l243FetchOriginal.call(this,"/rest/v1/rpc/economy_transact",o)}
  if(!r?.revision||!r.outcome){const e=new Error("CD3_ECON_PENDING: confirmação incompleta.");e.net=1;throw e}
  // Duplicate means the first attempt committed, possibly before another transaction.
  // Keep the protocol until the official save can be recovered.
  if(!r.duplicate)l243ClearIf(s.uid,slot,b.p_request);
  L243.stamp=0;return r;
 }catch(e){
  if(!uncertain&&!l243Ambiguous(e))l243ClearIf(s.uid,slot,b.p_request);
  throw e;
 }
};
{const old=l232Why;l232Why=function(e){
 const m=String(e?.message||e||"");
 if(/ECON_PENDING/.test(m))return "Movimentação pendente de confirmação. Em Sistema ou Banco, use Recuperar pendência.";
 if(/HAND_OPEN/.test(m))return "Já existe uma mão de Blackjack em andamento no servidor. Atualize a mesa.";
 if(/HAND_CLOSED/.test(m))return "A mão não está mais aberta no servidor. Atualize a mesa.";
 return old.apply(this,arguments);
}}
async function l243Refresh(force=false){
 const s0=l43Sess();if(!s0){L243.uid=null;L243.q=null;L243.admin=null;return null}
 if(L243.uid!==s0.uid){L243.uid=s0.uid;L243.q=null;L243.admin=null;L243.stamp=0;L243.error=""}
 if(L243.loading||(!force&&Date.now()-L243.stamp<30000))return L243.q;
 L243.loading=true;
 try{
  const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/economy_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT}});
  if(l207SameSession(s)&&L243.uid===s.uid){L243.q=q;L243.error="";L243.stamp=Date.now()}
  return q;
 }catch(e){L243.error=l43SafeErr(e);L243.stamp=Date.now();return null}
 finally{L243.loading=false}
}
async function l243Recover(){
 const s=await l43Tok().catch(()=>null);if(!s)return toast("Entre na nuvem primeiro.");
 const p=l243Pending(s.uid,+CD3_SLOT);if(!p)return toast("Não há protocolo pendente neste aparelho.");
 if(L243.busy||L43.busy)return toast("Aguarde a operação atual.");
 L243.busy=true;L43.busy=1;
 try{
  let r=await l243FetchOriginal("/rest/v1/rpc/economy_receipt",{m:"POST",tok:s.at,b:{p_slot:p.p_slot,p_request:p.p_request}});
  if(!l207SameSession(s))return;
  if(!r?.found){
   if(!await uiConfirm("O servidor ainda não encontrou o comprovante. Concluir a mesma solicitação, com o mesmo identificador e sem duplicar a cobrança?"))return;
   try{await l243FetchOriginal("/rest/v1/rpc/economy_transact",{m:"POST",tok:s.at,b:p})}
   catch(e){if(!l243Ambiguous(e)&&/REVISION|SAVE_CONFLICT|FUNDS|AMOUNT|LIMIT|ACTION|HAND_CLOSED|COOLDOWN/.test(String(e.message))){const q=await l243FetchOriginal("/rest/v1/rpc/economy_receipt",{m:"POST",tok:s.at,b:{p_slot:p.p_slot,p_request:p.p_request}});if(!q?.found){l243ClearIf(s.uid,p.p_slot,p.p_request);toast("O servidor não registrou esta operação. "+l232Why(e));return}}throw e}
   r=await l243FetchOriginal("/rest/v1/rpc/economy_receipt",{m:"POST",tok:s.at,b:{p_slot:p.p_slot,p_request:p.p_request}});
  }
  if(!r?.found||!r.data||!r.revision||!l207SameSession(s))return toast("O comprovante ainda não pôde ser consultado.");
  const n=fix(JSON.parse(r.data));l243ClearIf(s.uid,p.p_slot,p.p_request);
  toast("✅ Comprovante localizado; restaurando o saldo oficial sem cobrar novamente.");
  if(!l37Apply(n,{at:r.revision,day:n.day,t:Date.now()}))l243SetPending(s.uid,p.p_slot,p);
 }catch(e){toast("⚠️ "+l232Why(e))}
 finally{L43.busy=0;L243.busy=false;try{R(1)}catch(e){}}
}
A.l243Recover=l243Recover;
A.l243Refresh=async()=>{await l243Refresh(true);try{R(1)}catch(e){}};
async function l243Run(action,amount=null,item=null){
 if(!l43Sess())return toast("Entre na conta para movimentar o saldo online.");
 if(L243.busy||L43.busy||L232.busy||L238.busy)return toast("Aguarde a operação anterior.");
 const owner=S;L243.busy=true;L238.busy=true;let locked=false,s=null,id=null,b=null;
 try{
  s=await l43Tok();if(!l232Same(owner,s))throw Error("CD3_L232_LOGIN");
  if(l243Pending(s.uid,+CD3_SLOT))throw l243PendingErr();
  if(!await l43Up(false)||!l232Same(owner,s)||L43.paused)throw Error("CD3_L232_REVISION");
  const rev=l43Meta().at;if(!rev)throw Error("CD3_L232_NO_SAVE");
  L43.busy=1;locked=true;l231Settle();
  const snapshot=JSON.parse(JSON.stringify(S));id=l231Uuid();
  b={p_slot:+CD3_SLOT,p_request:id,p_revision:rev,p_action:action,p_amount:amount,p_item:item==null?null:String(item)};
  const r=await l43Fetch("/rest/v1/rpc/economy_transact",{m:"POST",tok:s.at,b});
  if(!l232Same(owner,s))return null;
  if(r.duplicate||!l232Patch(owner,s,snapshot,r)){
   l243SetPending(s.uid,b.p_slot,b);L43.paused=1;L43.st="conf";L43.msg="Movimento confirmado, sincronize pela Central Econômica.";
   toast("Não repita a operação. Use Recuperar pendência para carregar o saldo confirmado.");return null;
  }
  if(r.outcome?.hand&&L243.q&&L243.uid===s.uid)L243.q.blackjack=r.outcome.hand;
  L243.stamp=0;return r.outcome;
 }catch(e){toast("⚠️ "+l232Why(e));return null}
 finally{if(locked)L43.busy=0;L238.busy=false;L243.busy=false;l243Refresh(true).then(()=>{try{R(1)}catch(e){}});try{R(1)}catch(e){}}
}
function l243Amount(raw){if(raw==="all")return 0;const x=l242Decimal(raw);if(x===null||x.startsWith("-")||!/^[0-9]+(?:\.[0-9]{1,2})?$/.test(x))return null;const n=Number(x);return Number.isFinite(n)&&l242Decimal(String(n))===x?n:null}
function l243BankAction(action,raw,item=null){
 const v=l243Amount(raw);if(v===null)return toast("Informe um valor em reais com até dois centavos, ou 0 para tudo.");
 return l243Run(action,v,item).then(o=>{if(o){toast("✅ "+(action==="l243_bank_deposit"?"Depósito":"Saque")+" confirmado: "+M(Number(o.moved)));try{log("🏦 "+(action==="l243_bank_deposit"?"Depósito":"Saque")+" confirmado pelo servidor: "+M(Number(o.moved)))}catch(e){}}});
}
{const old=A.dep;A.dep=function(p){if(!l43Sess())return old.apply(this,arguments);return l243BankAction("l243_bank_deposit",p)}}
{const old=A.wd;A.wd=function(p){if(!l43Sess())return old.apply(this,arguments);return l243BankAction("l243_bank_withdraw",p)}}
{const old=A.wdHalf;A.wdHalf=function(){if(!l43Sess())return old.apply(this,arguments);return l243BankAction("l243_bank_withdraw",0,"half")}}
{const old=A.depCustom;A.depCustom=async function(){if(!l43Sess())return old.apply(this,arguments);const v=await uiPrompt("Quanto depositar? Use centavos ou 0 para tudo. O servidor confere o saldo.",String(S.money));if(v!=null)return A.dep(v)}}
{const old=A.wdCustom;A.wdCustom=async function(){if(!l43Sess())return old.apply(this,arguments);const v=await uiPrompt("Quanto sacar? Use centavos ou 0 para tudo. O servidor confere o saldo.",String(S.bank));if(v!=null)return A.wd(v)}}
{const old=A.loan;A.loan=async function(){if(!l43Sess())return old.apply(this,arguments);if(!await uiConfirm("Contratar crédito pessoal de R$ 10.000? Limite: R$ 20.000 por nível confirmado. Juros de 0,8% a cada 20 minutos de servidor, calculados na consulta, novo empréstimo ou quitação. Sem juros retroativos à migração."))return;const o=await l243Run("l243_bank_loan");if(o)toast("✅ Crédito pessoal confirmado: "+M(Number(o.borrowed)))}}
{const old=A.repay;A.repay=async function(){if(!l43Sess())return old.apply(this,arguments);if(!await uiConfirm("Pagar a dívida pessoal usando dinheiro em mãos e depois saldo bancário, incluindo juros devidos calculados pelo servidor?"))return;const o=await l243Run("l243_bank_repay",0);if(o)toast("✅ Dívida paga: "+M(Number(o.repaid))+" · juros apurados "+M(Number(o.interest)))}}
A.l243Interest=async function(){const o=await l243Run("l243_bank_interest");if(o)toast("Juros confirmados: "+M(Number(o.interest)))};
{const old=A.day;A.day=async function(v){if(!l43Sess())return old.apply(this,arguments);const n=l243Amount(v);if(![1000,5000,20000].includes(n))return toast("Escolha uma das três operações.");const o=await l243Run("l243_day_trade",n);if(o)toast((o.win?"✅ Lucro: ":"Prejuízo: ")+M(Math.abs(Number(o.net))))}}
function l243Hand(){return L243.uid===l43Sess()?.uid?L243.q?.blackjack:null}
async function l243BJ(action,bet=null){
 if(!L243.q||L243.uid!==l43Sess()?.uid)await l243Refresh(true);
 const h=l243Hand();if(action!=="l243_bj_start"&&(!h||h.done)){toast("Nenhuma mão ativa confirmada.");return}
 const o=await l243Run(action,bet,action==="l243_bj_start"?null:h.id);
 if(o?.hand){try{L85C.open="bj"}catch(e){}if(o.done)toast(o.hand.m);else toast("🃏 Carta confirmada pelo servidor.")}
}
{const old=A.bj;A.bj=function(b){if(!l43Sess())return old.apply(this,arguments);const n=l243Amount(b);if(n===null||n<100||n>100000)return toast("Escolha uma aposta de R$ 100 a R$ 100.000.");return l243BJ("l243_bj_start",n)}}
{const old=A.hit;A.hit=function(){if(!l43Sess())return old.apply(this,arguments);return l243BJ("l243_bj_hit")}}
{const old=A.stand;A.stand=function(){if(!l43Sess())return old.apply(this,arguments);return l243BJ("l243_bj_stand")}}
{const old=A.l85BjDbl;A.l85BjDbl=function(){if(!l43Sess())return old.apply(this,arguments);return l243BJ("l243_bj_double")}}
{const old=bjView;bjView=function(){
 if(!l43Sess())return old.apply(this,arguments);
 if(!L243.loading&&(L243.uid!==l43Sess()?.uid||Date.now()-L243.stamp>30000))l243Refresh().then(()=>{if(V==="cas")try{R(1)}catch(e){}});
 const ready=L243.uid===l43Sess()?.uid&&!!L243.q,h=ready?l243Hand():null,live=!!(h&&!h.done),bet=l15Bet();
 const p=h?h.p.map((x,i)=>l85Card(x,"p"+i,false)).join(""):"";
 const d=h?h.d.map((x,i)=>l85Card(x,"d"+i,live&&i===1)).join(""):"";
 const busy=L243.busy||!ready;
 const btns=live?B("✋ Pedir","hit","","y",busy)+B("🛑 Parar","stand","","g",busy)+(h.p.length===2?B("✖2 Dobrar","l85BjDbl","","s2",busy||S.money<h.b):""):B("🂠 Apostar "+M(bet),"bj",bet,"y",busy||S.money<bet||bet>100000);
 return '<div class="card l15-game l15-bj l85-bj"><div class="l85-tbl"><div class="l85-zone dl"><small>BANCA '+(h?"<b>"+tot(live?[h.d[0]]:h.d)+"</b>":"")+'</small><div class="l85-hand">'+d+'</div></div><div class="l85-arc">BLACKJACK ONLINE · BANCA PARA NO 17 · BLACKJACK PAGA 3:2</div>'+(h?.done?'<div class="l85-res">'+esc(h.m)+'</div>':'')+'<div class="l85-zone pl"><div class="l85-hand">'+p+'</div><small>VOCÊ '+(h?tot(h.p):"")+'</small></div></div><div class="l7-row">'+btns+B("Atualizar mesa","l243Refresh","","s2")+'</div><p class="rpg-hint">'+(ready?"As cartas ocultas, apostas e pagamento ficam no servidor. Uma mão antiga sem registro não é paga novamente.":"Consultando mesa e saldo oficial…")+'</p></div>';
}}
function l243ProofLabel(p,conf){return p==="admin_verified"?"Ajuste administrativo confirmado":p==="server_calculated"?"Comprovante do servidor":p==="bounded_client_input"?"Parcial · resultado ou requisito local limitado pelo servidor":conf==="opening"?"Saldo de abertura":conf==="client_reconciled"?"Origem local conciliada":"Diferença observada · sem comprovante específico"}
const L243_LABELS={l243_bank_deposit:"Depósito pessoal",l243_bank_withdraw:"Saque pessoal",l243_bank_loan:"Crédito pessoal",l243_bank_repay:"Quitação",l243_bank_interest:"Juros de dívida",l243_bj_start:"Blackjack: aposta",l243_bj_hit:"Blackjack: pedir",l243_bj_stand:"Blackjack: liquidação",l243_bj_double:"Blackjack: dobrar",l243_day_trade:"Day Trade"};
l224Card=function(){
 const s=l43Sess();if(!s)return C("📒 Extrato contábil",'<p class="muted">Entre na sua conta para consultar o extrato.</p>');
 const same=L224_ST.uid===s.uid,rows=same?L224_ST.rows:[],loading=same&&L224_ST.busy,loaded=same&&L224_ST.loaded;
 return C("📒 Extrato contábil",'<p class="rpg-hint">Comprovantes são vinculados a saldos e revisões exatos. Operações parcialmente comprovadas e lançamentos sem prova específica são identificados; transferências não são lucro.</p><div class="l7-row">'+B(loading?"Consultando…":"Atualizar extrato","l224Extrato","","s2",!!loading)+'</div>'+
 (same&&L224_ST.error?'<p class="muted">'+esc(L224_ST.error)+'</p>':'')+(loaded&&!rows.length?'<p class="muted">Ainda não há lançamentos.</p>':'')+
 rows.map(e=>'<div style="padding:9px 0;border-top:1px solid var(--line,#384054)"><div style="display:flex;justify-content:space-between;gap:8px"><b>'+esc(L224_NOME[e.account]||e.account)+' · '+esc(L243_LABELS[e.source]||L224_ORIGEM[e.source]||e.source)+'</b><b class="'+(e.amount.startsWith("-")?"rd":"gd")+'">'+(e.amount.startsWith("-")?"":"+")+esc(l224Fmt(e.amount,e.currency))+'</b></div><small>'+esc(new Date(e.at).toLocaleString("pt-BR",{timeZone:"America/Sao_Paulo"}))+' · '+esc(l243ProofLabel(e.proof,e.confidence))+'</small><div class="muted">Saldo: '+esc(l224Fmt(e.before,e.currency))+' → '+esc(l224Fmt(e.after,e.currency))+(e.reference?' · protocolo '+esc(String(e.reference).slice(0,12)):'')+'</div></div>').join("")+(same&&L224_ST.more?B("Ver anteriores","l224More","","s2"):""));
};
function l243Card(){
 const s=l43Sess();if(!s)return "";
 if(L243.uid!==s.uid||(!L243.loading&&Date.now()-L243.stamp>30000))l243Refresh().then(()=>{if(V==="sys"||V==="bco")try{R(1)}catch(e){}});
 const q=L243.uid===s.uid?L243.q:null,p=l243Pending(s.uid,+CD3_SLOT);
 return C("🛡️ Central Econômica",
  '<p class="rpg-hint">O saldo oficial está no Supabase. Ganhos sem validação continuam bloqueados; prêmios que dependem do resultado local têm limites atuais e etiqueta parcial.</p>'+
  (q&&!q.no_save?'<div class="l49-kv"><div><small>Conciliação do saldo</small><b class="'+(q.in_sync?'gd':'rd')+'">'+(q.in_sync?'Conferido':'Revisar')+'</b></div><div><small>Lotes com prova</small><b>'+f(q.proven_batches||0)+'</b></div><div><small>Parciais</small><b>'+f(q.partial_batches||0)+'</b></div><div><small>Sem prova específica</small><b>'+f(q.unlinked_batches||0)+'</b></div></div>':q?.no_save?'<p>Crie ou sincronize seu primeiro save.</p>':'<p>Consultando o servidor…</p>')+
  (L243.error?'<p class="rpg-hint">'+esc(L243.error)+'</p>':'')+
  (p?'<p class="rd">Protocolo pendente: '+esc(p.p_action)+'. Não repita a cobrança.</p>':'')+
  '<div class="l7-row">'+B("Atualizar conferência","l243Refresh","","s2",L243.loading)+B("Recuperar pendência","l243Recover","","y",!p||L243.busy)+'</div>');
}
A.l243Audit=async function(){
 if(!adminOn()||L243.adminBusy)return;
 const s=await l43Tok().catch(()=>null);if(!s)return;
 L243.adminBusy=true;
 try{const q=await l43Fetch("/rest/v1/rpc/admin_economy_audit",{m:"POST",tok:s.at,b:{p_limit:40}});if(l207SameSession(s))L243.admin={uid:s.uid,q}}
 catch(e){toast("⚠️ "+l43SafeErr(e))}finally{L243.adminBusy=false;try{R(1)}catch(e){}}
};
try{ADMIN_ACTIONS.add("l243Audit")}catch(e){}
function l243AuditCard(){
 if(!adminOn()||!l43Sess())return "";
 const a=L243.admin?.uid===l43Sess()?.uid?L243.admin.q:null;
 return C("📊 Auditoria econômica (ADM)",'<p class="rpg-hint">Conciliação somente leitura; não estorna nem corrige automaticamente saldos. Provas parciais conservam as regras em vigor.</p>'+B(L243.adminBusy?"Consultando…":"Conferir todas as contas","l243Audit","","y",L243.adminBusy)+
 (a?'<div style="margin-top:8px">'+a.accounts.map(x=>{const q=x.reconciliation;return '<div class="it"><div><b>'+esc(x.nick)+' · slot '+q.slot+'</b><br><small>Prova '+f(q.proven_batches)+' · parcial '+f(q.partial_batches)+' · sem prova '+f(q.unlinked_batches)+' · bloqueios '+f(q.rejections)+'</small></div><b class="'+(q.in_sync?'gd':'rd')+'">'+(q.in_sync?'OK':'Revisar')+'</b></div>'}).join("")+'</div><details><summary>Últimos comprovantes do servidor</summary>'+a.recent.map(x=>'<div class="it"><div><b>'+esc(x.nick)+' · '+esc(L243_LABELS[x.action]||x.action)+'</b><br><small>'+esc(l243ProofLabel(x.coverage))+' · '+esc(l231Date(x.at))+'</small></div></div>').join("")+'</details><details><summary>Últimos ajustes administrativos</summary>'+a.admin_recent.map(x=>'<div class="it"><div><b>'+esc(x.nick)+' · '+esc(x.path)+'</b><br><small>'+esc(String(x.before??"—"))+' → '+esc(String(x.after??"—"))+' · '+esc(l231Date(x.at))+'</small></div></div>').join("")+'</details>':''));
}
{const old=VW.bco;VW.bco=function(){const h=old.apply(this,arguments);if(!l43Sess())return h;return l243Card()+h+C("🏦 Crédito pessoal validado",'<p class="rpg-hint">Depósito e saque preservam centavos. Crédito pessoal de R$ 10 mil: limite R$ 20 mil por nível, juros de 0,8% por 20 min de servidor apurados ao consultar ou movimentar a dívida. Sem cobrança retroativa anterior à primeira operação do lote.</p>'+B("Solicitar R$ 10.000","loan","","y")+B("Pagar dívida","repay","","g",!(S.loan>0))+B("Consultar/apurar juros","l243Interest","","s2",!(S.loan>0))) }}
{const old=VW.sys;VW.sys=function(){return old.apply(this,arguments)+l243Card()+l243AuditCard()}}
{const old=VW.bol;VW.bol=function(){let h=old.apply(this,arguments);if(!l43Sess())return h;if(!h.includes('data-a="day"'))h+=C("⚡ Day Trade validado",'<p class="rpg-hint">Resultado e liquidação calculados no servidor.</p>'+[1000,5000,20000].map(v=>B(M(v),"day",v,"y",L243.busy||S.money<v)).join("")+'<p>'+esc(S.dt||"Nenhuma operação.")+'</p>');return h}}
try{L81_LOG.unshift(["Lote 243","30/12/2026","Central econômica","Uma entrada para as transações do servidor; comprovantes vinculados ao extrato; reconciliação e auditoria de contas; depósito, saque, empréstimo, quitação, juros, Blackjack e Day Trade no servidor. Prêmios parcialmente comprovados mantêm os limites."])}catch(e){}

{const old=l43Up;l43Up=async function(force){const s=l43Sess();if(s&&l243Pending(s.uid,+CD3_SLOT)){L43.msg="Movimentação pendente: recupere o protocolo na Central Econômica.";return false}return old.apply(this,arguments)}}
