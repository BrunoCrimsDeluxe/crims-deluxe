/* ===== Lote 238 · para de perder dinheiro online e devolve renda pelo servidor ===== */
var L238={uid:null,q:null,stamp:0,busy:false,tick:0,ach:{},pac:null};
const L238_BACK="Isso volta pelo servidor. Nada foi cobrado.";
function l238Online(){try{return typeof l232Online==="function"?l232Online():!!(typeof l43Sess==="function"&&l43Sess())}catch(e){return false}}
function l238Notice(msg){try{toast(msg||L238_BACK)}catch(e){}}
const L238_SPEND={
 "vida__eat":"eat: comida recupera fome e sede",
 "vida__sleep":"sleep: dormir recupera energia, vida e estresse",
 "vida__heal":"heal: atendimento recupera vida",
 "trabalho__gym":"gym: treino aumenta força e XP",
 "trabalho__gymBox":"gymBox: boxe aumenta nível de luta e XP",
 "trabalho__gymXp":"gymXp: treino dá XP",
 "trabalho__trainStamina":"trainStamina: condicionamento aumenta estamina",
 "vida__buyHeatKit":"buyHeatKit: kit fica no inventário e só reduz procurado",
 "rpg__rpgBagExpand":"rpgBagExpand: amplia a mochila",
 "rpg__rpgBuyPower":"rpgBuyPower: o pergaminho fica no inventário",
 "trabalho__plan":"plan: o plano barateia o treino e aumenta o ganho de força",
 "crime__fight":"fight: a entrada compra a luta; o prêmio em dinheiro é bloqueado",
 "vida__hsBuy":"hsBuy: a moradia fica com o jogador e melhora o descanso",
 "crime__bail":"bail: a fiança tira o jogador da prisão"
};
const L238_SPEND_ACTION={eat:1,sleep:1,heal:1,gym:1,gymBox:1,gymXp:1,trainStamina:1,buyHeatKit:1,rpgBagExpand:1,rpgBuyPower:1,plan:1,fight:1,hsBuy:1,bail:1};
function l238DebitAllowed(){
 if(!l238Online())return true;
 try{if(typeof L224_SUSPEND!=="undefined"&&L224_SUSPEND)return true}catch(e){}
 const tag=typeof L227_TAG!=="undefined"?L227_TAG:null;
 return !!(tag&&L238_SPEND[tag]);
}
function l238PayAllow(tag){return !l238Online()||!!L238_SPEND[tag]}
function l238DenyTag(tag){return l238Online()&&!L238_SPEND[tag]}
if(typeof pay==="function"){const old=pay;pay=function(c){
 if(l238Online()&&!l238DebitAllowed()){l238Notice("🛡️ "+L238_BACK);return 0}
 return old.apply(this,arguments);
}}
if(typeof l214Debit==="function"){const old=l214Debit;l214Debit=function(a,k,n){
 if(l238Online()&&(k==="money"||k==="bank")&&!l238DebitAllowed()){l238Notice("🛡️ "+L238_BACK);return false}
 return old.apply(this,arguments);
}}
if(typeof l33Bank==="function"){const old=l33Bank;l33Bank=function(c){
 if(l238Online()&&!l238DebitAllowed()){L238.bankRefuse=1;l238Notice("🛡️ "+L238_BACK);return false}
 return old.apply(this,arguments);
}}
if(typeof toast==="function"){const old=toast;toast=function(m){
 if(L238.bankRefuse&&/Saldo insuficiente na conta corrente/.test(String(m||""))){L238.bankRefuse=0;return}
 return old.apply(this,arguments);
}}
if(typeof l227T==="function"){const old=l227T;l227T=function(tag,x){
 const y=old.apply(this,arguments);
 if(!l238Online()||x!==S||!y||typeof y!=="object")return y;
 return new Proxy(y,{set(t,k,v){
  if((k==="money"||k==="bank")&&Number(v)<Number(t[k])-1e-9&&!l238DebitAllowed()){l238Notice("🛡️ "+L238_BACK);const err=new Error("CD3_L238_BLOCK");err.l238=1;throw err}
  return Reflect.set(t,k,v);
 }});
}}
function l238PauseDaily(){
 if(typeof clubDaily==="function"){const old=clubDaily;clubDaily=function(){if(l238Online())return;return old.apply(this,arguments)}}
 if(typeof settleIndustry==="function"){const old=settleIndustry;settleIndustry=function(){if(l238Online())return;return old.apply(this,arguments)}}
 if(typeof l27Iptu==="function"){l27Iptu=function(){return 0}}
 if(typeof l211Close==="function"){l211Close=function(){return false}}
 if(typeof l168Pay==="function"){l168Pay=function(){return 0}}
 if(typeof collectWealthTax==="function"){collectWealthTax=function(){return 0}}
 if(typeof l223TaxDaily==="function"){const old=l223TaxDaily;l223TaxDaily=function(){const q=old.apply(this,arguments)||{};if(l238Online())return {gross:q.gross||0,net:q.net||0,ir:0,rate:0};return q}}
 if(typeof l27IR==="function"){const old=l27IR;l27IR=function(g){if(l238Online())return 0;return old.apply(this,arguments)}}
 if(typeof imvDaily==="function"){const old=imvDaily;imvDaily=function(){if(l238Online())return;return old.apply(this,arguments)}}
 if(typeof l40EscDay==="function"){const old=l40EscDay;l40EscDay=function(){if(l238Online())return;return old.apply(this,arguments)}}
 if(typeof imvSmartBuy==="function"){const old=imvSmartBuy;imvSmartBuy=function(){if(l238Online())return 0;return old.apply(this,arguments)}}
}
l238PauseDaily();
function l238Block(name,msg){
 const old=typeof A[name]==="function"?A[name]:null;
 if(old)A[name]=function(){if(l238Online())return l238Notice(msg||("🛡️ "+L238_BACK));return old.apply(this,arguments)};
}
["ybScout","ybSell"].forEach(k=>l238Block(k,"🛡️ A base de jovens volta pelo servidor. Nada foi cobrado."));
["imvBuy","imvRefresh","imvSell","imvFix","l33ImvLv"].forEach(k=>l238Block(k,"🛡️ Os aluguéis voltam pelo servidor. O imóvel continua seu e nada foi cobrado."));
["l39BkNew","l39BkAg","l39BkPut"].forEach(k=>l238Block(k,"🛡️ O banco próprio volta pelo servidor. Nada foi cobrado."));
["l40EscNew","l40EscUp"].forEach(k=>l238Block(k,"🛡️ O escritório volta pelo servidor. Nada foi cobrado."));
["clubSell","movSell","relicSell"].forEach(k=>l238Block(k,"🛡️ Esta venda local não paga online. O item continua com você."));
if(typeof l156CSell==="function"){const old=l156CSell;l156CSell=async function(){if(l238Online())return l238Notice("🛡️ Esta venda local não paga online. O contrato continua com você.");return old.apply(this,arguments)}}
if(typeof VW!=="undefined"&&typeof VW.imv==="function"){const old=VW.imv;VW.imv=function(){const h=old.apply(this,arguments);if(!l238Online())return h;return `<div class="card"><b>Aluguéis voltam pelo servidor</b><p>Compra, venda, aluguel e condomínio de imóvel vago estão pausados online. Nada é cobrado e o imóvel não sai da sua carteira.</p></div>`+h}}
if(typeof l156YBuy==="function"){const old=l156YBuy;l156YBuy=async function(){if(l238Online())return l238YouthBuy.apply(this,arguments);return old.apply(this,arguments)}}
if(typeof l156YSell==="function"){const old=l156YSell;l156YSell=async function(){if(l238Online())return l238YouthSell.apply(this,arguments);return old.apply(this,arguments)}}
if(typeof l156YVal==="function"){const old=l156YVal;l156YVal=function(y){if(!l238Online())return old(y);const cost=Number(y&& (y.pr||y.cost||y.paid))||25000;return Math.round(cost*0.70)}}
A.ybScout=function(){if(!l238Online()){const t=S.clubTeam;if(!t)return;t.youth=t.youth||[];if(t.youth.length>=5)return toast("Base cheia (5).");if(!l227T("futebol__ybScout",pay)(25000))return;const pos=["GOL","ZAG","LAT","MEI","ATA"][ri(0,4)];const p={n:FB_YN[ri(0,FB_YN.length-1)]+" "+["Silva","Souza","Lima","Rocha","Alves"][ri(0,4)],pos,age:16,ovr:ri(42,52),pot:ri(58,90)};t.youth.push(p);log("🌱 Jovem "+p.n+" ("+pos+") chegou à base.");return}return l238YouthScout()};
A.ybSell=function(i){if(!l238Online()){const t=S.clubTeam;if(!t||!t.youth||!t.youth[+i])return;const y=t.youth.splice(+i,1)[0],v=Math.round((y.ovr*y.ovr*25+y.pot*2000)/100)*100;l227T("futebol__ybSell",S).money+=v;log("💵 Jovem "+y.n+" vendido por "+M(v)+".");return}return l238YouthSell(i)};

