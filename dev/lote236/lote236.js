/* ===== Lote 236 · prestígio, nível e ranking conferidos no servidor ===== */
var L236={q:null,stamp:0,busy:false,permit:false,notice:""};
function l236Online(){return typeof l232Online==="function"?l232Online():!!(typeof l43Sess==="function"&&l43Sess())}
function l236Why(e){
 const t=String(e&&(e.message||e.msg)||e||"");
 if(/PRESTIGE_NW/.test(t))return "O servidor recusou o prestígio: o patrimônio da cópia na nuvem ainda não chega a R$ 1.000.000.";
 if(/UNVERIFIED_PRESTIGE|PRESTIGE_RESET|PRESTIGE_DECREASE|CD3_L236_PRESTIGE/.test(t))return "A nuvem não aceitou este save porque o prestígio mudou sem a ação verificada. Recarregue a página para voltar à última cópia da nuvem.";
 if(/UNVERIFIED_LEVEL|LEVEL_DECREASE|INVALID_XP|XP_DECREASE|UNVERIFIED_INITIAL_PROGRESS|INVALID_PROGRESS/.test(t))return "A nuvem não aceitou este save porque o nível ou a experiência subiram além do que o tempo de jogo permite. Recarregue a página para voltar à última cópia da nuvem.";
 if(/MAINTENANCE/.test(t))return "A conferência de prestígio ainda não foi ligada no servidor. Tente de novo depois da publicação.";
 if(/REVISION|SAVE_CONFLICT/.test(t))return "Outro aparelho mudou o save. Em Sistema, escolha qual cópia manter.";
 if(/LOGIN|NO_SAVE/.test(t))return "Entre na conta e salve na nuvem antes de fazer prestígio.";
 return e&&e.net?"Sem conexão. O prestígio não foi confirmado.":"O servidor não confirmou o prestígio. A cópia da nuvem foi preservada.";
}
async function l236Refresh(force=false){
 const s0=typeof l43Sess==="function"?l43Sess():null;
 if(!s0){L236.q=null;return null}
 if(L236.busy||(!force&&Date.now()-L236.stamp<15000))return L236.q;
 L236.busy=true;
 try{
  const s=await l43Tok();if(!s||!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l236_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L236.q=q;L236.stamp=Date.now()}
  return q;
 }catch(e){L236.stamp=Date.now();return L236.q}
 finally{L236.busy=false}
}
function l236Cloud(){try{return L43.last?JSON.parse(L43.last):null}catch(e){return null}}
function l236WouldReject(o){
 const cloud=l236Cloud();if(!cloud||!o||!L236.q||L236.q.enabled!==true)return "";
 const bp=Math.floor(Number(cloud.pres)||0),ap=Math.floor(Number(o.pres)||0);
 const bl=Math.floor(Number(cloud.lv)||1),al=Math.floor(Number(o.lv)||1);
 if(ap<bp)return "PRESTIGE_DECREASE";
 if(ap>bp+1)return "UNVERIFIED_PRESTIGE";
 if(ap===bp+1&&!L236.permit)return "UNVERIFIED_PRESTIGE";
 if(ap===bp&&al<bl&&!(al===1&&(o.day|0)===1))return "LEVEL_DECREASE";
 return "";
}
{const old=typeof l234Plain==="function"?l234Plain:null;
 if(old)l234Plain=function(msg){
  const t=String(msg||"");
  if(/CD3_L236_|UNVERIFIED_PRESTIGE|UNVERIFIED_LEVEL|PRESTIGE_|LEVEL_DECREASE|INVALID_XP|INVALID_PROGRESS/i.test(t))return l236Why(t);
  return old(msg);
 };
}
{const old=l43Err;l43Err=function(j,st){
 const m=String(j&&(j.msg||j.error_description||j.message||j.error)||"");
 if(/CD3_L236_|UNVERIFIED_PRESTIGE|UNVERIFIED_LEVEL/i.test(m))return m;
 return old.apply(this,arguments);
}}
{const old=A.pres;A.pres=async function(){
 if(!l236Online())return old.apply(this,arguments);
 await l236Refresh(true);
 if(!L236.q||L236.q.enabled!==true)return old.apply(this,arguments);
 if(L236.busy)return toast("O prestígio já está sendo processado.");
 const before=S,session=l43Sess();
 if(nw()<1e6)return toast("Patrimônio mínimo: R$ 1.000.000");
 if(!await uiConfirm("Prestígio reinicia o jogo e dá +25% de renda para sempre. O servidor confere o patrimônio de R$ 1.000.000. Continuar?"))return;
 if(S!==before||((l43Sess()||{}).uid!==(session||{}).uid)||nw()<1e6)return toast("O jogo mudou durante a confirmação. Tente novamente.");
 try{
  if(!await l43Up(true)){if(typeof l234Notice==="function")l234Notice(L43.msg||"UNVERIFIED_PRESTIGE");else toast("Salve na nuvem antes de fazer prestígio.");return}
  const s=await l43Tok();if(!l207SameSession(s))return;
  const rev=l43Meta().at;if(!rev)return toast("Ainda não há save na nuvem.");
  const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
  const r=await l43Fetch("/rest/v1/rpc/l236_prestige",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:rev}});
  if(!r||!r.outcome)throw Error("CD3_L236_PRESTIGE");
  L236.permit=true;
  const prev=uiConfirm;uiConfirm=async()=>true;
  try{await old.apply(this,arguments)}finally{uiConfirm=prev}
  await l43Up(true);
  L236.permit=false;
 }catch(e){
  L236.permit=false;
  const msg=l236Why(e);
  L236.notice=msg;
  if(typeof l234Notice==="function")l234Notice(msg,String(e&&e.message||"CD3_L236_PRESTIGE"));
  else toast(msg);
 }
}}
{const old=l43Up;l43Up=async function(force){
 try{
  if(l236Online()&&L236.q&&L236.q.enabled===true){
   const probe=JSON.parse(JSON.stringify({pres:S.pres,lv:S.lv,day:S.day,xp:S.xp}));
   const why=l236WouldReject(probe);
   if(why){L43.paused=1;L43.st="err";L43.msg=why;if(typeof l234Notice==="function")l234Notice(why,why);return false}
  }
 }catch(e){}
 const ok=await old.apply(this,arguments);
 if(ok)L236.permit=false;
 else if(/CD3_L236_|UNVERIFIED_PRESTIGE|UNVERIFIED_LEVEL|PRESTIGE_|LEVEL_DECREASE/i.test(String(L43.msg||""))){
  if(typeof l234Notice==="function")l234Notice(L43.msg,L43.msg);
 }else if(!ok&&L236.q&&L236.q.enabled===true){
  const cloud=l236Cloud();
  if(cloud&&(((S.pres|0)>(cloud.pres|0))||((S.lv|0)>(cloud.lv|0)+2))){
   const why=(S.pres|0)>(cloud.pres|0)?"UNVERIFIED_PRESTIGE":"UNVERIFIED_LEVEL";
   L43.msg=why;if(typeof l234Notice==="function")l234Notice(why,why);
  }
 }
 return ok;
}}
if(typeof l43Flush==="function"){const old=l43Flush;l43Flush=function(){
 try{
  if(l236Online()&&L236.q&&L236.q.enabled===true&&l236WouldReject({pres:S.pres,lv:S.lv,day:S.day,xp:S.xp}))return;
 }catch(e){}
 return old.apply(this,arguments);
}}
setTimeout(()=>{try{l236Refresh(true)}catch(e){}},1600);
try{L81_LOG.unshift(["Lote 236","29/12/2026","Prestígio, nível e ranking conferidos","PROGRESSO ONLINE\n- Prestígio só sobe de 1 em 1, com patrimônio de R$ 1.000.000 conferido no servidor.\n- Nível não pode saltar além da experiência possível no tempo desde o último save aceito.\n- O ranking passa a ler o prestígio e o nível conferidos, não o número solto enviado pelo aparelho.\n- Contas atuais mantêm os valores que já tinham. Recusa de save reusa o aviso em português do Lote 234."])}catch(e){}
