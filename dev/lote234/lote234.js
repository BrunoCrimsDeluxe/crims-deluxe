/* ===== Lote 234 · aviso de save recusado e centavos no cliente ===== */
var L234={notice:"",reason:"",lastToast:0,shown:""};
function l234Plain(msg){
 const t=String(msg||"");
 if(/CD3_UPDATE_REQUIRED/i.test(t))return "A nuvem pediu uma versão mais nova do jogo. Recarregue a página para atualizar. O save que já estava na nuvem foi preservado.";
 if(/UNSAFE_BRL_PRECISION|centavo/i.test(t))return "A nuvem não aceitou este save porque um saldo em reais ficou com fração menor que um centavo, ou com um valor grande demais para gravar com segurança. Recarregue a página para voltar à última cópia da nuvem. O save da nuvem não foi alterado.";
 if(/UNVERIFIED_BRL|UNVERIFIED_CCOIN|UNVERIFIED_LOAN|UNVERIFIED_INTEREST|CD3_L231_BLOCKED|não confirmado/i.test(t))return "A nuvem não aceitou este save porque o dinheiro mudou sem confirmação do servidor. Recarregue a página para voltar à última cópia da nuvem. Use os painéis verificados para receber pagamentos. O save da nuvem não foi alterado.";
 if(/CD3_ECONOMY_REVIEW/i.test(t))return "A nuvem pediu revisão deste movimento. Recarregue a página e, se precisar, fale com a administração. O save da nuvem foi preservado.";
 if(/CD3_SAVE_CONFLICT/i.test(t))return "Outro aparelho ou o servidor alterou o save. Em Sistema, escolha qual cópia manter.";
 if(/CD3_LOCAL_REVIEW|CD3_L223/i.test(t))return "O save deste aparelho precisa de revisão. Em Sistema, carregue uma cópia íntegra.";
 return "A nuvem não gravou este save. Recarregue a página; a última cópia da nuvem foi preservada.";
}
function l234Banner(){
 let el=document.getElementById("l234-save");
 if(!L234.notice){if(el)el.remove();return}
 if(!el){el=document.createElement("div");el.id="l234-save";el.setAttribute("role","status");document.body.appendChild(el)}
 el.innerHTML="<b>Save da nuvem não atualizado</b><p>"+esc(L234.notice)+"</p><small>O jogo continua neste aparelho. Nada foi apagado na nuvem.</small>";
}
function l234Notice(msg,reason){
 L234.reason=reason||"";
 L234.notice=l234Plain(msg);
 try{l234Banner()}catch(e){}
 const now=Date.now();
 if(now-L234.lastToast>60000||L234.shown!==L234.notice){L234.lastToast=now;L234.shown=L234.notice;try{toast(L234.notice)}catch(e){}}
}
function l234ClearNotice(){L234.notice="";L234.reason="";L234.shown="";try{l234Banner()}catch(e){}}
function l234Cents(v){try{const n=l231FloorCents(v);return n===null?v:n}catch(e){return v}}
function l234Cloud(){try{return L43.last?JSON.parse(L43.last):null}catch(e){return null}}
function l234Same(a,b){try{return l231Compare(l224Value(a??0),l224Value(b??0))===0}catch(e){return Number(a)===Number(b)}}
function l234Sanitize(o){
 if(!o||typeof o!=="object"||!l43Sess())return o;
 try{if(typeof l231Settle==="function")l231Settle()}catch(e){}
 const cloud=l234Cloud();
 const floorIfNeeded=(cur,prev)=>{
  if(cloud&&l234Same(cur,prev))return cur;
  const p=l224Parts(cur??0);if(p&&p.scale>2)return l234Cents(cur??0);
  return cur;
 };
 o.money=floorIfNeeded(o.money,cloud&&cloud.money);
 o.bank=floorIfNeeded(o.bank,cloud&&cloud.bank);
 if(o.fii&&typeof o.fii==="object")o.fii.principal=floorIfNeeded(o.fii.principal,cloud&&cloud.fii&&cloud.fii.principal);
 if(Array.isArray(o.cdb)){
  const same=cloud&&JSON.stringify(o.cdb)===JSON.stringify(cloud.cdb||[]);
  if(!same)for(const q of o.cdb){if(q&&typeof q==="object")q.principal=floorIfNeeded(q.principal,q.principal)}
 }
 return o;
}
function l234Net(o){
 try{return l224Sum(["money","bank","fii","cdb","carry"].map(k=>l224Account(o,k)))}catch(e){return null}
}
function l234WouldReject(o){
 const cloud=l234Cloud();if(!cloud||!o)return "";
 try{
  for(const k of ["money","bank"]){
   if(!l234Same(o[k],cloud[k])){
    const p=l224Parts(o[k]);if(!p||p.n<0n||(p.scale>2)||Number(o[k])>90071992547409.91)return "UNSAFE_BRL_PRECISION";
   }
  }
  const before=l234Net(cloud),after=l234Net(o);
  if(before!=null&&after!=null&&l231Positive(l231Diff(after,before)))return "UNVERIFIED_BRL";
 }catch(e){}
 return "";
}
{const old=l43Json;l43Json=function(){
 try{if(typeof l231Settle==="function")l231Settle()}catch(e){}
 const j=old.apply(this,arguments);
 try{
  const o=JSON.parse(j);l234Sanitize(o);
  if(S&&typeof S==="object"){if(!l234Same(S.money,o.money))S.money=o.money;if(!l234Same(S.bank,o.bank))S.bank=o.bank}
  return JSON.stringify(o);
 }catch(e){return j}
}}
{const old=l43Err;l43Err=function(j,st){
 const m=String(j&&(j.msg||j.error_description||j.message||j.error)||"");
 if(/CD3_UPDATE_REQUIRED|CD3_L231_BLOCKED|UNSAFE_BRL_PRECISION|UNVERIFIED_BRL/i.test(m))return m;
 return old.apply(this,arguments);
}}
{const old=l43Up;l43Up=async function(force){
 if(L43.paused&&/CD3_L231_BLOCKED|CD3_UPDATE_REQUIRED|UNSAFE_BRL_PRECISION|UNVERIFIED_BRL/i.test(String(L43.msg||L234.reason||""))){
  l234Notice(L43.msg,L234.reason);return false;
 }
 try{
  if(l43Sess()&&typeof l231Settle==="function")l231Settle();
  const probe=JSON.parse(JSON.stringify({money:S.money,bank:S.bank,fii:S.fii,cdb:S.cdb,loan:S.loan,l214BankCarry:S.l214BankCarry,l82:S.l82}));
  l234Sanitize(probe);
  const why=l234WouldReject(probe);
  if(why){L43.paused=1;L43.st="err";L43.msg=why==="UNSAFE_BRL_PRECISION"?"UNSAFE_BRL_PRECISION":"CD3_L231_BLOCKED: "+why;l234Notice(L43.msg,why);return false}
 }catch(e){}
 const ok=await old.apply(this,arguments);
 if(ok)l234ClearNotice();
 else if(/CD3_SAVE_CONFLICT|CD3_ECONOMY_REVIEW|CD3_LOCAL_REVIEW|CD3_UPDATE_REQUIRED|CD3_L231_BLOCKED|UNSAFE_BRL_PRECISION|UNVERIFIED_BRL/i.test(String(L43.msg||"")))l234Notice(L43.msg);
 return ok;
}}
{const old=l43Flush;l43Flush=function(){
 try{
  const s=l43Sess();if(!s||L43.busy||L43.paused||window.CD3_L223_QUARANTINE||window.CD3_L223_RECOVERED||!l43Meta().at||Date.now()>=s.exp)return;
  if(typeof l231Settle==="function")l231Settle();
 }catch(e){}
 return old.apply(this,arguments);
}}
{const old=A.l43Now;A.l43Now=async function(){
 if(L43.paused&&/CD3_L231_BLOCKED|CD3_UPDATE_REQUIRED|UNSAFE_BRL_PRECISION|UNVERIFIED_BRL|CD3_ECONOMY_REVIEW|CD3_LOCAL_REVIEW/i.test(String(L43.msg||""))){
  l234Notice(L43.msg);try{R(1)}catch(e){}return;
 }
 return old.apply(this,arguments);
}}
{const old=step;step=function(dt,incomeFactor=1){
 if(typeof l231Strict==="function"&&l231Strict()){
  const before=S.money;
  const r=old.apply(this,arguments);
  try{if(typeof l231Settle==="function")l231Settle();else S.money=before}catch(e){}
  return r;
 }
 return old.apply(this,arguments);
}}
{const old=l91Renda;l91Renda=function(){if(typeof l231Strict==="function"&&l231Strict())return 0;return old.apply(this,arguments)}}
{const old=VW.sys;VW.sys=function(){
 const h=old.apply(this,arguments);
 if(!L234.notice)return h;
 return `<div class="card l234-card"><h2>☁️ Save da nuvem</h2><p>${esc(L234.notice)}</p><p class="rpg-hint">O jogo continua salvo neste aparelho. Recarregue a página para voltar à última cópia aceita na nuvem.</p></div>`+h;
}}
setTimeout(()=>{try{l234Banner()}catch(e){}},200);
try{L81_LOG.unshift(["Lote 234","29/12/2026","Aviso de save recusado e centavos no cliente","SAVE E CENTAVOS\n- O rastreio financeiro do Lote 231 passa a existir desde a abertura, sem erro de inicialização.\n- Com conta, a renda passiva local deixa de alterar o dinheiro; pagamentos continuam pelos painéis verificados.\n- Saldos alterados são gravados em centavos exatos. Saldos antigos que não mudaram permanecem iguais.\n- Se a nuvem recusar o save, o jogo explica o motivo em português e pede para recarregar. O aviso não se repete a todo instante.\n- Nenhum saldo histórico foi corrigido automaticamente. O bloqueio do servidor permanece igual."])}catch(e){}
