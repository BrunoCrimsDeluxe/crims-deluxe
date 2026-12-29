/* ===== Lote 241 · rebalanceamento pelo servidor ===== */
var L241={q:null,stamp:0};
function l241On(){return typeof l43Sess==="function"&&l43Sess()&&L241.q&&L241.q.enabled===true}
async function l241Refresh(){
 const s0=typeof l43Sess==="function"?l43Sess():null;if(!s0){L241.q=null;return null}
 try{
  const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l241_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L241.q=q;L241.stamp=Date.now()}
  return q;
 }catch(e){return L241.q}
}
async function l241Run(action,item){
 if(typeof l238Run!=="function")return null;
 const revWait=async()=>{for(let i=0;i<4;i++){if(!(typeof L43!=="undefined"&&L43.busy))break;await new Promise(r=>setTimeout(r,250*(i+1)))}};
 await revWait();
 const s=await l43Tok();
 const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
 try{
  if(!await l43Up(false)||L43.paused)throw Error("CD3_L232_REVISION");
  const r=await l43Fetch("/rest/v1/rpc/l241_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:l43Meta().at,p_action:action,p_amount:null,p_item:item==null?null:String(item)}});
  if(action==="l241_prestige"){
   if(r&&r.data&&typeof l238ApplyRestart==="function")l238ApplyRestart(r.data,r.revision);
   await l241Refresh();
   return r;
  }
  const snapshot=JSON.parse(JSON.stringify(S));
  if(!l232Patch(S,s,snapshot,r))return null;
  await l241Refresh();
  return r.outcome||{};
 }catch(e){toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):String(e.message||e)));return null}
}
if(typeof TUT!=="undefined"){
 TUT.forEach(t=>{
  if(t[0]==="wk")t[3]=()=>(S.st.wk||0)>=1||(typeof l22JobTurns==="function"&&l22JobTurns()>=5)||(L241.q&&Number(L241.q.jobs)>=5);
  if(t[0]==="biz")t[3]=()=>Object.values(S.biz||{}).some(x=>x>0)||!!(typeof L233!=="undefined"&&L233.q&&L233.q.assets&&Object.keys(L233.q.assets).length);
  if(t[0]==="job")t[3]=()=>!!(S.job&&(S.job.k||S.job.cur&&S.job.cur.length));
  if(t[0]==="org")t[3]=()=>!!S.org||!!S.l241OrgSeen;
 });
}
if(typeof A.org==="function"){const old=A.org;A.org=async function(){S.l241OrgSeen=1;try{save()}catch(e){}return old.apply(this,arguments)}}
if(typeof l39CrP==="function"){const old=l39CrP;l39CrP=function(i){if(typeof l241On==="function"&&l241On())return 0;return old(i)}}
if(typeof CR!=="undefined"){
 const tier=[[600,1000,1],[1200,2000,2],[2500,4000,4],[4000,6500,6],[6000,10000,9],[9000,15000,12],[12000,20000,15]];
 const map=[0,1,2,3,0,1,2,3,4,5,6,6];
 CR.forEach((c,i)=>{const t=tier[map[i]??6];if(!t)return;c[3]=t[0];c[4]=t[1];c[6]=t[2]});
}
if(typeof STORY!=="undefined"&&STORY[0]){
 STORY[0][2]="Conclua 3 expedientes na C.L.T. O servidor confere os turnos.";
 STORY[0][3]=()=>((typeof l22JobTurns==="function"?l22JobTurns():0)+(Number(L241.q&&L241.q.jobs)||0))>=75||(S.st.wk||0)>=3;
}
if(typeof A.story==="function"){const old=A.story;A.story=async function(){
 if(!l241On()||(S.ch|0)!==0)return old.apply(this,arguments);
 if(!STORY[0][3]())return toast("O servidor ainda não conferiu os 3 expedientes.");
 const out=await l241Run("l241_story","0");
 if(out){S.ch=out.ch;toast("Capítulo 1 pago pelo servidor: "+M(out.money)+".")}
}}
if(typeof A.pres==="function"){const old=A.pres;A.pres=async function(){
 if(typeof l43Sess==="function"&&l43Sess()){
  if(!L241.q)await l241Refresh();
  if(!L241.q){toast("O prestígio do servidor ainda não carregou. Tente de novo.");return}
  if(L241.q.enabled===false)return old.apply(this,arguments);
  if(!l241On()){toast("O prestígio do servidor ainda não carregou. Tente de novo.");return}
  if(!await uiConfirm("Prestígio reinicia este slot, exige R$ 3.000.000 de patrimônio no servidor e dá até +50% de renda. Continuar?"))return;
  const r=await l241Run("l241_prestige","pres");
  const out=r&&r.outcome;
  if(out)toast("Prestígio "+out.pres+" confirmado. Bônus de renda +"+Math.min(50,25*out.pres)+"%.");
  return;
 }
 return old.apply(this,arguments);
}}
function l241AchPay(name){
 const map={"Primeiro crime":"cr1","Ficha suja (25 crimes)":"cr25","Nível 5":"lv5","Nível 10":"lv10","Nível 20":"lv20","Nível 30":"lv30","Trabalhador (50 turnos)":"job50"};
 const key=map[name];
 if(!key||!L241.q||!L241.q.ach)return 0;
 return Number(L241.q.ach[key]||0);
}
if(typeof ACH!=="undefined"){ACH.forEach(a=>{if(a&&a.length>=3){a.l241old=a[2];}})}
function l241Relabel(){
 if(!l241On()||typeof ACH==="undefined")return;
 ACH.forEach(a=>{const pay=l241AchPay(a[0]);a[2]=pay});
}
if(typeof VW!=="undefined"&&typeof VW.met==="function"){const old=VW.met;VW.met=function(){l241Relabel();return old.apply(this,arguments)}}
if(typeof l238AchKey==="function"){const old=l238AchKey;l238AchKey=function(name){
 if(!l241On())return old.apply(this,arguments);
 const map={"Primeiro crime":"cr1","Ficha suja (25 crimes)":"cr25","Nível 5":"lv5","Nível 10":"lv10","Nível 20":"lv20","Nível 30":"lv30","Trabalhador (50 turnos)":"job50"};
 return map[name]||null;
}}
if(typeof l238GuitarAmt==="function"){l238GuitarAmt=function(){if(l241On())return 500;return typeof l26Dip==="function"&&l26Dip("mus")?10000:2000}}
if(typeof l240Refresh==="function"){const old=l240Refresh;l240Refresh=async function(force){
 let q=null;
 for(let i=0;i<4;i++){
  q=await old.call(this,true);
  if(q)return q;
  await new Promise(r=>setTimeout(r,400*Math.pow(2,i)));
 }
 return L240.q;
}}
try{
 const FII=0.0002;
 if(typeof FII_RATE!=="undefined"&&l241On()){}
}catch(e){}
try{l241Refresh().then(()=>{l241Relabel();if(typeof R==="function")R(1)})}catch(e){}

if(typeof l43Up==="function"){const old=l43Up;l43Up=async function(force){
 const ok=await old.apply(this,arguments);
 if(ok||!/CD3_L231_BLOCKED/i.test(String(L43.msg||"")))return ok;
 for(let i=0;i<3;i++){
  await new Promise(r=>setTimeout(r,800*Math.pow(2,i)));
  L43.paused=0;
  if(typeof l240Refresh==="function")await l240Refresh(true).catch(()=>null);
  const again=await old.call(this,true);
  if(again)return true;
  if(!/CD3_L231_BLOCKED/i.test(String(L43.msg||"")))return again;
 }
 return false;
}}