async function l238Refresh(force=false){
 const s0=typeof l43Sess==="function"?l43Sess():null;if(!s0){L238.uid=null;L238.q=null;return null}
 if(L238.uid!==s0.uid){L238.uid=s0.uid;L238.q=null;L238.stamp=0}
 if(!force&&Date.now()-L238.stamp<12000)return L238.q;
 try{const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l238_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L238.q=q;L238.stamp=Date.now();l238DropClaimed()}
  return q;
 }catch(e){return L238.q}
}
function l238Enabled(){return L238.q?.enabled===true&&L238.uid===l43Sess()?.uid}
function l238ApplyRestart(data,revision){
 try{
  const seed=typeof data==="string"?JSON.parse(data):data||{};
  const next=typeof fix==="function"?fix(seed):(typeof def==="function"?Object.assign(def(),seed):seed);
  if(S&&S.l59u)next.l59u=S.l59u;
  if(S&&S.l86z)next.l86z=S.l86z;
  if(S&&S.l51r&&!next.l51r)next.l51r=S.l51r;
  if(typeof l224Reset==="function")l224Reset(S,next,"reset_manual");
  else S=typeof l224Wrap==="function"?l224Wrap(next):next;
  if(revision&&typeof l43Set==="function"&&typeof L43_MK!=="undefined")l43Set(L43_MK,{at:revision,day:next.day||1,t:Date.now()});
  if(typeof L43!=="undefined"){L43.last=typeof l43Strip==="function"?l43Strip(JSON.stringify(next)):JSON.stringify(next);L43.paused=0;L43.st="ok";L43.msg=""}
  try{save()}catch(e){}
  try{if(typeof cd3Reload==="function")cd3Reload();else R(1)}catch(e){}
 }catch(e){console.error(e)}
}
async function l238Run(action,amount=null,item=null,quiet=false){
 if(!l238Online()){toast("Entre na conta para usar o servidor.");return null}
 if(typeof L43!=="undefined"&&L43.busy){await new Promise(r=>setTimeout(r,400));if(L43.busy){toast("Aguarde o salvamento em andamento.");return null}}
 if(L238.busy||(typeof L232!=="undefined"&&L232.busy)){toast("Aguarde a operação em andamento.");return null}
 if(!l238Enabled()){await l238Refresh(true);if(!l238Enabled()){toast("Pagamentos do Lote 238 ainda em manutenção.");return null}}
 L238.busy=true;let locked=false,s=null,owner=S;
 try{
  s=await l43Tok();if(!l232Same(owner,s))throw Error("CD3_L232_LOGIN");
  if(!await l43Up(false)||!l232Same(owner,s)||L43.paused)throw Error("CD3_L232_REVISION");
  const rev=l43Meta().at;if(!rev)throw Error("CD3_L232_NO_SAVE");
  L43.busy=1;locked=true;if(typeof l231Settle==="function")l231Settle();
  const snapshot=JSON.parse(JSON.stringify(S));
  const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
  const r=await l43Fetch("/rest/v1/rpc/l238_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:rev,p_action:action,p_amount:amount,p_item:item==null?null:String(item)}});
  if(action==="l238_restart"&&r&&r.outcome&&r.outcome.restart){l238ApplyRestart(r.data,r.revision);return r.outcome}
  if(!l232Patch(owner,s,snapshot,r)){if(l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg="Pagamento registrado; confira o save oficial."}toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");return null}
  return r.outcome||{};
 }catch(e){if(!quiet)toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):String(e.message||e)));return null}
 finally{if(locked)L43.busy=0;L238.busy=false;L238.stamp=0;try{R(1)}catch(e){}l238Refresh(true).catch(()=>{})}
}

