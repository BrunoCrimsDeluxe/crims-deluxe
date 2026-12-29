/* ===== Lote 231 · Segurança financeira e histórico de atividade ===== */
var L231=(typeof L231!=="undefined"&&L231)||{mode:"loading",group:null,visit:null,uid:null,busy:false,activity:null,days:7,admin:null,error:"",held:0,lastNotice:0};
function l231Strict(){return !!(L231&&L231.mode!=="observe"&&l43Sess())}
function l231Diff(a,b){return l224Sum([String(a),String(b).startsWith("-")?String(b).slice(1):"-"+b])}
function l231Positive(v){const p=l224Parts(v);return p!==null&&p.n>0n}
function l231Compare(a,b){const p=l224Parts(l231Diff(a,b));return p?p.n>0n?1:p.n<0n?-1:0:NaN}
function l231FloorCents(v){
 const p=l224Parts(v);if(!p||p.n<0n)return null;
 const cents=p.scale>2?p.n/10n**BigInt(p.scale-2):p.n*10n**BigInt(2-p.scale);
 if(cents>9007199254740991n)return null;
 const n=Number(l224Dec(cents,2));return l214Units(n,2)===cents?n:null;
}
function l231Before(raw){
 if(!l231Strict()||L224_SUSPEND||L231.group?.raw===raw)return;
 if(L231.group)l231Settle();
 const g={raw,owner:S,values:l224Snapshot(raw),cash:raw.money,bank:raw.bank,
  fii:raw.fii?JSON.parse(JSON.stringify(raw.fii)):null,cdb:JSON.parse(JSON.stringify(raw.cdb||[])),
  loan:raw.loan,carry:raw.l214BankCarry,cc:raw.l82?.cc,ccu:raw.l82?.ccu};
 L231.group=g;queueMicrotask(()=>{if(L231.group===g)l231Settle()});
}
function l231Total(o){return l224Sum(["money","bank","fii","cdb","carry"].map(k=>l224Account(o,k)))}
function l231Settle(){
 if(!L231||!L231.group)return;const g=L231.group;L231.group=null;
 if(g.owner!==S||!l231Strict())return;
 const r=g.raw,b=g.values;
 let held=false;
 const changed=k=>l231Compare(l224Account(r,k),b[k])!==0;
 const restore=()=>{
  r.money=g.cash;r.bank=g.bank;r.fii=g.fii;r.cdb=g.cdb;r.loan=g.loan;
  if(g.carry===undefined)delete r.l214BankCarry;else r.l214BankCarry=g.carry;
  if(r.l82){if(g.cc===undefined)delete r.l82.cc;else r.l82.cc=g.cc;if(g.ccu===undefined)delete r.l82.ccu;else r.l82.ccu=g.ccu}
 };
 // New local credit cannot be spent or confirmed as an online reward. Reconcile an
 // entire synchronous movement, so debit + deposit preserves legitimate principal.
 if(l231Compare(l224Account(r,"loan"),b.loan)>0){restore();held=true}
 if(l231Compare(l224Account(r,"carry"),b.carry)>0){
  if(g.carry===undefined)delete r.l214BankCarry;else r.l214BankCarry=g.carry;held=true
 }
 if(l231Compare(l224Account(r,"ccoin"),b.ccoin)>0){
  if(r.l82){if(g.cc===undefined)delete r.l82.cc;else r.l82.cc=g.cc;if(g.ccu===undefined)delete r.l82.ccu;else r.l82.ccu=g.ccu}
  held=true;
 }
 // Preserve unchanged historical balances; only new movements use cents.
 for(const k of ["money","bank"]){if(changed(k)){const v=l231FloorCents(r[k]);if(v===null){restore();held=true;break}r[k]=v}}
 if(changed("fii")&&r.fii){const v=l231FloorCents(r.fii.principal);if(v===null){restore();held=true}else r.fii.principal=v}
 if(changed("cdb")){for(const q of r.cdb||[]){const v=l231FloorCents(q.principal);if(v===null){restore();held=true;break}q.principal=v}}
 const totalBefore=l224Sum(["money","bank","fii","cdb","carry"].map(k=>b[k]));
 let excess=l231Diff(l231Total(r),totalBefore);
 if(l231Positive(excess)){
  held=true;
  // Remove only the excess from accounts that increased, preserving valid expenses
  // and principal of CDB/FII transferred into a wallet.
  for(const k of ["money","bank"]){
   if(!l231Positive(excess))break;
   const inc=l231Diff(l224Account(r,k),b[k]);if(!l231Positive(inc))continue;
   if(l231Compare(inc,excess)<=0)r[k]=k==="money"?g.cash:g.bank;
   else {const v=l231FloorCents(l231Diff(l224Account(r,k),excess));if(v===null){restore();break}r[k]=Math.max(0,v)}
   excess=l231Diff(l231Total(r),totalBefore);
  }
  // Unknown principal movement: do not guess which balance can safely be debited.
  if(l231Positive(l231Diff(l231Total(r),totalBefore)))restore();
 }
 if(held){L231.held++;if(Date.now()-L231.lastNotice>60000){L231.lastNotice=Date.now();try{toast("🛡️ Crédito ainda não validado pelo servidor: pagamento suspenso.")}catch(e){}}}
}
function l231Uuid(){if(crypto.randomUUID)return crypto.randomUUID();const b=crypto.getRandomValues(new Uint8Array(16));b[6]=(b[6]&15)|64;b[8]=(b[8]&63)|128;const h=Array.from(b,x=>x.toString(16).padStart(2,"0")).join("");return h.slice(0,8)+"-"+h.slice(8,12)+"-"+h.slice(12,16)+"-"+h.slice(16,20)+"-"+h.slice(20)}
async function l231Ping(action="heartbeat",provided=null){
 if(L231.busy&&action==="heartbeat")return;let s=provided;
 try{
  if(!s)s=action==="leave"?l43Sess():await l43Tok();
  if(!s||!l207SameSession(s))return;
  if(L231.uid!==s.uid){L231.uid=s.uid;L231.visit=null;L231.admin=null;L231.activity=null;L231.mode="loading"}
  if(!L231.visit){if(action==="leave")return;L231.visit=l231Uuid()}
  const visit=L231.visit;if(action==="heartbeat")L231.busy=true;
  const r=await l43Fetch("/rest/v1/rpc/l231_activity_ping",{m:"POST",tok:s.at,keep:action==="leave",timeoutMs:action==="leave"?2000:10000,b:{p_visit:visit,p_action:action}});
  if(L231.uid!==s.uid||visit!==L231.visit)return;
  if(action==="leave"||r?.renew)L231.visit=null;
  if(r?.renew&&action==="heartbeat")setTimeout(()=>l231Ping(),50);
 }catch(e){}finally{if(action==="heartbeat")L231.busy=false}
}
async function l231Status(){
 try{const s=await l43Tok();if(!s)return;const d=await l43Fetch("/rest/v1/rpc/l231_status",{m:"POST",tok:s.at,b:{}});
 if(!l207SameSession(s))return;if(d?.mode==="enforce"||d?.mode==="observe")L231.mode=d.mode;
 const admin=await l43Fetch("/rest/v1/rpc/is_adm",{m:"POST",tok:s.at,b:{}});if(l207SameSession(s))L231.admin=admin===true;
 }catch(e){}
}
A.l231Activity=async function(days){
 const n=Number(days);L231.days=[1,7,30,90].includes(n)?n:7;L231.error="";L231.activity=null;try{R(1)}catch(e){}
 try{const s=await l43Tok();if(!s)throw Error("Entre na conta administrativa.");
 const data=await l43Fetch("/rest/v1/rpc/l231_admin_activity",{m:"POST",tok:s.at,b:{p_days:L231.days,p_limit:500}});
 if(!l207SameSession(s))return;L231.activity=data;L231.admin=true;
 }catch(e){L231.error="Não foi possível consultar a atividade. Verifique a conexão e a permissão administrativa."}
 try{R(1)}catch(e){}
};
function l231Date(v){if(!v)return "—";const d=new Date(v);return Number.isNaN(+d)?"—":d.toLocaleString("pt-BR",{timeZone:"America/Sao_Paulo",dateStyle:"short",timeStyle:"medium"})}
function l231Duration(s){s=Math.max(0,Math.floor(Number(s)||0));return Math.floor(s/3600)+"h "+Math.floor(s%3600/60)+"min"}
function l231Panel(){
 if(!l43Sess())return "";
 const mode=L231.mode;
 const econ=mode==="enforce"?"Bloqueio rigoroso ativo. Somente créditos confirmados pelo servidor serão reconhecidos. Pagamentos ainda não migrados estão suspensos.":"observe"===mode?"Fiscal em observação; bloqueio rigoroso ainda não ativado.":"Consultando o servidor…";
 let h=`<div class="card l231-card"><h2>🛡️ Segurança econômica</h2><p class="rpg-hint">${esc(econ)}</p>${L231.held?`<p>Movimentos locais suspensos nesta sessão: <b>${L231.held}</b></p>`:""}</div>`;
 if(!L231.admin&&!adminOn())return h;
 const q=L231.activity;
 h+=`<div class="card l231-card"><h2>📊 Atividade dos jogadores</h2><p class="rpg-hint">Horário de Brasília · saída por inatividade estimada após 2 minutos sem comunicação.</p><div class="l231-filters">${[1,7,30,90].map(n=>B(n===1?"24h":n+" dias","l231Activity",n,L231.days===n?"g":"s2")).join("")}</div>`;
 if(L231.error)h+=`<p class="rpg-hint">${esc(L231.error)}</p>`;
 else if(q){
 h+=`<div class="l231-summary">${[["Online",q.active_players],["Jogadores",q.players],["Sessões",q.visits]].map(([label,v])=>`<div><small>${label}</small><b>${Number(v)||0}</b></div>`).join("")}</div><div class="l231-table"><table><thead><tr><th>Jogador</th><th>Entrada</th><th>Último sinal</th><th>Saída</th><th>Tempo</th></tr></thead><tbody>${(q.rows||[]).map(v=>`<tr><td>${esc(v.nick)}<small class="${v.exited_at?"":"l231-online"}">${v.exited_at?(v.exit_kind==="timeout"?"Inatividade":"Saída registrada"):"Online"}</small></td><td>${l231Date(v.entered_at)}</td><td>${l231Date(v.last_seen)}</td><td>${l231Date(v.exited_at)}</td><td>${l231Duration(v.duration_seconds)}</td></tr>`).join("")||'<tr><td colspan="5">Nenhuma sessão registrada neste período.</td></tr>'}</tbody></table></div><p class="rpg-hint">Até 500 sessões recentes da janela selecionada. O histórico começa nesta versão.</p>`;
 }else h+=`<p class="rpg-hint">Escolha o período para consultar as sessões.</p>`;
 return h+"</div>";
}
{const old=VW.sys;VW.sys=function(){return l231Panel()+old.apply(this,arguments)}}
{const old=l43Fetch;l43Fetch=async function(path,o={}){
 if(path==="/auth/v1/logout"&&L231.visit){await l231Ping("leave",l43Sess());L231.visit=null;L231.activity=null;L231.admin=null}
 const r=await old.apply(this,arguments);
 if(/^\/rest\/v1\/saves\?on_conflict=/.test(path)&&o.m==="POST"&&Array.isArray(r)&&!r.length){
  const e=new Error("CD3_L231_BLOCKED: saldo não confirmado. Cópia local preservada. Consulte Sistema e o save da nuvem.");e.st=409;throw e
 }
 return r
}}
{const old=l43Keep;l43Keep=function(j){const s=old.apply(this,arguments);if(s){setTimeout(()=>{l231Ping();l231Status()},50)}return s}}
{const old=l43Json;l43Json=function(){l231Settle();return old.apply(this,arguments)}}
// Economic operations which consume resources in exchange for unverified payments are paused.
// Other minigames remain playable, but do not credit unvalidated new BRL/CCoin.
for(const name of ["l82Cv","ltbuy","loan"]){const old=A[name];if(typeof old==="function")A[name]=function(){if(l231Strict()||(name==="ltbuy"&&l43Sess()))return toast("🛡️ Sistema de pagamento temporariamente suspenso para validação.");return old.apply(this,arguments)}}
{const old=l227Loteria;l227Loteria=function(){if(l43Sess())return;return old.apply(this,arguments)}}
{const old=settleFII;settleFII=function(){if(l231Strict())return;return old.apply(this,arguments)}}
{const old=settleCDB;settleCDB=function(){if(!l231Strict())return old.apply(this,arguments);/* keep principal and maturity record until the server verifies settlement */}}
setTimeout(()=>{l231Ping();l231Status()},150);
setInterval(()=>{if(!document.hidden)l231Ping()},45000);
setInterval(()=>{if(!document.hidden)l231Status()},60000);
document.addEventListener("visibilitychange",()=>{if(!document.hidden){l231Ping();l231Status()}});
window.addEventListener("pagehide",()=>{if(L231.visit)l231Ping("leave")});
window.addEventListener("pageshow",()=>{if(!document.hidden)l231Ping()});
try{L81_LOG.unshift(["Lote 231","28/12/2026","Segurança financeira e atividade de jogadores","SEGURANÇA E ATIVIDADE\n- Novo histórico de sessões e painel administrativo.\n- CCoin em unidades inteiras exatas, controles financeiros em centavos.\n- Fiscal rigoroso preparado para recusar ganhos não comprovados.\n- Sistemas sem validação de pagamento ficam em manutenção quando o bloqueio estiver ativo.\n- Nenhum saldo histórico foi corrigido automaticamente."])}catch(e){}
