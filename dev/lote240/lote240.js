/* ===== Lote 240 · o que estava pausado volta pelo servidor ===== */
var L240={q:null,stamp:0,tries:0};
function l240Online(){try{return typeof l238Online==="function"?l238Online():false}catch(e){return false}}
function l240On(){return l240Online()&&L240.q&&L240.q.enabled===true}
async function l240Refresh(force=false){
 const s0=typeof l43Sess==="function"?l43Sess():null;if(!s0){L240.q=null;return null}
 if(!force&&Date.now()-L240.stamp<8000)return L240.q;
 try{
  const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l240_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L240.q=q;L240.stamp=Date.now();L240.tries=0}
  return q;
 }catch(e){
  L240.tries=(L240.tries||0)+1;
  if(L240.tries<=3)setTimeout(()=>{l240Refresh(true).catch(()=>{})},1000*Math.pow(2,L240.tries-1));
  return L240.q;
 }
}
async function l240Transact(action,amount,item){
 if(!l240Online()){toast("Entre na conta para usar o servidor.");return null}
 if(typeof L43!=="undefined"&&L43.busy){toast("Aguarde o salvamento em andamento.");return null}
 if(typeof L238!=="undefined"&&L238.busy){toast("Aguarde a operação em andamento.");return null}
 L238.busy=true;let locked=false,s=null,owner=S,sent=false;
 try{
  s=await window.l43Tok();if(!window.l232Same(owner,s))throw Error("CD3_L232_LOGIN");
  if(!await window.l43Up(false)||!window.l232Same(owner,s)||L43.paused)throw Error("CD3_L232_REVISION");
  const rev=window.l43Meta().at;if(!rev)throw Error("CD3_L232_NO_SAVE");
  L43.busy=1;locked=true;if(typeof l231Settle==="function")l231Settle();
  const snapshot=JSON.parse(JSON.stringify(S));
  const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
  sent=true;
  const r=await window.l43Fetch("/rest/v1/rpc/l240_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:rev,p_action:action,p_amount:amount==null?null:amount,p_item:item==null?null:String(item)}});
  if(!window.l232Patch(owner,s,snapshot,r)){if(window.l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg="Movimento registrado; confira o save oficial."}toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");return null}
  L240.stamp=0;await l240Refresh(true);
  return r.outcome||{};
 }catch(e){
  const msg=String(e&&e.message||e);
  const refused=/CD3_L232_AMOUNT|CD3_L232_FUNDS|CD3_L232_COOLDOWN|CD3_L238_CAP|CD3_L238_LEVEL|CD3_L233_ITEM|CD3_L240_SELF|CD3_L232_MAINTENANCE|CD3_L232_REQUEST/.test(msg);
  if(locked&&sent&&!refused&&l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg=msg}
  toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):msg));
  return null;
 }finally{if(locked)L43.busy=0;if(typeof L238!=="undefined")L238.busy=false;try{R(1)}catch(e){}}
}
function l240Wrap(name,fn){if(typeof A[name]!=="function")return;const old=A[name];A[name]=function(){if(!l240On())return old.apply(this,arguments);return fn.apply(this,arguments)}}