async function l238YouthScout(){
 const t=S.clubTeam;if(!t)return;t.youth=t.youth||[];if(t.youth.length>=5)return toast("Base cheia (5).");
 if(!await uiConfirm("Observar um jovem por R$ 25.000?\nA revenda só libera depois de 20 minutos e paga 70% do custo. Não há lucro imediato."))return;
 const out=await l238Run("l238_youth_scout",null,"scout");
 if(!out)return;
 t.youth.push({n:"Jovem da base",pos:"MEI",age:16,ovr:45,pot:70,cost:25000,id:out.id,paid:25000});
 log("🌱 Jovem observado pelo servidor. Custo R$ 25.000. Revenda futura: 70% do custo.");
}
async function l238YouthBuy(i){
 const t=S.clubTeam,o=typeof l156T==="function"?l156T():null,y=o&&(o.ymk||[])[i];if(!t||!y)return;
 t.youth=t.youth||[];if(t.youth.length>=5)return toast("Base cheia (5).");
 const sale=Math.round(Number(y.pr)*0.70);
 if(!await uiConfirm("Contratar "+y.n+" por "+M(y.pr)+"?\nRevenda depois de 20 min: "+M(sale)+" (70% do custo). Sem lucro imediato."))return;
 const out=await l238Run("l238_youth_buy",Number(y.pr),y.n);
 if(!out)return;
 t.youth.push({n:y.n,pos:y.pos,age:y.age,ovr:y.ovr,pot:y.pot,cost:y.pr,paid:y.pr,id:out.id});
 if(o&&o.ymk)o.ymk.splice(i,1);
 log("📝 "+y.n+" contratado pelo servidor por "+M(y.pr)+".");
}
async function l238YouthSell(i){
 const t=S.clubTeam,y=t&&t.youth&&t.youth[+i];if(!y)return;
 const sale=Math.round((Number(y.cost||y.paid||y.pr)||25000)*0.70);
 if(!await uiConfirm("Vender "+(y.n||"jovem")+" por "+M(sale)+"?\nA revenda paga 70% do que foi gasto e só depois de 20 minutos."))return;
 if(!y.id){toast("Este jovem é de antes do Lote 238 e não pode ser vendido. Suba-o para o elenco ou dispense sem pagamento.");return}
 const out=await l238Run("l238_youth_sell",null,y.id);
 if(!out)return;
 t.youth.splice(+i,1);
 log("💵 Jovem vendido pelo servidor por "+M(out.money)+".");
}

