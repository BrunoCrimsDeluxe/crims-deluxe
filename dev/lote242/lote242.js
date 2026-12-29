/* ===== Lote 242 · prêmios de minijogo pelo servidor ===== */
var L242={q:null,stamp:0,busy:0,open:{},names:{f1:"Diabrete de Brasa",f2:"Lobo Flamejante",f3:"Elemental de Magma",f4:"Dragão Rubro"}};
function l242On(){return typeof l43Sess==="function"&&l43Sess()&&L242.q&&L242.q.enabled===true}
function l242CardName(id){try{if(typeof MA_ID!=="undefined"&&MA_ID[id])return MA_ID[id][1]}catch(e){}return L242.names[id]||"carta"}
function l242Lv(){return Math.max(1,(typeof S!=="undefined"&&S.lv)||1)}
function l242Shown(kind,tier){
 const lv=l242Lv();
 if(kind==="fight"&&L242.q&&L242.q.fight!=null)return Number(L242.q.fight);
 if((kind==="pesca"||kind==="runa"||kind==="arco"||kind==="bau"||kind==="exp")&&L242.q&&L242.q.mini!=null)return Number(L242.q.mini);
 if(kind==="bball"&&L242.q&&L242.q.bball!=null)return Number(L242.q.bball);
 if(L242.q&&L242.q.play!=null&&["map","xray","hex","police","army","deliver","dungeon","temple","button","bank","gates","alien"].includes(kind))return Number(L242.q.play);
 if(["pesca","runa","arco","bau","exp"].includes(kind))return Math.min(1200,500+40*(lv-1));
 if(kind==="bball")return Math.min(1500,800+30*lv);
 if(kind==="rpg"){const t=Math.max(1,Math.min(5,tier||1));return Math.min(1500,300+40*lv+80*t)}
 if(kind==="chest")return 300;
 if(kind==="mission")return 400;
 if(kind==="story")return Math.min(1500,500+50*Math.max(1,tier||1));
 return Math.min(1500,300+40*(lv-1));
}
function l242SellCap(it){const raw=Math.round(((it&& (it.price|| (typeof rpgItemValue==="function"?rpgItemValue(it):0)))||0)*0.4);return Math.min(400,Math.max(20,raw||40))}
function l242Wait(kind){return kind==="bball"?20100:kind==="pool"?8100:kind==="rpg"?5100:3100}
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
 if(L242.busy){await new Promise(r=>setTimeout(r,400));if(L242.busy){toast("Aguarde o pagamento em andamento.");return null}}
 if(typeof L43!=="undefined"&&L43.busy){await new Promise(r=>setTimeout(r,400));if(L43.busy){toast("Aguarde o salvamento em andamento.");return null}}
 const owner=S,s=await l43Tok();
 const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
 let locked=false;
 L242.busy=1;
 try{
  if(!await l43Up(false)||L43.paused)throw Error("CD3_L232_REVISION");
  if(typeof L43!=="undefined"){L43.busy=1;locked=true}
  const rev=l43Meta().at;if(!rev)throw Error("CD3_L232_NO_SAVE");
  const r=await l43Fetch("/rest/v1/rpc/l242_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:rev,p_action:action,p_amount:amount==null?null:amount,p_item:item==null?null:String(item)}});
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
  else if(/CD3_L232_COOLDOWN/.test(msg))toast("Aguarde um pouco antes de jogar de novo.");
  else if(/CD3_L233_NOT_READY/.test(msg))toast("A partida ainda não pode ser paga. Jogue até o fim.");
  else toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):msg));
  return null;
 }finally{if(locked&&typeof L43!=="undefined")L43.busy=0;L242.busy=0}
}
async function l242Start(kind,amount){
 const out=await l242Run("l242_start",kind,amount);
 if(out)L242.open[String(kind).split("|")[0]]=Date.now();
 return !!out;
}
async function l242Finish(kind,item,won){
 const key=String(kind).split("|")[0];
 const started=L242.open[key]||0;
 const need=l242Wait(key);
 const left=need-(Date.now()-started);
 if(started&&left>0)await new Promise(r=>setTimeout(r,left));
 const action=key==="pool"||key==="bj"||key==="rol"?"l242_casino":key==="rpg"?"l242_rpg":key==="bball"?"l242_bball":key==="fight"?"l242_fight":["pesca","runa","arco","bau","exp"].includes(key)?"l242_mini":"l242_play";
 const winFlag=won==null?1:(won?1:0);
 const out=await l242Run(action, item||kind, winFlag);
 delete L242.open[key];
 if(!out)return null;
 if(out.refund)toast("A aposta voltou: o teto diário encheu no meio da partida.");
 else if(out.lost)toast("Você perdeu esta partida.");
 else if(Number(out.money)>0)toast("Prêmio do servidor: "+M(out.money)+".");
 else if(out.win)toast("Partida registrada. O teto diário já estava cheio.");
 return out;
}
async function l242Play(kind,item,won){
 if(!L242.open[String(kind).split("|")[0]]){
  if(!await l242Start(kind))return null;
 }
 return l242Finish(kind,item,won);
}
function l242Legacy(name){
 const fn=A[name];
 return fn;
}