l240Wrap("l48Lend",async function(u){
 if(typeof l43Sess==="function"&&!l43Sess())return toast("Entre na conta primeiro.");
 const mx=Math.min(500000,Math.floor(S.money*.1));
 if(mx<10000)return toast("Você precisa ter pelo menos R$ 100 mil para emprestar. O teto online é R$ 500 mil.");
 const v=await uiShow({title:"💸 Emprestar",msg:"Entre R$ 10 mil e "+M(mx)+". Juros de 2% na devolução. O servidor move o dinheiro nas duas contas.",input:true,def:String(Math.min(mx,100000)),ok:"Emprestar"});
 if(v==null)return;
 const x=Math.round(Number(String(v).replace(/[^\d]/g,"")));
 if(!(x>=10000&&x<=mx))return toast("Valor entre R$ 10 mil e "+M(mx)+".");
 const out=await l240Transact("l240_loan_lend",x,u);
 if(out){toast("Empréstimo enviado pelo servidor: "+M(out.principal)+". Devolução: "+M(out.due)+" (juros 2%).");try{await l48Post({para:u,tipo:"emprestimo",valor:x})}catch(e){}}
});
l240Wrap("l48Pay",async function(id){
 const loan=(L240.q&&L240.q.loans||[]).find(x=>String(x.id)===String(id))||(L48.acoes||[]).find(x=>x.id===+id);
 const loanId=loan&&(loan.id||id);
 if(!loanId)return toast("Empréstimo não encontrado no servidor.");
 const due=loan.due||loan.valor;
 if(!await uiConfirm("Devolver "+M(due)+" pelo servidor? O valor inclui juros de 2% quando o empréstimo foi aberto no Lote 240."))return;
 const out=await l240Transact("l240_loan_pay",null,String(loanId));
 if(out)toast("Empréstimo devolvido pelo servidor: "+M(out.paid)+".");
});
l240Wrap("l48Assoc",async function(){
 const mx=Math.min(500000,Math.floor(S.money*.2));
 if(mx<100000)return toast("Doação mínima R$ 100 mil. Teto por doação: R$ 500 mil.");
 const v=await uiShow({title:"Doar",msg:"A doação sai da sua conta pelo servidor e entra no fundo da associação.",input:true,def:"100000",ok:"Doar"});
 if(v==null)return;
 const x=Math.round(Number(String(v).replace(/[^\d]/g,"")));
 const out=await l240Transact("l240_assoc",x,null);
 if(out)toast("Doação confirmada pelo servidor: "+M(out.donated)+".");
});
if(typeof l48Apply==="function"){const old=l48Apply;l48Apply=async function(s){
 if(!l240On())return old.apply(this,arguments);
 const m0=S.money;
 const r=await old.apply(this,arguments);
 if(S.money!==m0)S.money=m0;
 return r;
}}

l240Wrap("l39BkNew",async function(){
 if(l39Bk())return;
 const n=(await uiPrompt("Nome do seu banco:","Banco Crims")||"").trim().slice(0,28)||"Banco Crims";
 if(!await uiConfirm("Fundar o banco por "+M(50000000)+"? O valor vira o caixa do banco no servidor."))return;
 const out=await l240Transact("l240_bank_new",null,n);
 if(out){L39().bk=l39BkFix({n,d:S.day,cx:out.cash,cli:40,rep:50,jl:2,jd:.3,tx:1,card:0,cl:0,cred:1,ag:1});toast("Banco fundado pelo servidor.")}
});
l240Wrap("l39BkAg",async function(){
 const B=l39Bk();if(!B)return;
 const out=await l240Transact("l240_bank_ag",null,"ag");
 if(out){B.ag=out.agencies;toast("Agência aberta pelo servidor. Custo "+M(out.cost)+".")}
});
l240Wrap("l39BkPut",async function(v){
 const out=await l240Transact("l240_bank_put",+v||10000000,null);
 if(out){const B=l39Bk();if(B)B.cx=out.cash;toast("Depósito no caixa do banco: "+M(out.moved)+".")}
});
l240Wrap("l39BkTake",async function(){
 const B=l39Bk();if(!B)return;
 const cash=(L240.q&&L240.q.bank&&L240.q.bank.cash)||B.cx||0;
 if(cash<=0)return toast("O caixa do banco está vazio.");
 if(!await uiConfirm("Sacar "+M(cash)+" do caixa do banco pelo servidor?"))return;
 const out=await l240Transact("l240_bank_take",cash,null);
 if(out){B.cx=out.cash;toast("Saque confirmado: "+M(out.moved)+".")}
});
if(typeof l39BkDay==="function"){const old=l39BkDay;l39BkDay=function(){
 if(!l240On())return old.apply(this,arguments);
 if(l39Bk())l240Transact("l240_bank_yield",null,"yield").then(out=>{if(out&&out.yield)toast("Rendimento do banco creditado pelo servidor: "+M(out.yield)+".")});
}}