function l238PacPrize(P){
 const cards=typeof pacCount==="function"?pacCount(P):0;
 const pc=P&&P.md===3?0.20:0.15;
 const stake=(Number(P&&P.bet)||0)+(Number(P&&P.paid)||0);
 const raw=Math.round((Number(P&&P.bet)||0)*pc*cards*100)/100;
 const cap=Math.round(stake*2*(cards/52)*100)/100;
 return Math.min(raw,cap);
}
function l238PacWait(P){
 const started=(S&&S.l238pac&&S.l238pac.started)||(L238.pac&&L238.pac.started)||0;
 if(!started)return 0;
 return Math.max(0,60-Math.floor((Date.now()-started)/1000));
}
function l238WrapCasino(){
 if(typeof pacEnd==="function"){const old=pacEnd;pacEnd=function(full){
  if(!l238Online())return old.apply(this,arguments);
  const P=typeof pacG==="function"?pacG():null;if(!P||P.done||L238.pacBusy)return;
  const wait=l238PacWait(P);
  if(wait>0){toast("Aguarde "+wait+" s para encerrar a paciência.");return}
  L238.pacBusy=1;
  const n=typeof pacCount==="function"?pacCount(P):0;
  l238Run("l238_pac_end",n,String(P.md||1)).then(out=>{
   L238.pacBusy=0;
   if(!out){P.msg="A liquidação não foi confirmada. A partida continua aberta no servidor. Tente encerrar de novo.";try{pacRender()}catch(e){}return}
   P.done=1;P.got=Number(out.money)||0;P.res=P.got>(P.bet+(P.paid||0))?"win":"lose";
   log("🂡 Paciência liquidada pelo servidor: "+M(P.got)+".");
   try{pacRender()}catch(e){}
  });
 }}
 if(typeof pacRender==="function"){const old=pacRender;pacRender=function(){
  old.apply(this,arguments);
  if(!l238Online())return;
  try{
   const P=typeof pacG==="function"?pacG():null;if(!P||P.done)return;
   l238PacHud();
  }catch(e){}
 }}
 if(typeof pacRules==="function"){const old=pacRules;pacRules=function(){
  if(!l238Online())return old.apply(this,arguments);
  const md=typeof pacMd==="function"?pacMd():1,pc=md===3?0.20:0.15;
  return "<p><b>Paciência</b> online: o servidor calcula o prêmio. Não vale a regra antiga de 15% ou 20% por carta sem teto. O pagamento é proporcional às cartas nas fundações, no máximo 2× o custo numa mesa completa. Cerca de 26 cartas empatam o custo. Só dá para encerrar depois de 60 segundos.</p><ul><li>Arraste ou toque nas cartas.</li><li>Rodar o monte de novo é cobrado pelo servidor e o valor aparece antes.</li><li>O botão Encerrar mostra o prêmio que o servidor vai pagar.</li></ul>";
 }}
 if(typeof pacStock==="function"){const old=pacStock;pacStock=function(){
  if(!l238Online())return old.apply(this,arguments);
  const P=typeof pacG==="function"?pacG():null;if(!P||P.done)return;
  if(P.stock.length){const n=Math.min(P.md,P.stock.length);for(let i=0;i<n;i++)P.waste.push(P.stock.pop());P.mv++;P.msg="";P.nw={w:n};return}
  if(!P.waste.length)return;
  const cost=typeof pacRcCost==="function"?pacRcCost(P):Math.round(P.bet*.1*P.pass);
  P.msg="Rodar o monte custa "+M(cost)+".";
  if(S.money<cost){P.msg="Rodar o monte custa "+M(cost)+" e você não tem saldo.";return typeof pacNo==="function"?pacNo(P,P.msg):toast(P.msg)}
  l238Run("l238_pac_recycle").then(out=>{if(!out)return;P.paid=(P.paid||0)+Number(out.cost||cost);P.stock=P.waste.reverse();P.waste=[];P.pass++;P.msg="Monte recolocado por "+M(out.cost||cost)+". A próxima custa "+M(out.next||0)+".";try{pacRender();save()}catch(e){}});
 }}
 try{
  const G=L118_G&&L118_G.pac;if(G&&G.click){const old=G.click;G.click=function(k,p){
   if(l238Online()&&k==="go"){
    const bet=Math.min(10000,typeof l15Bet==="function"?l15Bet():1000);
    if(S.money<bet)return toast("Faltam "+M(bet-S.money)+".");
    toast("Paciência: aposta máxima R$ 10.000. O prêmio é pago pelo servidor, no máximo 2× o custo.");
    l238Run("l238_pac_start",bet).then(out=>{if(!out)return;L238.pac={started:Date.now()};S.l238pac={started:Date.now(),bet:bet};l118S().pac=pacNew(bet,pacMd());try{save()}catch(e){}try{R(1)}catch(_){}pacRender()});
    return;
   }
   if(l238Online()&&k==="end"){
    const P=pacG();if(!P||P.done)return;
    const wait=l238PacWait(P);if(wait>0)return toast("Aguarde "+wait+" s para encerrar.");
    const n=pacCount(P),pr=l238PacPrize(P);
    return l118Ask("Encerrar a Paciência agora? Você tem "+n+" carta"+(n===1?"":"s")+" nas fundações e recebe "+M(pr)+".","💰 Encerrar",()=>pacEnd(false));
   }
   if(l238Online()&&k==="abort"){return l238Run("l238_pac_abort").then(()=>{try{l118S().pac=null;pacRender()}catch(e){}})}
   return old.apply(this,arguments);
  }}
 }catch(e){}
 ["bj","sin","rol","dartStart"].forEach(k=>l238Block(k,"🛡️ Este jogo de cassino volta pelo servidor. Dardos e roleta verificados continuam no painel. Nada foi cobrado."));
}
l238WrapCasino();