if(typeof A.l85MaChest==="function"){const oldChest=A.l85MaChest;A.l85MaChest=async function(){
 if(!l242On())return oldChest.apply(this,arguments);
 if(L242.q&&L242.q.chest)return toast("O baú de hoje já foi aberto. Volte amanhã.");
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
if(typeof A.maPack==="function"){const oldPack=A.maPack;A.maPack=async function(k){
 if(!l242On())return oldPack.apply(this,arguments);
 const p=typeof MA_PACKS!=="undefined"?MA_PACKS.find(x=>x[0]===k):null;if(!p)return;
 if(!await uiConfirm("Comprar "+p[2]+" por "+M(p[3])+"?\n\n"+p[4]+"."))return;
 const out=await l242Run("l242_pack",k);
 if(!out)return;
 try{MAS().pk=(MAS().pk||0)+1}catch(e){}
 try{if(out.cards&&typeof maPackShow==="function")maPackShow(p,out.cards.filter(id=>typeof MA_ID==="undefined"||MA_ID[id]))}catch(e){toast("Pacote aberto. As cartas já estão na coleção.")}
}}
if(typeof A.l82Pack==="function"){const oldBulk=A.l82Pack;A.l82Pack=async function(p){
 if(!l242On())return oldBulk.apply(this,arguments);
 const [k,ns]=String(p).split("|"),n=Math.max(1,Math.min(100,Math.floor(+ns||1)));
 const pk=MA_PACKS.find(x=>x[0]===k);if(!pk)return;
 if(!await uiConfirm("Comprar "+n+" × "+pk[2]+" por "+M(pk[3]*n)+ "?"))return;
 const out=await l242Run("l242_pack",k+"|"+n,n);
 if(!out)return;
 try{MAS().pk=(MAS().pk||0)+n}catch(e){}
 try{if(out.cards&&typeof maPackShow==="function")maPackShow(pk,out.cards.filter(id=>typeof MA_ID==="undefined"||MA_ID[id]))}catch(e){toast("Pacotes abertos. As cartas já estão na coleção.")}
}}
if(typeof A.bj==="function"){const oldBj=A.bj;A.bj=async function(){
 if(!l242On())return oldBj.apply(this,arguments);
 const stake=Math.max(100,Math.min(1000,Math.floor(Number(typeof l15Bet==="function"?l15Bet():S.cb)||100)));
 if(!await l242Start("bj",stake))return;
 S.bj={b:stake,p:[1,10],d:[10,7],done:0,m:"Mesa aberta. O servidor decide o resultado."};
 try{R(1)}catch(e){}
 const out=await l242Finish("bj");
 if(S.bj){
  S.bj.done=1;
  if(out&&out.cards_p&&out.cards_p.length)S.bj.p=out.cards_p.map(Number);
  if(out&&out.cards_d&&out.cards_d.length)S.bj.d=out.cards_d.map(Number);
  S.bj.m=out&&out.refund?"Aposta devolvida.":out&&out.win?"Você ganhou "+M(out.money)+".":"Você perdeu.";
 }
 try{R(1)}catch(e){}
}}
if(typeof A.rol==="function"){const oldRol=A.rol;A.rol=async function(c){
 if(!l242On())return oldRol.apply(this,arguments);
 const stake=Math.max(100,Math.min(1000,Math.floor(Number(typeof l15Bet==="function"?l15Bet():S.cb)||100)));
 const bet=c==="z"||c==="b"||c==="r"?c:"r";
 if(!await l242Start("rol|"+bet,stake))return;
 S.cm="🎡 A roleta está girando…";try{R(1)}catch(e){}
 const out=await l242Finish("rol");
 const n=out&&out.wheel!=null?out.wheel:"?";
 const col=out&&out.color==="z"?"verde":out&&out.color==="b"?"preto":"vermelho";
 S.cm=out&&out.refund?"🎡 Roleta: aposta devolvida.":"🎡 Roleta: "+n+" ("+col+") — "+(out&&out.win?"você ganhou "+M(out.money):"você perdeu.");
 try{R(1)}catch(e){}
}}
if(typeof A.story==="function"){const old=A.story;A.story=async function(){
 if(!l242On()||(S.ch|0)<1)return old.apply(this,arguments);
 const i=S.ch|0,t=typeof STORY!=="undefined"?STORY[i]:null;
 if(!t||!t[3]())return toast("Objetivo pendente.");
 const out=await l242Run("l242_story",String(i));
 if(!out)return;
 try{
  const P=typeof l104HPrize==="function"?l104HPrize(i):null;
  if(P&&P.it){const its=i===19?[["w","rpg"],["v","c6"]]:[P.it[0]];its.forEach(([k,id])=>{const own=k==="w"?S.w:S.v;if(own&&!own.includes(id))own.push(id)})}
  S.hp=100;S.en=100;
 }catch(e){}
 toast("Capítulo pago pelo servidor: "+M(out.money||0)+".");
 try{save()}catch(e){}
}}

function l242PayText(kind,tier){return M(l242Shown(kind,tier))}

if(typeof l52BfEnd==="function"){const old=l52BfEnd;l52BfEnd=function(k){
 if(k==="win"&&l242On()){
  const G=L52BF;if(!G)return;
  clearInterval(G.iv);G.st="end";G.res=k;
  const prize=l242Shown("fight");
  l242Play("fight",null,1).then(out=>{
   const paid=out&&Number(out.money)>0?Number(out.money):prize;
   log("🍺 Briga de bar: você venceu "+G.rv[1]+"! +"+M(paid)+" e +5 de respeito.");
   try{l52BfDraw()}catch(e){}
  });
  l52Bf().bfw=(l52Bf().bfw||0)+1;
  try{save()}catch(e){}
  l52BfDraw();
  return;
 }
 return old.apply(this,arguments);
}}
if(typeof l52BfAct==="function"){const old=l52BfAct;l52BfAct=function(a){
 if(a==="go"&&l242On()){l242Start("fight")}
 return old.apply(this,arguments);
}}
if(typeof l52BfDraw==="function"){const old=l52BfDraw;l52BfDraw=function(){
 old.apply(this,arguments);
 if(!l242On()||!L52BF||!L52BF.el)return;
 const prize=l242PayText("fight");
 L52BF.el.innerHTML=L52BF.el.innerHTML.replace(/R\$\s*25\.000|R\$\s*25000/g,prize).replace(/\+R\$[^<]*25[^<]*/g,"+"+prize);
}}

if(typeof baiFightDo==="function"){const old=baiFightDo;baiFightDo=function(id,why){
 if(!l242On())return old.apply(this,arguments);
 const n=baiNpc(id),s=baiS(id),me=baiFightPow()+rnd(0,18),him=n.pw+rnd(0,18),win=me>=him;s.fight=S.day;s.h=clamp(s.h-(win?2:1),0,10);S.heat=clamp((S.heat||0)+4,0,100);
 const prize=l242Shown("fight");
 if(win){gain(25);L17().bai.log.unshift("👊 Venceu "+n.n+" ("+why+") · prêmio "+M(prize)+".");toast("👊 Você venceu a briga! O servidor paga "+M(prize)+".");l242Play("fight",null,1)}
 else{hurt(Math.round(rnd(12,30)));L17().bai.log.unshift("🤕 Perdeu para "+n.n+" ("+why+").");toast("🤕 "+n.n+" levou a melhor.")}
 L17().bai.log=L17().bai.log.slice(0,8);const B_=L17().bai;if(B_.partner&&B_.partner.id===n.id){B_.partner=null;log("💔 "+n.n+" terminou com você depois da briga.")}if(B_.staff.includes(n.id)){B_.staff=B_.staff.filter(x=>x!==n.id);log("💼 "+n.n+" pediu demissão depois da briga.")}
}}

if(typeof l22Reward==="function"){const old=l22Reward;l22Reward=function(k,q){
 if(!l242On())return old.apply(this,arguments);
 const h=rpgActive();if(!h)return "Sem herói ativo.";
 q=clamp(q,0,1);const lv=h.lv||1,xp=Math.round((25+lv*7)*(.3+q*1.4)),g=l242Shown(k);
 try{grantHeroXp(h,xp)}catch(e){}
 l242Play(k,null,1);
 let it=null;if(q>=.75&&Math.random()<.5+q*.3){try{it=generateClassItem(h.classKey,lv+(q>=.95?2:0),q>=.95?2:1);S.rpg.inventory.push(it);try{rpgBagOverflow()}catch(e){}}catch(e){it=null}}
 let sh=0;if(q>=.5){sh=Math.round(q*4);try{L7().shards+=sh}catch(e){sh=0}}
 const nm=L22_ATIV.find(x=>x[0]===k)[2];log(`🎯 ${nm}: +${M(g)}, +${xp} XP para ${h.name}${it?" e "+it.name:""}.`);try{save()}catch(e){}
 return `+${M(g)} · +${xp} XP para ${esc(h.name)}${sh?` · +${sh} 🔷`:""}${it?`<br>🎁 Item: <b>${esc(it.name)}</b> (${esc(it.rarity)})`:""}`;
}}
if(typeof A.l22Ativ==="function"){const old=A.l22Ativ;A.l22Ativ=function(k){
 if(l242On())l242Start(k);
 return old.apply(this,arguments);
}}

if(typeof rpgBattleStart==="function"){const old=rpgBattleStart;rpgBattleStart=function(){
 const ok=old.apply(this,arguments);
 if(ok&&l242On())l242Start("rpg");
 return ok;
}}
if(typeof rpgVictory==="function"){const old=rpgVictory;rpgVictory=function(h,tot){
 const before=S.money;
 old.apply(this,arguments);
 if(!l242On())return;
 const b=S.rpg&&S.rpg.lastResult;
 const tier=b&&b.enemy?Math.max(1,Math.min(5,Math.ceil((b.enemy.lv||1)/4))):1;
 const prize=l242Shown("rpg",tier);
 if(S.rpg&&S.rpg.lastResult&&S.rpg.lastResult.logs)S.rpg.lastResult.logs=S.rpg.lastResult.logs.map(x=>String(x).replace(/\+\s*R\$\s*[\d\.]+/g,"+"+M(prize)));
}}

if(typeof l190BbStartMatch==="function"){const old=l190BbStartMatch;l190BbStartMatch=function(){
 const r=old.apply(this,arguments);
 if(l242On())l242Start("bball");
 return r;
}}
if(typeof l190BbEnd==="function"){const old=l190BbEnd;l190BbEnd=function(g){
 if(l242On()&&g&&!g.online){
  const win=g.score[0]>g.score[1];
  const already=!!g.paid;
  old.apply(this,arguments);
  if(!already&&win){const prize=l242Shown("bball");g.msg=`Vitória ${g.score[0]}×${g.score[1]} · +${M(prize)}`}
  if(!already&&!win&&L242.open.bball)l242Finish("bball",null,0);
  return;
 }
 return old.apply(this,arguments);
}}

if(typeof l208New==="function"){const old=l208New;l208New=function(){
 return old.apply(this,arguments);
}}
if(typeof l208Settle==="function"){const old=l208Settle;l208Settle=function(g){
 if(l242On()&&g&&g.on&&g.state&&g.state.winner!==null){
  const win=g.state.winner===0;
  g.on=false;g.res=win?"win":"lose";
  const stake=Math.max(100,Math.min(1000,Math.floor(Number(g.bet)||100)));
  const prize=Math.round(stake*1.9);
  l242Finish("pool",null,win).then(()=>{});
  log(win?"🎱 Sinuca: vitória · "+M(prize):"🎱 Sinuca: fim da partida.");
  try{l22CampRes("sin",g.res,0)}catch(e){}
  return;
 }
 return old.apply(this,arguments);
}}

if(typeof l142Win==="function"){const old=l142Win;l142Win=function(f){
 if(!l242On())return old.apply(this,arguments);
 const st=l142St(),tier=f.T[1],prize=l242Shown("map"),xp=10+tier*8;
 l242Play("map",null,1);S.res=(S.res||0)+tier;st.k=(st.k||0)+1;
 f.dead=Date.now()+(f.ty==="chefe"?8:3)*60000;
 l142Fx({k:"num",x:f.x,y:f.y-90,s:`+${M(prize)}`,c:"#7dff9b",life:1.4});l142Fx({k:"poof",x:f.x,y:f.y-20,life:.6});
 l141Msg(`${f.T[2]?"🏹":"👊"} ${f.T[0]} derrotado! +${M(prize)} · +${xp} XP${f.T[2]?" (couro vendido)":""}`,2600);
 try{log(`👊 Venceu ${f.T[0]} no mapa: +${M(prize)}.`)}catch(e){}try{save()}catch(e){}
}}
if(typeof l144MWin==="function"){const old=l144MWin;l144MWin=function(){
 if(!l242On())return old.apply(this,arguments);
 const st=l144St(),m=st.ms;if(!m)return;st.ms=null;st.mc=(st.mc||0)+1;
 const prize=l242Shown("map");
 l242Play("map",null,1);try{gain(m.xp)}catch(e){}if(m.ty==="fuga")S.heat=Math.max(0,l144Heat()-20);
 l141Msg(`✅ Missão cumprida: ${L144_MT[m.ty][1]}! +${M(prize)} · +${m.xp} XP`,4000);try{log(`✅ Missão no mapa (${L144_MT[m.ty][1]}): +${M(prize)}.`)}catch(e){}try{save()}catch(e){}
}}
if(typeof l144Accept==="function"){const old=l144Accept;l144Accept=function(id){
 if(l242On())l242Start("map");
 return old.apply(this,arguments);
}}

if(typeof rpgStory==="undefined"&&typeof A.rpgStory==="function"){}
if(typeof A.rpgStory==="function"){const old=A.rpgStory;A.rpgStory=function(){
 if(!l242On())return old.apply(this,arguments);
 const R=rpgState(),ch=RPG_STORY[R.ch];if(!ch)return;
 const ok=ch.boss?!!R.bossWon[R.ch]:ch.c();if(!ok)return toast("Objetivo do capítulo ainda pendente.");
 const prize=l242Shown("temple");
 l242Play("temple",null,1).then(out=>{if(!out)return;R.ch++;rpgNarrate(`📜 Mestre: "${ch.t} concluído! O grupo recebe ${M(prize)}."`);log(`📜 Templo: ${ch.t} concluído · +${M(prize)}.`);const nx=RPG_STORY[R.ch];if(nx)rpgNarrate(`🎲 Mestre: "${nx.n}"`);try{R(1)}catch(e){}});
}}

if(typeof A.dunDoor==="function"){const old=A.dunDoor;A.dunDoor=function(k){
 if(!l242On()||k!=="gold")return old.apply(this,arguments);
 const L=L7();if(!L.door||!L.door.includes(k))return;L.door=null;
 const prize=l242Shown("dungeon");
 l242Play("dungeon",null,1);toast("+"+M(prize));
}}

if(typeof l36MgEnd==="function"){const old=l36MgEnd;l36MgEnd=function(){
 if(!l242On())return old.apply(this,arguments);
 const G=L36MG;if(!G||G.done)return;G.done=true;cancelAnimationFrame(G.raf);
 const prize=G.pts>0?l242Shown("xray"):0,M_=L36().air.mg;
 if(G.pts>0)l242Play("xray",null,1);
 if(G.pts>(M_.best||0))M_.best=G.pts;
 log(`🧳 Raio-X: ${G.pts} apreensão(ões) · +${M(prize)}.`);save();
 const box=G.el.querySelector(".l36-mgbox");box.innerHTML=`<div class="l36-mgend"><span>${G.pts>=15?"🏆":G.pts>=6?"👮":"🧳"}</span><b>Fim do turno</b><p>${G.pts} ponto(s) de apreensão · recompensa <strong>${M(prize)}</strong></p><small>Recorde: ${M_.best} · partidas hoje: ${l36MgLeft()}/${L36_MG_DAY}</small><button class="y l36-mgok">Fechar</button></div>`;
 box.querySelector(".l36-mgok").onclick=()=>{G.el.remove();L36MG=null;R(1)};
}}
if(typeof A.l36MgGo==="function"){const old=A.l36MgGo;A.l36MgGo=function(){if(l242On())l242Start("xray");return old.apply(this,arguments)}}
if(typeof l36MgCard==="function"){const old=l36MgCard;l36MgCard=function(){
 let h=old.apply(this,arguments);
 if(l242On())h=h.replace(/Por apreensão<\/small><b>[^<]*<\/b>/,"Por turno</small><b>"+l242PayText("xray")+"</b>");
 return h;
}}

if(typeof l114MgEnd==="function"){const old=l114MgEnd;l114MgEnd=function(){
 if(!l242On())return old.apply(this,arguments);
 const G=L114MG;if(!G||G.done)return;G.done=true;cancelAnimationFrame(G.raf);
 const L=L114(),M_=L.mg,prize=G.pts>0?l242Shown("gates"):0;
 if(G.pts>0)l242Play("gates",null,1);
 if(G.pts>(M_.best||0))M_.best=G.pts;const sb=Math.min(10,Math.floor(G.pts/3));L.sat=clamp(L.sat+sb,0,100);
 log(`🛫 Portões de embarque: ${G.pts} ponto(s) · +${M(prize)}.`);save();
 const box=G.el.querySelector(".l114-mgbox");box.innerHTML=`<div class="l36-mgend"><span>${G.pts>=25?"🏆":G.pts>=10?"🛫":"🧳"}</span><b>Fim do turno</b><p>${G.pts} ponto(s) · recompensa <strong>${M(prize)}</strong> · satisfação +${sb}</p><small>Recorde: ${M_.best} · partidas hoje: ${l114MgLeft()}/3</small><button class="y l114-mgok">Fechar</button></div>`;
 box.querySelector(".l114-mgok").onclick=()=>{G.el.remove();L114MG=null;R(1)};
}}
if(typeof A.l114MgGo==="function"){const old=A.l114MgGo;A.l114MgGo=function(){if(l242On())l242Start("gates");return old.apply(this,arguments)}}
if(typeof l114MgCard==="function"){const old=l114MgCard;l114MgCard=function(){
 let h=old.apply(this,arguments);
 if(l242On())h=h.replace(/Por ponto<\/small><b>[^<]*<\/b>/,"Por turno</small><b>"+l242PayText("gates")+"</b>");
 return h;
}}

if(typeof l39MgEnd==="function"){const old=l39MgEnd;l39MgEnd=function(){
 if(!l242On())return old.apply(this,arguments);
 const G=L39MG;if(!G||G.done)return;G.done=true;cancelAnimationFrame(G.raf);
 const B=l39Bk(),prize=G.pts>0?l242Shown("bank"):0,M_=L39().mg;
 if(G.pts>0)l242Play("bank",null,1);
 if(B){B.rep=clamp(B.rep+G.pts*.3,0,100);B.cli+=G.pts}if(G.pts>(M_.best||0))M_.best=G.pts;
 log(`🧾 Caixa do banco: ${G.pts} ponto(s) · +${M(prize)}.`);save();
 const box=G.el.querySelector(".l39-cxb");box.innerHTML=`<div class="l36-mgend"><span>${G.pts>=20?"🏆":G.pts>=8?"🏦":"🧾"}</span><b>Caixa fechado</b><p>${G.pts} ponto(s) · comissão <strong>${M(prize)}</strong></p><small>Reputação do banco +${(G.pts*.3).toFixed(1)} · recorde ${M_.best} · caixas hoje ${3-l39MgLeft()}/3</small><button class="y" data-x="close">Fechar</button></div>`;
 box.querySelector('[data-x="close"]').onclick=()=>{G.el.remove();L39MG=null;R(1)};
}}
if(typeof A.l39MgGo==="function"){const old=A.l39MgGo;A.l39MgGo=function(){if(l242On())l242Start("bank");return old.apply(this,arguments)}}

if(typeof l68Hos==="function"){const old=l68Hos;l68Hos=function(E){const r=old.apply(this,arguments);if(l242On())l242Start("alien");return r}}
if(typeof l68HosEnd==="function"){const old=l68HosEnd;l68HosEnd=function(E,r){
 if(!l242On())return old.apply(this,arguments);
 if(E.st===3)return;E.st=3;E.done=1;E.res=r;const P=l40Sp(),A_=l68A();let t,s="",ic;
 const prize=l242Shown("alien");
 if(r==="win"){const sci=40+E.F*3+E.cbMax*5;P.sci+=sci;l242Play("alien",null,1);A_.win++;A_.sci+=sci;ic="🏆";t="Vitória! A nave-mãe explodiu.";s=`+${sci} de ciência e +${M(prize)} pagos pelo servidor.`;E.msg=`🏆 Alienígenas derrotados: +${M(prize)}.`;E.momDead=1}
 else if(r==="lose"){l68Fuel(E,.4);A_.lose++;ic="💥";t="O casco não aguentou.";s="Os alienígenas danificaram o foguete: perdeu 40% do combustível do estágio atual.";E.msg="💥 Ataque alienígena: −40% de combustível.";E.shipDead=1}
 else{const sci=20+E.kills*2;P.sci+=sci;A_.sci+=sci;ic="🛸";t="O tempo acabou e os alienígenas recuaram.";s=`Ninguém venceu. +${sci} de ciência.`;E.msg="🛸 Os alienígenas recuaram."}
 try{l40SpLog(`👽 Combate alienígena: ${t}`)}catch(e){}try{save()}catch(e){}
 setTimeout(()=>{if(E.done===2)return;const ar=E.el.querySelector('[data-k="ar"]');if(!ar)return;const d=document.createElement("div");d.className="l68-end "+r;
  d.innerHTML=`<i>${ic}</i><b>${t}</b><small>${s}</small><div class="l68-st"><div><small>Naves abatidas</small><b>${E.kills}</b></div><div><small>Maior combo</small><b>x${E.cbMax}</b></div><div><small>Casco</small><b>${Math.max(0,Math.round(E.hull))}%</b></div><div><small>Tempo</small><b>${Math.round(30-Math.max(0,E.left))}s</b></div></div><button class="y" data-y="ok">⬅ Voltar</button>`;ar.appendChild(d)},r==="draw"?300:1100);
}}

if(typeof l23EndJob==="function"){const old=l23EndJob;l23EndJob=function(job,auto){
 if(!l242On())return old.apply(this,arguments);
 const L=L23(),J=L[job];if(!J.on)return;const sh=J.sh||{ok:0,fail:0,pay:0,xp:0};
 l23OffClose();if(L23_MG&&L22_OV){L23_MG.fin=true;try{l22OvClose()}catch(e){}}L23_MG=null;
 const prize=l242Shown(job==="cop"?"police":"army");
 if(!J.susp)l242Play(job==="cop"?"police":"army",null,1);
 J.earn=(J.earn||0)+prize;J.on=0;J.n=(J.n||0)+1;
 const line=`${job==="cop"?"👮 Plantão":"🎖️ Operação"} encerrado${auto?"":" por você"}: ✅ ${sh.ok} · ❌ ${sh.fail} · prêmio ${M(prize)} · +${sh.xp} XP.`;
 log(line);J.hist.unshift(`Dia ${S.day}: ✅${sh.ok} ❌${sh.fail} · ${M(prize)}`);J.hist=J.hist.slice(0,6);J.sh=null;
 l23Queue(job==="cop"?"👮":"🎖️",job==="cop"?"Fim do plantão":"Fim da operação",`Missões ✅ ${sh.ok} · ❌ ${sh.fail}. Prêmio do servidor: ${M(prize)}.`,sh.ok>=sh.fail?"win":"lose");
 try{save()}catch(e){}try{R(1)}catch(e){}
}}
if(typeof A.l23Ponto==="function"){const old=A.l23Ponto;A.l23Ponto=function(job){
 const r=old.apply(this,arguments);
 try{if(l242On()&&L23()[job==="mil"?"mil":"cop"].on)l242Start(job==="mil"?"army":"police")}catch(e){}
 return r;
}}
if(typeof l23Result==="function"){const old=l23Result;l23Result=function(o,ok,opt){
 if(!l242On())return old.apply(this,arguments);
 const L=L23(),job=o.job,J=L[job],m=o.m,sh=J.sh||(J.sh={ok:0,fail:0,pay:0,xp:0});let xp=0,txt="";
 if(opt.bribe){J.susp=opt.caught?1:J.susp;sh.fail++;return opt.caught?"A corregedoria descobriu: salário do plantão suspenso e −20 XP.":"Ninguém viu… desta vez."}
 if(ok){xp=m.xp;sh.ok++;J.ok=(J.ok||0)+1;if(job==="cop"){if(m.k==="mat")J.kill=(J.kill||0)+1;else J.arr=(J.arr||0)+1;S.heat=Math.max(0,(S.heat||0)-3)}}
 else{xp=opt.quit?0:2;sh.fail++;J.fail=(J.fail||0)+1}
 sh.xp+=xp;l23Xp(job,xp);return "+"+xp+" XP"+txt+" · o prêmio do turno sai no fim, "+M(l242Shown(job==="cop"?"police":"army"))+".";
}}
if(typeof l23ShiftCard==="function"){const old=l23ShiftCard;l23ShiftCard=function(job){
 let h=old.apply(this,arguments);
 if(!l242On())return h;
 const prize=l242PayText(job==="cop"?"police":"army");
 return h.replace(/R\$\s*[\d\.]+/g,prize);
}}

if(typeof A.kDeliver==="function"){const old=A.kDeliver;A.kDeliver=function(){
 if(!l242On())return old.apply(this,arguments);
 const L=L7(),K=L.k;if(kImp()&&kImp().car===S.raceGarage.active)return toast("Seu carro está apreendido.");if(!K.del||K.del.d!==S.day)K.del={d:S.day,n:0};if(K.del.n>=3)return toast("3 entregas por dia.");if(!can(10))return;K.del.n++;
 const [n,c]=kCar(),cond=Number(S.raceGarage.condition[n]??100),ch=clamp(.35+(c.s-60)/120+cond/400+skLv("dir")*.02,.15,.92);L.sk.dir++;
 const prize=l242Shown("deliver");
 if((S.heat||0)>=60&&Math.random()<.25){const esc_=clamp(.3+(c.s/200)+((S.raceGarage.upgrades[n]||{}).brakes||0)*.06,.2,.9);if(Math.random()<esc_){log("🚓 Perseguição! Você despistou a polícia com o "+n+".")}else{K.imp={car:n,until:S.day+2};log("🚓 Perseguição: pegaram você! "+n+" apreendido por 2 dias.");return}}
 if(Math.random()<ch){l242Play("deliver",null,1);S.raceGarage.condition[n]=clamp(cond-3,0,100);log("📦 Entrega feita no prazo com o "+n+": +"+M(prize)+".")}
 else{S.heat=clamp((S.heat||0)+8,0,100);log("⏰ Entrega atrasada: procurado +8.")}
}}

if(typeof l117Finish==="function"){const old=l117Finish;l117Finish=function(){
 if(!l242On())return old.apply(this,arguments);
 const G=FB7G;if(!G)return;const st=G.st,win=st.end===G.me;
 setTimeout(()=>{if(FB7G!==G)return;const w=G.el.querySelector(".l117-wait");let pr="";
  if(G.mode==="cpu"){const P=l117G();const prize=l242Shown("button");
   if(win){P.w++;if(P.cpu.n<3){P.cpu.n++;l242Play("button",null,1);pr=`Prêmio do treino: <b>${M(prize)}</b> (${P.cpu.n}/3 hoje)`}else pr="Prêmio do treino: só 3 por dia."}else P.l++;
   log(`🎯 Futebol de botão (treino): ${win?"vitória":"derrota"} ${st.sc[0]} x ${st.sc[1]}.`);save()}
  if(w){w.hidden=false;w.innerHTML=`<div class="l117-end"><b>${win?"Vitória":"Derrota"}</b><p>${pr||""}</p><button class="y" data-k="again">De novo</button><button class="s2" data-k="out">Sair</button></div>`}
 },1200);
}}
if(typeof A.l117Cpu==="function"){const old=A.l117Cpu;A.l117Cpu=function(){if(l242On())l242Start("button");return old.apply(this,arguments)}}

if(typeof l40LnEnd==="function"){const old=l40LnEnd;l40LnEnd=function(G,ok,txt,boom){
 if(!l242On())return old.apply(this,arguments);
 if(G.done)return;G.done=1;cancelAnimationFrame(G.raf);const P=l40Sp(),m=G.m;let rw="";
 if(ok){const first=!P.done[m[0]];let sci=first?m[7]:Math.ceil(m[7]/2);
  if(m[0]==="sat"){const t=P.rk.sat||"com";P.sats.push({t,d:S.day,end:S.day+90,id:"s"+Date.now().toString(36)});rw+=` Satélite ativo por 90 dias.`}
  if(m[0]==="est"){if(P.est<3){P.est++;rw+=` Módulo ${P.est}/3 da estação.`}else rw+=" Módulo extra."}
  if(m[0]!=="est"||P.est>=3)P.done[m[0]]=(P.done[m[0]]||0)+1;P.sci+=sci;rw=` +${sci} de ciência. Lançamento sem prêmio em dinheiro nesta versão.`+rw;l40SpLog(`✅ ${m[1]}${rw}`);log(`🚀 ${m[1]}: sucesso!${rw}`)}
 else{if(boom)P.boom++;l40SpLog(`❌ ${m[1]}: ${txt.replace(/^\W+/,"")}`)}
 const box=document.createElement("div");box.className="l40-lnr "+(ok?"w":"l");box.innerHTML=`<b>${ok?"🎉 Missão cumprida!":boom?"💥 Explosão!":"❌ Missão falhou"}</b><span>${esc(txt)}</span>${rw?`<em>${esc(rw.trim())}</em>`:""}<button class="y" data-x="close">Fechar</button>`;
 G.el.querySelector(".l40-lnb").appendChild(box);box.querySelector("button").onclick=()=>{G.el.remove();L40LN=null;R(1);save()};R(1);save();
}}

function l242FreeStart(fn){
 if(!l242On())return fn();
 const old=pay;pay=function(){return 1};
 try{return fn()}finally{pay=old}
}
["pkStart","dmStart","chStart","maStart","maTorGo","cgEnter"].forEach(name=>{
 if(typeof A[name]!=="function")return;
 const old=A[name];
 A[name]=function(){
  if(!l242On())return old.apply(this,arguments);
  return l242FreeStart(()=>old.apply(this,arguments));
 };
});
if(typeof L118_G==="object"){
 Object.keys(L118_G).forEach(g=>{
  const G=L118_G[g];if(!G||typeof G.click!=="function")return;
  const old=G.click;
  G.click=function(k,p){
   if(l242On()&&k==="go")return l242FreeStart(()=>old.call(this,k,p));
   return old.call(this,k,p);
  };
 });
}
if(typeof l227T==="function"){const oldT=l227T;l227T=function(tag,x){
 const y=oldT.apply(this,arguments);
 if(!l242On()||!y)return y;
 if(!/^(cassino__(pk|dm|ch|l15Pay|pac|bu|mg|pb|tr|su|uc|ld|cq|cw)|hexen__(maFinish|maTorAfter|cgFinish)|espaco__l40LnEnd)/.test(String(tag||"")))return y;
 return new Proxy(y,{set(t,k,v){if(k==="money"&&Number(v)>Number(t[k]))return true;return Reflect.set(t,k,v)}});
}}

if(typeof A.rpgInvSell==="function"){const old=A.rpgInvSell;A.rpgInvSell=async function(id){
 if(!l242On())return old.apply(this,arguments);
 const R=rpgState(),it=R.inventory.find(x=>x.id===id);if(!it)return;
 const v=l242SellCap(it);
 if(!await uiConfirm(`Vender ${it.name} por ${M(v)}? O servidor paga no máximo ${M(400)} por item.`))return;
 const out=await l242Run("l242_sell",String(id));
 if(out)log(`🎒 Item vendido: ${it.name} · +${M(out.money)}.`);
}}

if(typeof VW!=="undefined"&&VW.cas){const old=VW.cas;VW.cas=function(){
 let h=old.apply(this,arguments);
 if(!l242On())return h;
 h=h.replace(/data-a="cb" data-p="(5000|20000|100000)"/g,'data-a="cb" data-p="$1" hidden');
 if((S.cb||0)>1000)S.cb=1000;
 return h;
}}
if(typeof VW!=="undefined"&&VW.his){const old=VW.his;VW.his=function(){
 let h=old.apply(this,arguments);
 if(!l242On())return h;
 const c=S.ch|0,prize=M(l242Shown("story",Math.max(1,c)));
 return h.replace(/Próximo prêmio<\/small><b>[^<]*<\/b>/,"Próximo prêmio</small><b>"+prize+"</b>");
}}
if(typeof l85MaDay==="function"){const old=l85MaDay;l85MaDay=function(){
 const Z=old.apply(this,arguments);
 if(l242On()&&L242.q)Z.chest=L242.q.chest?1:0;
 return Z;
}}
if(typeof l144MPanel==="function"){const old=l144MPanel;l144MPanel=function(on){
 old.apply(this,arguments);
 if(!l242On())return;
 const pn=L141.el&&L141.el.querySelector(".l141-pan");if(!pn)return;
 const prize=l242PayText("map");
 pn.innerHTML=pn.innerHTML.replace(/💵 [^<]+/g,"💵 "+prize);
}}

function l242AfterLogin(){try{l242Refresh()}catch(e){}}
if(typeof A.l43In==="function"){const old=A.l43In;A.l43In=async function(){const r=await old.apply(this,arguments);l242AfterLogin();return r}}
if(typeof A.l43New==="function"){const old=A.l43New;A.l43New=async function(){const r=await old.apply(this,arguments);l242AfterLogin();return r}}
try{l242Refresh()}catch(e){}