l240Wrap("l40ExGo",async function(){
 const O=l40Oab();if(O.cart)return toast("Você já tem a carteira da OAB.");
 if(!await uiConfirm("Pagar a taxa do exame, "+M(5000)+", pelo servidor?"))return;
 const fee=await l240Transact("l240_exam",null,"exam");
 if(!fee)return;
 O.ex=O.ex||{};O.ex.d=S.day;
 toast("Taxa do exame paga pelo servidor. Responda o exame.");
});
l240Wrap("l40EscNew",async function(){
 const O=l40Oab();if(!O.cart)return toast("Precisa da carteira da OAB.");
 const n=(await uiPrompt("Nome do escritório:","Advocacia Crims")||"").trim().slice(0,30)||"Advocacia Crims";
 if(!await uiConfirm("Abrir o escritório por "+M(3000000)+" pelo servidor?"))return;
 const out=await l240Transact("l240_office_new",null,n);
 if(out){O.esc={n,lv:1,rep:30,adv:[],cs:[],d:S.day};toast("Escritório aberto pelo servidor.")}
});
l240Wrap("l40EscUp",async function(){
 const out=await l240Transact("l240_office_up",null,"up");
 if(out){const E=l40Esc();if(E)E.lv=out.lv;toast("Escritório nível "+out.lv+" pelo servidor.")}
});
if(typeof l40EscDay==="function"){const old=l40EscDay;l40EscDay=function(){
 if(!l240On())return old.apply(this,arguments);
 const E=l40Esc();if(!E)return;
 const sal=(E.adv||[]).reduce((a,x)=>a+(Number(x.sal)||0),0);
 l240Transact("l240_office_day",sal,"day").then(out=>{if(out)log("Escritório: renda "+M(out.income)+", salários "+M(out.salary)+" pagos primeiro com a renda.")});
}}
if(typeof l40Resolve==="function"){const old=l40Resolve;l40Resolve=function(c,won){
 if(!l240On())return old.apply(this,arguments);
 const m0=S.money;const r=old.apply(this,arguments);if(S.money>m0)S.money=m0;return r;
}}

function l240Enter(action,item,then){
 return l240Transact(action,null,item).then(out=>{if(out&&then)then(out);return out});
}
if(typeof startClubLeague==="function"){const old=startClubLeague;startClubLeague=function(){
 if(!l240On())return old.apply(this,arguments);
 l240Enter("l240_league_enter","league",()=>{const m0=S.money;old.apply(this,arguments);if(S.money<m0)S.money=m0});
}}
if(typeof A.clubCup==="function"){const old=A.clubCup;A.clubCup=function(key){
 if(!l240On())return old.apply(this,arguments);
 l240Enter("l240_cup_enter",key,()=>{const m0=S.money;old.call(A,key);if(S.money<m0)S.money=m0});
}}
if(typeof startRaceChamp==="function"){const old=startRaceChamp;startRaceChamp=function(){
 if(!l240On())return old.apply(this,arguments);
 l240Enter("l240_race_enter","race",()=>{const m0=S.money;old.apply(this,arguments);if(S.money<m0)S.money=m0;if(S.raceChamp)S.raceChamp.prize=75000});
}}

async function l240Sell(kind,key,remove){
 const out=await l240Transact("l240_sell",null,kind+"|"+key);
 if(!out)return;
 remove();
 toast("Venda confirmada pelo servidor: "+M(out.sale)+" (50% do valor registrado ou do valor conservador).");
}
l240Wrap("movSell",async function(k){
 if(!await uiConfirm("Vender este móvel pelo servidor? A revenda paga 50% e nunca dá lucro imediato."))return;
 await l240Sell("mov",String(k),()=>{try{delete L12().mov[k]}catch(e){}});
});
l240Wrap("relicSell",async function(id){
 if(!await uiConfirm("Vender esta relíquia pelo servidor? A revenda paga 50%."))return;
 await l240Sell("relic",String(id),()=>{if(S.relics)S.relics.owned=(S.relics.owned||[]).filter(x=>x.id!==id)});
});
l240Wrap("clubSell",async function(i){
 const t=S.clubTeam,p=t&&t.players[+i];if(!p)return;
 if(!await uiConfirm("Vender "+p.n+" pelo servidor? A revenda paga 50%."))return;
 await l240Sell("club",String(p.id||p.n),()=>{t.players.splice(+i,1)});
});
l240Wrap("rpgRelSellAll",async function(r){
 const rel=S.relics;if(!rel)return;
 const its=(rel.owned||[]).filter(x=>x.rarity===r&&!(rel.equippedIds||[]).includes(x.id));
 if(!its.length)return;
 if(!await uiConfirm("Vender "+its.length+" relíquia(s) pelo servidor, a 50% cada?"))return;
 for(const it of its){const out=await l240Transact("l240_sell",null,"relic|"+it.id);if(out)rel.owned=rel.owned.filter(x=>x.id!==it.id)}
});
if(typeof l156CSell==="function"){const old=l156CSell;l156CSell=async function(k){
 if(!l240On())return old.apply(this,arguments);
 if(!await uiConfirm("Vender este contrato pelo servidor? A revenda paga 50%."))return;
 await l240Sell("contract",String(k),()=>{const o=l156T();if(o)o[k]=null});
}}

