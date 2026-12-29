/* ===== Lote 242 · prêmios de minijogo pelo servidor ===== */
var L242={q:null,stamp:0,names:{f1:"Diabrete de Brasa",f2:"Lobo Flamejante",f3:"Elemental de Magma",f4:"Dragão Rubro"}};
function l242On(){return typeof l43Sess==="function"&&l43Sess()&&L242.q&&L242.q.enabled===true}
function l242CardName(id){try{if(typeof MA_ID!=="undefined"&&MA_ID[id])return MA_ID[id][1]}catch(e){}return L242.names[id]||"carta"}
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
 const owner=S,s=await l43Tok();
 const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
 let locked=false;
 try{
  if(!await l43Up(false)||L43.paused)throw Error("CD3_L232_REVISION");
  if(typeof L43!=="undefined"){L43.busy=1;locked=true}
  const r=await l43Fetch("/rest/v1/rpc/l242_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:l43Meta().at,p_action:action,p_amount:amount==null?null:amount,p_item:item==null?null:String(item)}});
  const snapshot=JSON.parse(JSON.stringify(owner));
  if(typeof l232Patch==="function"&&!l232Patch(owner,s,snapshot,r)){
   if(typeof l232Same==="function"&&l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg="Pagamento registrado; confira o save oficial."}
   toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");
   return null;
  }
  await l242Refresh();
  return r.outcome||{};
 }catch(e){
  const msg=String(e&&e.message||e);
  if(/CD3_L242_CLAIMED/.test(msg))toast("Isso já foi recebido hoje.");
  else if(/CD3_L238_CAP/.test(msg))toast("O teto diário dos minijogos já foi atingido. Volte amanhã.");
  else toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):msg));
  return null;
 }finally{if(locked&&typeof L43!=="undefined")L43.busy=0}
}
async function l242Start(kind,amount){
 const out=await l242Run("l242_start",kind,amount);
 return !!out;
}
async function l242Finish(kind,item){
 const out=await l242Run(kind==="pool"||kind==="bj"||kind==="rol"?"l242_casino":kind==="rpg"?"l242_rpg":kind==="bball"?"l242_bball":kind==="fight"?"l242_fight":["pesca","runa","arco","bau","exp"].includes(kind)?"l242_mini":"l242_play", item||kind);
 if(!out)return null;
 if(out.lost)toast("Você perdeu esta partida.");
 else if(Number(out.money)>0)toast("Prêmio do servidor: "+M(out.money)+".");
 return out;
}
async function l242Play(kind,item){
 if(!await l242Start(kind))return null;
 await new Promise(r=>setTimeout(r,3100));
 return l242Finish(kind,item);
}
if(typeof A.l85MaChest==="function"){A.l85MaChest=async function(){
 if(!l242On())return;
 const out=await l242Run("l242_chest","chest");
 if(!out)return;
 try{l85MaDay().chest=1}catch(e){}
 const card=(out.cards||[])[0];
 toast("Baú: "+(card?l242CardName(card)+" · ":"")+(Number(out.money)>0?M(out.money):"sem dinheiro hoje"));
 try{R(1)}catch(e){}
}}
if(typeof A.l85MaClaim==="function"){const old=A.l85MaClaim;A.l85MaClaim=function(i){
 if(!l242On())return old.apply(this,arguments);
 const Z=l85MaDay(),m=Z.m[+i];if(!m||Z.ok[i])return;if(l85MaProg(m)<m.n)return toast("Missão ainda não concluída.");
 l242Run("l242_mission",String(+i)).then(out=>{if(out){Z.ok[i]=1;try{R(1)}catch(e){}}});
}}
if(typeof A.maPack==="function"){A.maPack=async function(k){
 if(!l242On())return;
 const p=typeof MA_PACKS!=="undefined"?MA_PACKS.find(x=>x[0]===k):null;if(!p)return;
 if(!await uiConfirm("Comprar "+p[2]+" por "+M(p[3])+"?\n\n"+p[4]+"."))return;
 const out=await l242Run("l242_pack",k);
 if(!out)return;
 try{MAS().pk=(MAS().pk||0)+1}catch(e){}
 if(out.cards&&typeof maPackShow==="function")maPackShow(p,out.cards);
}}
if(typeof A.l82Pack==="function"){A.l82Pack=async function(p){
 if(!l242On())return;
 const [k,ns]=String(p).split("|"),n=Math.max(1,Math.min(100,Math.floor(+ns||1)));
 const pk=MA_PACKS.find(x=>x[0]===k);if(!pk)return;
 if(!await uiConfirm("Comprar "+n+" × "+pk[2]+" por "+M(pk[3]*n)+ "?"))return;
 const out=await l242Run("l242_pack",k+"|"+n,n);
 if(!out)return;
 try{MAS().pk=(MAS().pk||0)+n}catch(e){}
 if(out.cards&&typeof maPackShow==="function")maPackShow(pk,out.cards);
}}
if(typeof A.bj==="function"){A.bj=async function(){
 if(!l242On())return;
 const stake=Math.max(100,Math.min(1000,Math.floor(Number(typeof l15Bet==="function"?l15Bet():S.cb)||100)));
 if(!await l242Start("bj",stake))return;
 S.bj={b:stake,p:[1,10],d:[10,7],done:0,m:"Mesa aberta. O servidor decide o resultado."};
 await new Promise(r=>setTimeout(r,3100));
 const out=await l242Finish("bj");
 if(S.bj){S.bj.done=1;S.bj.m=out&&out.win?"Você ganhou.":"Você perdeu."}
 try{R(1)}catch(e){}
}}
if(typeof A.rol==="function"){A.rol=async function(c){
 if(!l242On())return;
 const stake=Math.max(100,Math.min(1000,Math.floor(Number(typeof l15Bet==="function"?l15Bet():S.cb)||100)));
 if(!await l242Start("rol",stake))return;
 S.cm="🎡 A roleta está girando…";try{R(1)}catch(e){}
 await new Promise(r=>setTimeout(r,3100));
 const out=await l242Finish("rol");
 S.cm=out&&out.win?"🎡 Roleta: você ganhou.":"🎡 Roleta: você perdeu.";
 try{R(1)}catch(e){}
}}
if(typeof A.story==="function"){const old=A.story;A.story=async function(){
 if(!l242On()||(S.ch|0)<1)return old.apply(this,arguments);
 const i=S.ch|0,t=typeof STORY!=="undefined"?STORY[i]:null;
 if(!t||!t[3]())return toast("Objetivo pendente.");
 const out=await l242Run("l242_story",String(i));
 if(out)toast("Capítulo pago pelo servidor: "+M(out.money||0)+".");
}}
if(typeof toast==="function"){const old=toast;toast=function(m){
 if(l242On()&&/não validado pelo servidor|pagamento suspenso/i.test(String(m||"")))return;
 return old.apply(this,arguments);
}}
function l242AfterLogin(){try{l242Refresh()}catch(e){}}
if(typeof A.l43In==="function"){const old=A.l43In;A.l43In=async function(){const r=await old.apply(this,arguments);l242AfterLogin();return r}}
if(typeof A.l43New==="function"){const old=A.l43New;A.l43New=async function(){const r=await old.apply(this,arguments);l242AfterLogin();return r}}
try{l242Refresh()}catch(e){}