if(typeof clubMatch==="function"){const old=clubMatch;clubMatch=function(kind){
 if(!l238Online())return old.apply(this,arguments);
 const m0=S.money,t=S.clubTeam,cash0=t?t.cash:0;
 const before=S.football&&S.football.lastMatch;
 const r=old.apply(this,arguments);
 if(S.money!==m0)S.money=m0;if(t)t.cash=cash0;
 const last=S.football&&S.football.lastMatch;
 const happened=r===true||(last&&last!==before);
 if(!happened)return r;
 if(kind==="friendly"){log("⚽ Amistoso encerrado. Sem premiação.");return r}
 const result=last&&last.x>last.y?"win":last&&last.x===last.y?"draw":"loss";
 l238Run("l238_club_match",null,result).then(out=>{if(out&&out.prize)log("⚽ Premiação confirmada pelo servidor: "+M(out.prize)+".")});
 return r;
}}
function l238PacHud(){
 const P=typeof pacG==="function"?pacG():null;if(!P||P.done)return;
 if(typeof L118!=="undefined"&&L118.g&&L118.g!=="pac")return;
 const pr=l238PacPrize(P),wait=l238PacWait(P);
 const b=typeof l118Body==="function"?l118Body():null;if(!b)return;
 const cost=typeof pacCost==="function"?pacCost(P):(Number(P.bet)||0)+(Number(P.paid)||0);
 const liq=pr-cost;
 const hd=b.querySelector(".pac-hd");
 if(hd)hd.innerHTML='<span>🂡 <b>'+(typeof pacCount==="function"?pacCount(P):0)+'</b>/52</span><span>Prêmio <b>'+M(pr)+'</b></span><span>Custo '+M(cost)+'</span><span>'+(liq>=0?"Lucro +":"Falta ")+M(Math.abs(liq))+'</span>';
 const end=b.querySelector('[data-k="end"]');
 if(end){end.textContent=wait>0?("Aguarde "+wait+" s"):("Encerrar e receber "+M(pr));end.disabled=wait>0}
}
if(typeof A.crime==="function"){const old=A.crime;A.crime=function(i){
 if(!l238Online())return old.apply(this,arguments);
 try{if(typeof L26==="function"&&L26().car==="cop")return toast("👮 Policial não pode cometer roubos. Peça baixa da polícia (Delegacia) para voltar ao crime.")}catch(e){}
 const left=L238.crimeAt?Math.ceil((20000-(Date.now()-L238.crimeAt))/1000):0;
 if(left>0)return toast("Aguarde "+left+" s para o próximo crime.");
 const c=typeof CR!=="undefined"?CR[+i]:null;if(!c)return;
 if(S.lv<c[6])return toast("Requer nível "+c[6]);
 if(!(typeof l241On==="function"&&l241On())&&typeof l39CrP==="function"&&typeof l38Pr==="function"&&l38Pr()<l39CrP(i))return toast("Prestígio insuficiente para este crime.");
 if(L238.q&&Number(L238.q.crime_day)>=Number((typeof l241On==="function"&&l241On()&&L241.q&&L241.q.crime_cap)||50000))return toast("Limite diário de crimes atingido. Nada foi gasto.");
 if(S.jail>0||S.hosp>0)return toast("Você não pode cometer crimes agora.");
 if(S.en<c[1])return toast("Energia insuficiente.");
 l238Run("l238_crime",null,String(+i||0)).then(out=>{
  if(!out)return;
  L238.crimeAt=Date.now();
  S.en=Math.max(0,S.en-(Number(out.energy)||c[1]));
  S.st.cr=(S.st.cr||0)+1;
  if(out.ok){S.heat=Math.min(100,(S.heat||0)+c[5]*.4);S.res=(S.res||0)+2;if(typeof gain==="function")gain(Number(out.xp)||0);toast("✅ "+c[0]+": +"+M(out.money)+" (servidor).")}
  else if(out.jail){S.jail=Number(out.jail)||20;toast("🚔 Preso em "+c[0]+". Multa do servidor: "+M(out.fine||0)+".")}
  else toast("❌ "+c[0]+" falhou. Você se feriu.");
  try{R(1)}catch(e){}
 });
}}
if(typeof A.tutClaim==="function"){const old=A.tutClaim;A.tutClaim=function(k){
 if(!l238Online())return old.apply(this,arguments);
 const T=typeof L8==="function"?L8().tut:null,t=typeof TUT!=="undefined"?TUT.find(x=>x[0]===k):null;
 if(!t||(T&&T.done[k])||!t[3]())return;
 if(!t[4]){if(T)T.done[k]=1;return}
 if(l238Claimed("tut",k)){if(T)T.done[k]=1;return}
 l238Enqueue("tut",k);
 const go=()=>{if(l238Claimed("tut",k)){if(T)T.done[k]=1;l238DropClaimed();return}l238Pump()};
 if(!l238Enabled())l238Refresh(true).then(go).catch(()=>{});
 else go();
}}
function l238AchKey(name){
 if(name==="Primeiro crime")return "cr1";
 if(name==="Nível 5")return "lv5";
 if(name==="Nível 10")return "lv10";
 if(name==="5 vitórias no blackjack")return "bj5";
 return null;
}
function l238Claimed(kind,k){return !!(L238.q&&Array.isArray(L238.q.claimed)&&L238.q.claimed.some(x=>x.kind===kind&&x.k===k))}
function l238Queue(){if(!S.l238q||!Array.isArray(S.l238q))S.l238q=[];return S.l238q}
function l238MarkPaid(kind,k){
 if(kind==="tut"){try{const T=typeof L8==="function"?L8().tut:null;if(T&&T.done)T.done[k]=1}catch(e){}}
}
function l238DropClaimed(){
 const q=l238Queue();
 q.forEach(item=>{if(!item.done&&l238Claimed(item.kind,item.k)){item.done=1;l238MarkPaid(item.kind,item.k)}});
}
function l238Enqueue(kind,k){const q=l238Queue();if(!q.some(x=>x.kind===kind&&x.k===k&&!x.done))q.push({kind,k,fail:0,next:0})}
async function l238Pump(){
 if(!l238Online()||!l238Enabled()||L238.pump)return;
 if((typeof L43!=="undefined"&&L43.busy)||L238.busy||(typeof L232!=="undefined"&&L232.busy))return;
 l238DropClaimed();
 const q=l238Queue();const item=q.find(x=>!x.done&&Date.now()>=(x.next||0));
 if(!item)return;
 if(l238Claimed(item.kind,item.k)){item.done=1;l238MarkPaid(item.kind,item.k);return l238Pump()}
 L238.pump=1;
 try{
  const out=await l238Run(item.kind==="tut"?"l238_tut":"l238_ach",null,item.k,true);
  if(out){item.done=1;l238MarkPaid(item.kind,item.k);if(item.kind==="ach")toast("🏆 Meta paga pelo servidor: "+M(out.money));else if(item.kind==="tut")toast("Tarefa paga pelo servidor: "+M(out.money||0))}
  else {
   try{await l238Refresh(true)}catch(e){}
   if(l238Claimed(item.kind,item.k)){item.done=1;l238MarkPaid(item.kind,item.k)}
   else {item.fail=(item.fail||0)+1;item.next=Date.now()+Math.min(60000,1000*Math.pow(2,item.fail))}
  }
 }catch(e){item.fail=(item.fail||0)+1;item.next=Date.now()+Math.min(60000,1000*Math.pow(2,item.fail))}
 L238.pump=0;
 try{save()}catch(e){}
}
if(typeof check==="function"){const old=check;check=function(){
 if(typeof L232!=="undefined"&&L232.busy)return;
 if(!l238Online()||!l238Enabled())return old.apply(this,arguments);
 const money0=S.money,res0=S.res;
 const r=old.apply(this,arguments);
 if(S.money!==money0)S.money=money0;
 if(typeof ACH!=="undefined")ACH.forEach((a,i)=>{
  if(!S.ach[i]||!(a[2]>0))return;
  const key=l238AchKey(a[0]);
  if(!key)return;
  if(l238Claimed("ach",key)){S.ach[i]=1;return}
  l238Enqueue("ach",key);
 });
 if(S.res>res0+20*3)S.res=res0;
 l238Pump();
 return r;
}}
function l238GuitarAmt(){
 if(!l238Online())return typeof l26Dip==="function"&&l26Dip("mus")?10000:2000;
 return typeof l26Dip==="function"&&l26Dip("mus")?10000:2000;
}
function l238GuitarPay(valor){
 if(!l238Online()){l227T("mapa__pagar",S).money+=valor;return}
 const ready=L238.q&&L238.q.guitar_ready_at?Date.parse(L238.q.guitar_ready_at):0;
 if(ready&&ready>Date.now())return;
 if(L238.q&&Number(L238.q.guitar_day)>=30000)return;
 if(L238.guitarBusy)return;
 L238.guitarBusy=1;
 l238Run("l238_guitar",null,null).then(out=>{L238.guitarBusy=0;if(out){try{l141Msg("🎸 +"+M(out.money)+" · servidor",1400)}catch(e){}}});
}

