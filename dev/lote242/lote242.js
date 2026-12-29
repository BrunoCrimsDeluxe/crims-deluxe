/* ===== Lote 242 · prêmios de minijogo pelo servidor ===== */
var L242={q:null,stamp:0};
function l242On(){return typeof l43Sess==="function"&&l43Sess()&&L242.q&&L242.q.enabled===true}
async function l242Refresh(){
 const s0=typeof l43Sess==="function"?l43Sess():null;if(!s0){L242.q=null;return null}
 try{
  const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l242_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L242.q=q;L242.stamp=Date.now()}
  return q;
 }catch(e){return L242.q}
}
async function l242Run(action,item,amount){
 if(!l242On())return null;
 const s=await l43Tok();
 const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
 try{
  if(!await l43Up(false)||L43.paused)throw Error("CD3_L232_REVISION");
  if(typeof L43!=="undefined")L43.busy=1;
  const r=await l43Fetch("/rest/v1/rpc/l242_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:l43Meta().at,p_action:action,p_amount:amount==null?null:amount,p_item:item==null?null:String(item)}});
  const snapshot=JSON.parse(JSON.stringify(S));
  if(typeof l232Patch==="function"&&!l232Patch(S,s,snapshot,r))return null;
  await l242Refresh();
  const out=r.outcome||{};
  if(out.cap&&!(Number(out.money)>0))toast("O teto diário dos minijogos já foi atingido. Volte amanhã.");
  else if(Number(out.money)>0)toast("Prêmio do servidor: "+M(out.money)+".");
  return out;
 }catch(e){
  const msg=String(e&&e.message||e);
  if(/CD3_L238_CAP/.test(msg))toast("O teto diário dos minijogos já foi atingido. Volte amanhã.");
  else toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):msg));
  return null;
 }finally{if(typeof L43!=="undefined")L43.busy=0}
}
if(typeof rpgVictory==="function"){const old=rpgVictory;rpgVictory=function(h,tot){
 if(!l242On())return old.apply(this,arguments);
 const b=S.rpg&&S.rpg.battle,tier=Math.max(1,Math.min(5,Math.ceil(((b&&b.enemy&&b.enemy.lv)||1)/4)));
 const r=old.apply(this,arguments);
 l242Run("l242_rpg",String(tier)).then(out=>{if(out&&out.cards){}});
 return r;
}}
if(typeof l22Reward==="function"){const old=l22Reward;l22Reward=function(k,q){
 if(!l242On())return old.apply(this,arguments);
 l242Run("l242_mini",k);
 return "O servidor confirma o prêmio desta atividade.";
}}
if(typeof A.l85MaChest==="function"){const old=A.l85MaChest;A.l85MaChest=async function(){
 if(!l242On())return old.apply(this,arguments);
 await l242Run("l242_chest","chest").then(out=>{
  if(!out)return;
  try{const Z=l85MaDay();Z.chest=1}catch(e){}
  const cards=out.cards||[];
  toast("Baú do servidor: "+(cards[0]?"carta "+cards[0]+" · ":"")+(Number(out.money)>0?M(out.money):"sem dinheiro hoje"));
  try{R(1)}catch(e){}
 });
}}
if(typeof A.l85MaClaim==="function"){const old=A.l85MaClaim;A.l85MaClaim=function(i){
 if(!l242On())return old.apply(this,arguments);
 const Z=l85MaDay(),m=Z.m[+i];if(!m||Z.ok[i])return;if(l85MaProg(m)<m.n)return toast("Missão ainda não concluída.");
 l242Run("l242_mission",String(+i)).then(out=>{if(out){Z.ok[i]=1;try{R(1)}catch(e){}}});
}}
if(typeof A.maPack==="function"){const old=A.maPack;A.maPack=async function(k){
 if(!l242On())return old.apply(this,arguments);
 const out=await l242Run("l242_pack",k);
 if(out&&out.cards&&typeof maPackShow==="function")maPackShow(["srv","🃏","Pacote do servidor"],out.cards);
}}
if(typeof A.cgBuy==="function"){const old=A.cgBuy;A.cgBuy=function(){
 if(!l242On())return old.apply(this,arguments);
 l242Run("l242_pack","bas");
}}
["bj","sin","rol"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;if(!old)return;
 A[name]=function(b){
  if(!l242On())return old.apply(this,arguments);
  const stake=Math.max(100,Math.min(1000,Math.floor(Number(b)||100)));
  l242Run("l242_casino",name,stake);
 };
});
if(typeof l190BbEnd==="function"){const old=l190BbEnd;l190BbEnd=function(g){
 const r=old.apply(this,arguments);
 if(l242On()&&g&&!g.online&&g.score&&g.score[0]>g.score[1])l242Run("l242_bball","win");
 return r;
}}
if(typeof A.fight==="function"){const old=A.fight;A.fight=function(){
 if(!l242On())return old.apply(this,arguments);
 l242Run("l242_fight","fight");
}}
if(typeof A.story==="function"){const old=A.story;A.story=async function(){
 if(!l242On()||(S.ch|0)<1)return old.apply(this,arguments);
 const i=S.ch|0,t=typeof STORY!=="undefined"?STORY[i]:null;
 if(!t||!t[3]())return toast("Objetivo pendente.");
 const out=await l242Run("l242_story",String(i));
 if(out){S.ch=i+1;toast("Capítulo pago pelo servidor: "+M(out.money||0)+".")}
}}
try{l242Refresh()}catch(e){}