["l33AgAd"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;if(!old)return;
 A[name]=function(){if(l240On())return toast("Auto anunciar continua oculto: o aluguel do servidor depende da conservação, não do anúncio. Nada foi cobrado.");return old.apply(this,arguments)};
});
l240Wrap("l33AgRef",async function(){
 const out=await l240Transact("l240_imv_fixall",null,"fix");
 if(out)toast("Reforma pelo servidor: "+out.fixed+" imóvel(is), custo "+M(out.cost)+".");
});
l240Wrap("l33AgBuy",function(){toast("Compra inteligente continua oculta: a compra automática poderia passar do teto de um imóvel por tipo. Use a aba Aluguéis. Nada foi cobrado.")});

if(typeof l23Result==="function"){const old=l23Result;l23Result=function(o,ok,opt){
 if(!l240On())return old.apply(this,arguments);
 const text=old.apply(this,arguments);
 if(ok)l240Transact("l240_police",null,"police").then(out=>{if(out&&out.prize)toast("Prêmio da polícia creditado pelo servidor: "+M(out.prize)+".")});
 return String(text||"").replace(/\+R\$[^·]*/,"prêmio pago pelo servidor ");
}}
if(typeof newDay==="function"){const old=newDay;newDay=function(){
 const r=old.apply(this,arguments);
 if(l240On()){
  const mg=S.raceMgmt||{};
  const wage=(mg.drivers||[]).reduce((a,d)=>a+(Number(d.wage)||0),0)+(Number(mg.mechanics)||0)*12000+(Number(mg.facility)||0)*5000;
  if(wage>0)l240Transact("l240_race_wage",Math.min(wage,30000),"wage");
  if(S.org)l240Transact("l240_org_day",null,"org");
 }
 return r;
}}

["bj","sin","rol","dartStart","maPack","cgBuy"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;if(!old)return;
 A[name]=function(){if(l240Online())return toast("🛡️ Isto continua oculto online: o resultado ou a carta ainda seria decidido no aparelho. Nada foi cobrado.");return old.apply(this,arguments)};
});

if(typeof l239Transact==="function"){const old=l239Transact;l239Transact=async function(action,item){
 const paused=typeof L43!=="undefined"?L43.paused:0;
 const out=await old.apply(this,arguments);
 if(!out&&typeof L43!=="undefined"&&L43.paused&&!paused&&/CD3_L238_CAP|CD3_L233_ITEM|CD3_L238_LEVEL|CD3_L232_AMOUNT|CD3_L232_FUNDS/.test(String(L43.msg||""))){L43.paused=0;L43.st="ok";L43.msg=""}
 return out;
}}
if(typeof l239Refresh==="function"){const old=l239Refresh;let tries=0;l239Refresh=async function(force){
 const q=await old.apply(this,arguments);
 if(!q&&tries<3){tries++;await new Promise(r=>setTimeout(r,1000*Math.pow(2,tries-1)));return l239Refresh(true)}
 if(q)tries=0;
 return q;
}}
if(typeof l238ApplyRestart==="function"){const old=l238ApplyRestart;l238ApplyRestart=function(){
 const r=old.apply(this,arguments);
 try{if(typeof L239!=="undefined"){L239.q=null;L239.stamp=0}if(typeof l239Refresh==="function")l239Refresh(true).then(()=>{try{R(1)}catch(e){}})}catch(e){}
 return r;
}}
if(typeof VW!=="undefined"&&typeof VW.imv==="function"){const old=VW.imv;VW.imv=function(){
 let h=old.apply(this,arguments);
 if(!l239Online||!l239Online())return h;
 const cat=typeof l239Catalog==="function"?l239Catalog():[];
 const owned=typeof l239Owned==="function"?l239Owned():[];
 owned.forEach(p=>{
  const c=cat.find(x=>x.k===p.k);
  const name=c?((c.t||"imóvel")+" · "+(c.area||"")+" m²"):"Imóvel";
  h=h.split(String(p.id)).join(name);
 });
 if(/conservação/.test(h)&&!/proporcional/.test(h))h=h.replace("A Imobiliária automática fica oculta online.","Aluguel proporcional à conservação, inclusive abaixo de 70%. Auto reforma passa pelo servidor.");
 return h;
}}

try{l240Refresh(true)}catch(e){}
try{L81_LOG.unshift(["Lote 240","29/12/2026","O que estava pausado volta pelo servidor","SERVIDOR\n- Empréstimo entre vizinhos, banco próprio, escritório, ligas, revendas e algumas rendas passam pelo servidor.\n- Cassino local, pacotes de cartas, compra inteligente e auto anunciar continuam ocultos.\n- Aluguel abaixo de 70% de conservação paga proporcionalmente."])}catch(e){}