async function l238ServerRestart(){
 if(!await uiConfirm("Reiniciar este slot pelo servidor?\nO saldo volta a R$ 5.000. CCoin, negócios e fábricas deste slot são apagados. Prestígio e limites anti-farm da conta continuam."))return null;
 const out=await l238Run("l238_restart");
 if(out){try{S.l86z=Date.now();save()}catch(e){}toast("Slot reiniciado pelo servidor. Saldo R$ 5.000.");}
 return out;
}
if(typeof A.reset==="function"){const old=A.reset;A.reset=async function(){
 if(!l238Online())return old.apply(this,arguments);
 return l238ServerRestart();
}}
if(typeof A.l63New==="function"){const old=A.l63New;A.l63New=async function(){
 if(!l238Online())return old.apply(this,arguments);
 return l238ServerRestart();
}}

function l238JobWait(sh){
 if(!sh)return "";
 const now=typeof l233Now==="function"?l233Now():Date.now();
 const t=Date.parse(sh.next_at||sh.ready_at||"");
 if(!Number.isFinite(t)||t<=now)return "";
 const s=Math.max(0,Math.ceil((t-now)/1000));
 const m=Math.floor(s/60),r=s%60;
 return m?m+" min "+String(r).padStart(2,"0")+" s":r+" s";
}
function l238JobCard(){
 const q=L233.q||{},en=l233Enabled(),sh=q.shift,local=sh&&Number(sh.slot)===Number(CD3_SLOT),pending=sh&&!sh.claimed_at;
 const split=l238Enabled(),wait=l238JobWait(sh),held=!!(pending||wait);
 const parts=sh?Number(sh.parts)||0:0;
 let h=l233Header("💼 Expedientes verificados",split?"Jardineiro e Pescador: 4 expedientes de 5 minutos por conta a cada 20 minutos reais. Cada um paga 1/4 do salário antigo. O relógio é do servidor.":"Jardineiro e Pescador: um expediente por conta a cada 20 minutos reais.");
 if(split&&wait)h+='<p>Próximo expediente em <b>'+esc(wait)+'</b> · '+parts+'/4 neste ciclo.</p>';
 if(pending)h+='<p>Expediente em andamento · '+esc(l233Catalog("job").find(c=>c.k===sh.k)?.label||sh.k)+' · slot '+sh.slot+' · pronto '+l232When(sh.ready_at)+'</p>'+B("Receber salário","l233JobClaim","","g",!en||!local||!l233Ready(sh.ready_at));
 for(const c of l233Catalog("job")){const xp=Number(q.xp?.[c.k]||0),m=xp>=360?3:xp>=180?2.2:xp>=90?1.7:xp>=30?1.3:1,pay=c.base_income*20*m/(split?4:1);h+='<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>'+xp+' XP verificado · '+l233Cash(pay)+' por expediente'+(split?" (1/4)":"")+'</small></div>'+B(held&&wait?"Aguarde "+wait:"Iniciar expediente","l233JobStart",c.k,"y",!en||!!held)+'</div>'}
 return h+'<p class="rpg-hint">'+(split?"O total a cada 20 minutos permanece o mesmo. O botão mostra a contagem regressiva.":"Pagamento integral a cada 20 minutos.")+'</p></div>';
}
function l238BizPreview(c,lv){
 const next=Math.min(10,(Number(lv)||0)+1);
 const price=typeof l233Price==="function"?l233Price(c,{level:lv}):0;
 const gross=typeof c.base_income==="number"?Math.round((c.base_income*1.5*next+price*0.015)*0.45*100)/100:0;
 const rate=Math.min(0.25,0.10+0.0166666667*Math.max(0,next-1));
 const up=Math.round(gross*rate*100)/100;
 return {gross,up,net:Math.round((gross-up)*100)/100,rate:Math.round(rate*100)};
}
function l238BizCard(){
 const a=l233Assets(),en=l233Enabled(),due=l233Due(),on=l238Enabled();
 let h=l233Header("🏢 Negócios verificados",on?"A manutenção sai só da renda do negócio (10% a 25% conforme o nível) e vai para o tesouro. A carteira não é cobrada.":"Novas compras e renda calculadas no servidor.");
 h+='<div class="l232-grid"><div><small>Renda líquida disponível</small><b>'+l233Cash(due)+'</b></div><div><small>Período</small><b>20 min</b></div></div>'+B("Receber renda","l233BizClaim","","g",!en||due<=0);
 h+='<div class="l233-list">'+l233Catalog("biz").map(c=>{
  const x=a[c.k]||{},lv=Number(x.level)||0;
  const gross=Number(x.gross!=null?x.gross:x.income)||0,up=Number(x.upkeep)||0,net=Number(x.income)||0;
  const prev=l238BizPreview(c,lv);
  const line=lv?('Nível '+lv+'/10 · bruto '+l233Cash(gross)+' − manutenção '+l233Cash(up)+' = líquido '+l233Cash(net)+'/período'):('Sem nível · próximo: bruto '+l233Cash(prev.gross)+' − manutenção '+l233Cash(prev.up)+' = líquido '+l233Cash(prev.net)+' · manutenção '+prev.rate+'%');
  return '<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>'+line+'</small></div>'+B(lv>=10?"Nível máximo":"Comprar "+l233Cash(l233Price(c,x)),"l233BizBuy",c.k,"y",!en||lv>=10)+'</div>';
 }).join("")+'</div>';
 return h+'<p class="rpg-hint">Antes de comprar: bruto − manutenção = líquido. Imposto de renda, IPTU, grandes fortunas e taxas de compra/venda de imóvel foram desligados.</p></div>';
}
function l238SwapCard(html,cardHtml){
 const legacy=html.indexOf('<div class="card l233-legacy">');
 if(legacy<0)return cardHtml+html;
 const start=html.indexOf('<div class="card l232-card l233-card">');
 if(start<0||start>legacy)return cardHtml+html;
 return html.slice(0,start)+cardHtml+html.slice(legacy);
}
if(typeof VW!=="undefined"){
 if(typeof VW.job==="function"){const prev=VW.job;VW.job=function(){const html=prev.apply(this,arguments);if(!l232Online())return html;l238Refresh();return l238SwapCard(html,l238JobCard())}}
 if(typeof VW.neg==="function"){const prev=VW.neg;VW.neg=function(){const html=prev.apply(this,arguments);if(!l232Online())return html;l238Refresh();return l238SwapCard(html,l238BizCard())}}
}
if(typeof l27TaxCard==="function"){l27TaxCard=function(){return '<div class="card"><h2>🏛️ Impostos</h2><p class="rpg-hint">Imposto de renda, IPTU e imposto sobre grandes fortunas foram desligados. Negócios pagam manutenção só sobre a própria renda.</p></div>'}}
if(typeof l168Card==="function"){l168Card=function(){return '<div class="card l168-tx"><h2>🏛️ Impostos</h2><p class="rpg-hint">O imposto sobre grandes fortunas foi desligado. A manutenção dos negócios vai para o tesouro.</p></div>'}}

function l238LuxCard(){
 const items=(L238.q&&L238.q.luxury)||[{k:"iate",label:"Iate particular",price:5000000},{k:"cobertura",label:"Cobertura na orla",price:8000000},{k:"jato",label:"Jato executivo",price:15000000}];
 return '<div class="card"><h2>🛥️ Luxo de fim de jogo</h2><p class="rpg-hint">Compras cosméticas confirmadas no servidor. Não geram renda.</p>'+items.map(x=>'<div class="l233-row"><div><b>'+esc(x.label)+'</b><small>'+l233Cash(x.price)+'</small></div>'+B("Comprar","l238Lux",x.k,"y",!l238Enabled())+'</div>').join("")+'</div>';
}
A.l238Lux=async k=>{if(!await uiConfirm("Comprar este item de luxo? O débito é feito no servidor."))return;const out=await l238Run("l238_luxury",null,k);if(out)toast("Compra confirmada: "+(out.label||k))};
{const old=VW.sys;if(typeof old==="function")VW.sys=function(){const h=old.apply(this,arguments);if(!l238Online())return h;l238Refresh();return h+l238LuxCard()}}

{const old=typeof l232Why==="function"?l232Why:null;if(old)l232Why=function(e){const t=String(e&&e.message||e||"");
 if(/CD3_L238_CAP/.test(t))return "Limite do servidor atingido. Tente de novo mais tarde.";
 if(/CD3_L238_LEVEL/.test(t))return "Seu nível ainda não libera esta ação.";
 if(/CD3_L238_ACH/.test(t))return "O servidor ainda não confirmou esta meta.";
 if(/CD3_L232_COOLDOWN/.test(t))return "Aguarde o tempo do servidor antes de repetir.";
 return old(e)}}
setInterval(()=>{if(!l238Online()||document.hidden)return;if(typeof V!=="undefined"&&(V==="job"||V==="neg")){try{R(1)}catch(e){}}},1000);
try{
 const P=typeof pacG==="function"?pacG():null;
 if(P&&!P.done&&S.l238pac&&S.l238pac.started)L238.pac={started:S.l238pac.started};
}catch(e){}
setInterval(()=>{try{if(l238Online()&&typeof L118!=="undefined"&&L118.g==="pac")l238PacHud()}catch(e){}},1000);
setInterval(()=>{try{l238Pump()}catch(e){}},1500);
if(typeof setTimeout==="function")setTimeout(()=>{if(!l238Online())return;l238Refresh(true).then(q=>{
 if(!q||!q.pac||q.pac.done_at)return;
 const P=typeof pacG==="function"?pacG():null;
 if(P&&!P.done)return;
 if(typeof uiConfirm!=="function")return;
 uiConfirm("Há uma paciência aberta no servidor. Encerrar agora sem prêmio?").then(ok=>{if(ok)l238Run("l238_pac_abort")});
}).catch(()=>{})},800);
function l238Cash(){return (Number(S&&S.money)||0)+(Number(S&&S.bank)||0)}
function l238Restore(snap){
 try{
  const o=JSON.parse(snap);
  const next=typeof fix==="function"?fix(o):o;
  if(typeof l224Reset==="function")l224Reset(S,next,"l238_block");
  else S=typeof l224Wrap==="function"?l224Wrap(next):next;
 }catch(e){console.error(e)}
}
function l238GuardCall(fn,self,args){
 if(!l238Online())return fn.apply(self,args);
 try{
  const r=fn.apply(self,args);
  if(r&&typeof r.then==="function")return r.then(v=>v,e=>{if(e&&e.l238)return;throw e});
  return r;
 }catch(e){if(e&&e.l238)return;throw e}
}
function l238InstallGuards(){
 if(typeof A!=="object"||!A)return;
 Object.keys(A).forEach(k=>{
  const fn=A[k];
  if(typeof fn!=="function"||fn._l238g)return;
  let src="";try{src=Function.prototype.toString.call(fn)}catch(e){}
  const localSell=/sell/i.test(k)&&k!=="ybSell"&&/\.money\s*\+=/.test(src);
  const wrapped=function(){
   L238.guardName=k;
   if(l238Online()&&localSell){l238Notice("🛡️ Esta venda local não paga online. O item continua com você.");return}
   return l238GuardCall(fn,this,arguments);
  };
  wrapped._l238g=1;
  A[k]=wrapped;
 });
 if(typeof newDay==="function"&&!newDay._l238g){
  const old=newDay;
  const wrapped=function(){
   if(!l238Online())return old.apply(this,arguments);
   const m=S.money,b=S.bank;
   const r=old.apply(this,arguments);
   if((Number(S.money)||0)+(Number(S.bank)||0)<(Number(m)||0)+(Number(b)||0)-0.001){S.money=m;S.bank=b}
   return r;
  };
  wrapped._l238g=1;newDay=wrapped;
 }
 const chargeNames=["baiDay","clubDaily","settleIndustry","imvDaily","l40EscDay","l36CabDay","l36FavDay","l75Day","l39BkDay","rpgDaily"];
 chargeNames.forEach(n=>{
  let fn=null;try{fn=window[n]}catch(e){}
  if(typeof fn!=="function"||fn._l238p)return;
  const wrapped=function(){if(l238Online()&&n!=="rpgDaily")return;return fn.apply(this,arguments)};
  wrapped._l238p=1;
  try{window[n]=wrapped}catch(e){}
 });
 try{
  Object.getOwnPropertyNames(window).forEach(n=>{
   if(n==="newDay"||!/(Day|Daily)$/.test(n))return;
   const fn=window[n];
   if(typeof fn!=="function"||fn._l238p)return;
   let src="";try{src=Function.prototype.toString.call(fn)}catch(e){}
   if(!/\.money\s*-=|\.bank\s*-=|l33Bank\(|l214Debit\(/.test(src))return;
   const wrapped=function(){if(l238Online())return;return fn.apply(this,arguments)};
   wrapped._l238p=1;window[n]=wrapped;
  });
 }catch(e){}
}
if(typeof A.fight==="function"){const old=A.fight;A.fight=function(){
 if(!l238Online())return old.apply(this,arguments);
 const before=S.money;
 const r=old.apply(this,arguments);
 if(S.money!==before&&S.money>before-10000){
  S.money=Math.max(0,before-10000);
  try{if(S.log&&S.log[0]&&/Vitória na briga/.test(S.log[0]))S.log[0]="🥊 Vitória na briga: entrada "+M(10000)+", sem prêmio em dinheiro. Respeito +12."}catch(e){}
 }
 return r;
}}
if(typeof l91Renda==="function"){const old=l91Renda;l91Renda=function(){if(l238Online())return 0;return old.apply(this,arguments)}}
l238InstallGuards();
try{L81_LOG.unshift(["Lote 238","29/12/2026","Economia online sem perdas e renda pelo servidor","ECONOMIA ONLINE\n- No online, cobrança local só segue se a ação puder ser paga no servidor. Folha do clube, IPTU, impostos e apostas sem prêmio foram pausados.\n- Expedientes em 4 partes de 5 minutos, com contagem regressiva. Reiniciar passa pelo servidor (R$ 5.000).\n- Partidas, crimes iniciais, tutorial, metas, paciência, base, violão e luxo com teto e livro-caixa.\n- Manutenção dos negócios no lugar dos impostos. A taxa P2P só entra se a troca em reais for liquidada no mesmo passo do servidor."])}catch(e){}
