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
let l240Chain=Promise.resolve();
function l240Transact(action,amount,item){
 const run=()=>l240TransactNow(action,amount,item);
 const next=l240Chain.then(run,run);
 l240Chain=next.catch(()=>{});
 return next;
}
async function l240TransactNow(action,amount,item){
 if(!l240Online()){toast("Entre na conta para usar o servidor.");return null}
 for(let wait=0;wait<8&&((typeof L43!=="undefined"&&L43.busy)||(typeof L238!=="undefined"&&L238.busy));wait++) await new Promise(r=>setTimeout(r,250*Math.pow(2,Math.min(wait,3))));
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
  L240.err=msg;
  L240.perm=/CD3_L232_AMOUNT|CD3_L232_FUNDS|CD3_L238_CAP|CD3_L238_LEVEL|CD3_L233_ITEM|CD3_L240_SELF|CD3_L240_DEBT|CD3_L232_MAINTENANCE|CD3_L232_REQUEST|CD3_L232_ACTION/.test(msg);
  if(/CD3_L232_FUNDS/.test(msg)&&action==="l240_loan_fund"){if(!L240.quiet)toast("Saldo insuficiente para pagar este empréstimo. A oferta continua aberta.");return null}
  const refused=/CD3_L232_AMOUNT|CD3_L232_FUNDS|CD3_L232_COOLDOWN|CD3_L238_CAP|CD3_L238_LEVEL|CD3_L233_ITEM|CD3_L240_SELF|CD3_L240_DEBT|CD3_L232_MAINTENANCE|CD3_L232_REQUEST/.test(msg);
  if(locked&&sent&&!refused&&l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg=msg}
  if(!L240.quiet)toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):msg));
  return null;
 }finally{if(locked)L43.busy=0;if(typeof L238!=="undefined")L238.busy=false;try{R(1)}catch(e){}}
}
if(typeof l232Why==="function"){const oldWhy=l232Why;l232Why=function(e){
 const t=String(e&&e.message||e||"");
 if(/CD3_L240_DEBT/.test(t))return "Reinício bloqueado: este slot ainda tem empréstimo em aberto.";
 return oldWhy.apply(this,arguments);
}}
function l240Eid(kind){
 const rows=(L240.q&&L240.q.entries)||[];
 const hit=rows.find(x=>x.kind===kind);
 if(hit&&hit.id)return String(hit.id);
 return (S.l240ent&&S.l240ent[kind])?String(S.l240ent[kind]):"";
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
 const out=await l240Transact("l240_loan_offer",x,u+"|lend");
 if(out)toast("Oferta enviada. Nada foi cobrado ainda. O vizinho precisa aceitar. Devolução prevista: "+M(out.due)+".");
});
A.l240AskLoan=async function(u){
 if(!l240On())return;
 const v=await uiShow({title:"Pedir empréstimo",msg:"O vizinho precisa aceitar. Juros 2%, prazo 7 dias.",input:true,def:"10000",ok:"Pedir"});
 if(v==null)return;
 const x=Math.round(Number(String(v).replace(/[^\d]/g,"")));
 const out=await l240Transact("l240_loan_offer",x,u+"|borrow");
 if(out)toast("Pedido enviado. Aguarde o aceite.");
};
A.l240Accept=async function(id){
 if(!l240On())return;
 const offer=(L240.q&&L240.q.offers||[]).find(x=>String(x.id)===String(id));
 const amount=offer&&offer.principal;
 if(!await uiConfirm("Aceitar este empréstimo de "+M(amount||0)+"? Juros de 2%. O credor paga no próprio aparelho."))return;
 const out=await l240Transact("l240_loan_accept",null,id);
 if(out&&out.pending_fund)toast("Oferta aceita. O credor confirma o pagamento no próprio aparelho.");
 else if(out)toast("Empréstimo aceito. O valor entra na sua próxima sincronização, no slot ativo.");
};
A.l240Fund=async function(id){
 if(!l240On())return;
 const offer=(L240.q&&L240.q.offers||[]).find(x=>String(x.id)===String(id));
 if(!await uiConfirm("Pagar "+M((offer&&offer.principal)||0)+" deste empréstimo aceito? O valor sai agora, na sua conta."))return;
 const out=await l240Transact("l240_loan_fund",null,id);
 if(out)toast("Empréstimo pago pelo servidor: "+M(out.principal)+".");
};
A.l240PayLoan=async function(id){
 const loan=(L240.q&&L240.q.loans||[]).find(x=>String(x.id)===String(id));
 if(!loan)return toast("Empréstimo não encontrado no servidor.");
 const due=Math.max(0,(loan.due||0)-(loan.collected||0));
 if(!await uiConfirm("Devolver "+M(due)+" pelo servidor? Juros de 2%. Prazo de 7 dias."))return;
 const out=await l240Transact("l240_loan_pay",null,String(loan.id));
 if(out)toast("Empréstimo devolvido pelo servidor: "+M(out.paid)+".");
};
l240Wrap("l48Pay",async function(){
 await l240Refresh(true);
 const loan=(L240.q&&L240.q.loans||[]).find(x=>x.borrower&&typeof l43Sess==="function"&&x.borrower===l43Sess().uid);
 if(!loan)return toast("Nenhum empréstimo do servidor para devolver.");
 return A.l240PayLoan(loan.id);
});
l240Wrap("l48Assoc",async function(){
 const mx=Math.min(500000,Math.floor(S.money*.2));
 if(mx<100000)return toast("Doação mínima R$ 100 mil. Teto por doação: R$ 500 mil.");
 const v=await uiShow({title:"Doar",msg:"A doação sai da sua conta pelo servidor e entra no fundo da associação.",input:true,def:"100000",ok:"Doar"});
 if(v==null)return;
 const x=Math.round(Number(String(v).replace(/[^\d]/g,"")));
 const city=(typeof L48!=="undefined"&&L48.casa&&L48.casa.cidade)||"geral";
 const out=await l240Transact("l240_assoc",x,city);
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
 const next=(B.ag||1)+1;
 const cost=[0,0,20000000,60000000,150000000,400000000][next]||0;
 const cap=20000+(next-1)*5000;
 if(!await uiConfirm("Abrir a agência "+next+" por "+M(cost)+"? O teto de rendimento do banco passa a "+M(cap)+" por dia."))return;
 const out=await l240Transact("l240_bank_ag",null,"ag");
 if(out){B.ag=out.agencies;toast("Agência aberta pelo servidor. Custo "+M(out.cost)+". Teto de rendimento "+M(out.yield_cap)+"/dia.")}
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
 if(!l40HasDip())return toast("Primeiro forme-se em Advogado na Faculdade.");
 if(O.ex&&O.ex.d===S.day&&O.ex.f)return toast("Você já fez o exame hoje. Tente amanhã.");
 const fee=await l240Transact("l240_exam",null,"exam");
 if(!fee)return;
 const qs=maShuffle(L40_Q1.map((_,i)=>i)).slice(0,10);
 O.ex={d:S.day,f:1,q:qs.map(i=>{const x=L40_Q1[i];return {i,op:maShuffle(x.slice(1))}}),a:[],ok:0,k:0};
 toast("Taxa paga. O exame começou.");
 try{R(1)}catch(e){}
});
if(typeof A.l40ExAns==="function"){const old=A.l40ExAns;A.l40ExAns=function(j){
 const r=old.apply(this,arguments);
 if(l240On()){const O=l40Oab();if(O.ex&&O.ex.res==="ok"&&!O.l240pass){O.l240pass=1;l240Transact("l240_exam_pass",null,"pass").then(out=>{if(out){O.cart=O.cart||"OAB";toast("Carteira da OAB confirmada pelo servidor.")}})}}
 return r;
}}
l240Wrap("l40EscNew",async function(){
 const O=l40Oab();if(!O.cart)return toast("Precisa da carteira da OAB.");
 const n=(await uiPrompt("Nome do escritório:","Advocacia Crims")||"").trim().slice(0,30)||"Advocacia Crims";
 if(!await uiConfirm("Abrir o escritório por "+M(3000000)+" pelo servidor?"))return;
 const out=await l240Transact("l240_office_new",null,n);
 if(out){O.esc={n,lv:1,rep:30,adv:[],cs:[],d:S.day};toast("Escritório aberto pelo servidor.")}
});
l240Wrap("l40EscUp",function(){
 return toast("Subir o escritório continua oculto: o custo antigo não se paga em 30 dias. Nada foi cobrado.");
});
if(typeof l40EscDay==="function"){const old=l40EscDay;l40EscDay=function(){
 if(!l240On())return old.apply(this,arguments);
 const E=l40Esc();if(!E)return;
 const sal=(E.adv||[]).reduce((a,x)=>a+(Number(x.sal)||0),0);
 l240Transact("l240_office_day",sal,"day").then(out=>{if(!out)return;if(out.idle)log("Escritório: a renda "+M(out.income)+" não cobre os salários. A equipe ficou parada e nada saiu da carteira.");else log("Escritório: renda "+M(out.income)+", salários "+M(out.salary)+" pagos com a renda.")});
}}
if(typeof l40Resolve==="function"){const old=l40Resolve;l40Resolve=function(c,won){
 if(!l240On())return old.apply(this,arguments);
 const m0=S.money;const r=old.apply(this,arguments);if(S.money>m0)S.money=m0;return r;
}}

function l240SkipFee(fn){
 L240.skipFee=1;
 if(typeof pay==="function"&&!l240SkipFee.hook){
  const oldPay=pay;l240SkipFee.hook=1;
  pay=function(c){if(L240.skipFee)return 1;return oldPay.apply(this,arguments)};
  if(typeof l227T==="function"){const oldT=l227T;l227T=function(tag,x){const y=oldT.apply(this,arguments);if(!L240.skipFee||!y)return y;return new Proxy(y,{set(t,k,v){if(k==="money"&&Number(v)<Number(t[k]))return true;return Reflect.set(t,k,v)}})}}
 }
 try{return fn()}finally{L240.skipFee=0}
}
async function l240Start(action,item,fee,start){
 if(S.money<fee)return toast("Saldo insuficiente para a taxa de "+M(fee)+".");
 const out=await l240Transact(action,null,item);
 if(!out)return;
 const kind=action==="l240_league_enter"?"league":action==="l240_race_enter"?"race":item;
 if(out.id){S.l240ent=S.l240ent||{};S.l240ent[kind]=out.id;try{save()}catch(e){}}
 const league0=S.football&&S.football.clubLeague;
 const season0=league0&&league0.season;
 const race0=S.raceChamp&&!S.raceChamp.finished;
 const cup0=S.football&&S.football.pendingCup;
 l240SkipFee(start);
 const league1=S.football&&S.football.clubLeague;
 const started=action==="l240_league_enter"?!!(league1&&!league1.finished&&league1.season!==season0):action==="l240_race_enter"?!!(S.raceChamp&&!S.raceChamp.finished&&!race0):!!(S.football&&S.football.pendingCup&&S.football.pendingCup!==cup0);
 if(!started){
  const refundItem=kind+(out.id?"|"+out.id:"");
  const back=await l240Transact("l240_entry_refund",null,refundItem);
  if(!back)l240Queue("l240_entry_refund",refundItem);
  toast(back?"A competição não começou. A taxa voltou pelo servidor.":"A competição não começou. O reembolso ficou na fila.");
 }
 else toast("Inscrição paga uma vez pelo servidor: "+M(out.fee)+".");
}
if(typeof startClubLeague==="function"){const old=startClubLeague;startClubLeague=function(){
 if(!l240On())return old.apply(this,arguments);
 return l240Start("l240_league_enter","league",20000,()=>old.apply(this,arguments));
}}
if(typeof A.clubCup==="function"){const old=A.clubCup;A.clubCup=function(key){
 if(!l240On())return old.apply(this,arguments);
 const fee=(typeof COMPS!=="undefined"&&COMPS[key]&&COMPS[key].fee)||3000;
 return l240Start("l240_cup_enter",key,fee,()=>old.call(A,key));
}}
l240Wrap.raceOld=typeof A.startRaceChamp==="function"?A.startRaceChamp:null;
l240Wrap("startRaceChamp",function(){
 return l240Start("l240_race_enter","race",75000,()=>{l240Wrap.raceOld.call(A);if(S.raceChamp)S.raceChamp.prize=75000});
});
if(typeof fbLiveSettle==="function"){const old=fbLiveSettle;fbLiveSettle=function(){
 const live=typeof fbLive==="function"?fbLive():null;
 const action=live&&live.action;
 const fin=live&&typeof fbLiveFinal==="function"?fbLiveFinal(live):null;
 const p=S.football&&S.football.pendingCup;
 const lg=p&&Number.isInteger(p.leagueRound);
 const comp=p&&p.comp;
 const m0=S.money;
 const r=old.apply(this,arguments);
 if(!l240On()||action!=="clubCupPlay")return r;
 if(S.money>m0)S.money=m0;
 const win=!!(fin&&fin.win), draw=!!(fin&&fin.draw);
 if(S.football&&S.football.cups&&S.football.cups[0])S.football.cups[0].prize=0;
 if(S.football&&S.football.events&&S.football.events[0])S.football.events[0].reward=0;
 if(lg){
  const eid=l240Eid("league");
  l240Queue("l240_league_prize",(win?"win":draw?"draw":"loss")+(eid?"|"+eid:""));
  if(S.football.clubLeague&&S.football.clubLeague.finished)l240Queue("l240_league_close","league"+(eid?"|"+eid:""));
 }else{
  const rounds=p&&p.rounds, stage=p&&p.stage;
  const finished=!win||!Number.isInteger(rounds)||stage+1>=rounds;
  if(finished){
   const eid=l240Eid(comp);
   l240Queue("l240_cup_prize",comp+"|"+(win?"win":"loss")+(eid?"|"+eid:""));
  }
 }
 l240Flush();
 return r;
}}
function l240Queue(action,item){
 S.l240q=Array.isArray(S.l240q)?S.l240q:[];
 if(S.l240q.some(x=>x.action===action&&x.item===item))return;
 S.l240q.push({action,item,at:Date.now()});
 try{save()}catch(e){}
}
async function l240Flush(){
 const q=Array.isArray(S.l240q)?S.l240q.slice():[];
 L240.quiet=1;
 try{
  for(const job of q){
   L240.err="";L240.perm=0;
   const out=await l240Transact(job.action,null,job.item);
   if(out){
    S.l240q=(S.l240q||[]).filter(x=>!(x.action===job.action&&x.item===job.item&&x.at===job.at));
    if(job.action==="l240_cup_prize"&&S.football&&S.football.cups&&S.football.cups[0])S.football.cups[0].prize=out.prize||0;
    if(out.prize)toast("Prêmio pago pelo servidor: "+M(out.prize)+".");
   }else if(L240.perm){
    S.l240q=(S.l240q||[]).filter(x=>!(x.action===job.action&&x.item===job.item&&x.at===job.at));
   }
  }
 }finally{L240.quiet=0}
 try{save()}catch(e){}
}
async function l240BootSettle(){
 const boot=window.l240BootLive;
 if(!boot||boot.done||!l240On())return;
 boot.done=1;
 if(boot.action!=="clubCupPlay")return;
 const prize=Math.max(0,Number(boot.prize)||0);
 if(prize>0&&Number(S.money)>=Number(boot.money)+prize)S.money=Number(S.money)-prize;
 const p=boot.pending||{};
 const lg=Number.isInteger(p.leagueRound);
 const win=!!(boot.final&&boot.final.win), draw=!!(boot.final&&boot.final.draw);
 if(lg){
  const eid=l240Eid("league");
  l240Queue("l240_league_prize",(win?"win":draw?"draw":"loss")+(eid?"|"+eid:""));
  if(S.football&&S.football.clubLeague&&S.football.clubLeague.finished)l240Queue("l240_league_close","league"+(eid?"|"+eid:""));
 }else if(p.comp){
  const finished=!win||!Number.isInteger(p.rounds)||p.stage+1>=p.rounds;
  if(finished)l240Queue("l240_cup_prize",p.comp+"|"+(win?"win":"loss")+"|"+l240Eid(p.comp));
 }
 await l240Flush();
}
if(typeof A.rcgo==="function"){const old=A.rcgo;A.rcgo=function(){
 if(!l240On())return old.apply(this,arguments);
 const m0=S.money;const was=!!(S.raceChamp&&S.raceChamp.finished);const r=old.apply(this,arguments);if(S.money>m0)S.money=m0;
 if(!was&&S.raceChamp&&S.raceChamp.finished){
  const eid=l240Eid("race");
  l240Queue("l240_race_prize",(S.raceChamp.playerWon?"win":"loss")+(eid?"|"+eid:""));
  l240Flush();
 }
 return r;
}}

function l240Rar(name){
 const s=String(name||"").normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLowerCase();
 if(s.indexOf("lend")===0)return "lendario";
 if(s.indexOf("epic")===0)return "epico";
 if(s.indexOf("rar")===0)return "raro";
 if(s.indexOf("incom")===0)return "incomum";
 return "comum";
}
function l240SaleOf(kind,key){
 const rows=(L240.q&&L240.q.sell)||[];
 if(kind==="mov"){const r=rows.find(x=>x.kind==="mov"&&x.k===key);return r?r.sale:0}
 if(kind==="relic"){const it=((S.relics&&S.relics.owned)||[]).find(x=>String(x.id)===String(key));const r=rows.find(x=>x.kind==="relic"&&x.k===l240Rar((it&&it.rarity)||key));return r?r.sale:0}
 if(kind==="club"){const r=rows.find(x=>x.kind==="club");return r?r.sale:0}
 const r=rows.find(x=>x.kind==="contract"&&x.k===key);return r?r.sale:0;
}
async function l240Sell(kind,key,remove){
 const sale=l240SaleOf(kind,key);
 const used=Number((L240.q&&L240.q.mint_day)||0), cap=Number((L240.q&&L240.q.mint_cap)||400000), left=Math.max(0,cap-used);
 if(sale>left)return toast("A venda pagaria "+M(sale)+", mas restam "+M(left)+" no teto de hoje. O item continua com você.");
 if(!await uiConfirm("Vender pelo servidor por "+M(sale)+"? É 50% do preço de catálogo. Teto restante hoje: "+M(left)+"."))return;
 const out=await l240Transact("l240_sell",null,kind+"|"+key);
 if(!out)return;
 remove();
 toast("Venda confirmada pelo servidor: "+M(out.sale)+".");
}
l240Wrap("movSell",async function(k){
 await l240Refresh(true);
 await l240Sell("mov",String(k),()=>{try{delete L12().mov[k]}catch(e){}});
});
l240Wrap("relicSell",async function(id){
 await l240Refresh(true);
 await l240Sell("relic",String(id),()=>{if(S.relics)S.relics.owned=(S.relics.owned||[]).filter(x=>x.id!==id)});
});
l240Wrap("clubSell",async function(i){
 const t=S.clubTeam,p=t&&t.players[+i];if(!p)return;
 await l240Refresh(true);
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
 await l240Refresh(true);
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
  if(wage>0)l240Transact("l240_race_wage",Math.min(wage,30000),"wage").then(out=>{if(out)log("Folha do automobilismo no dia real: −"+M(out.wage)+". Teto R$ 30.000 por dia UTC.")});
  if(S.org)l240Transact("l240_org_day",null,"org");
 }
 return r;
}}

 ["bj","sin","rol","dartStart","maPack","cgBuy"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;if(!old)return;
 A[name]=function(){if(l240On())return toast("🛡️ Isto continua oculto online: o resultado ou a carta ainda seria decidido no aparelho. Nada foi cobrado.");return old.apply(this,arguments)};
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
if(typeof l238ApplyRestart==="function"){const old=l238ApplyRestart;l238ApplyRestart=function(){
 const r=old.apply(this,arguments);
 try{L240.q=null;L240.stamp=0;l240Refresh(true)}catch(e){}
 return r;
}}
function l240CompBusy(){
 const F=S.football||{};
 if(F.live||F.pendingCup)return true;
 if(F.clubLeague&&!F.clubLeague.finished)return true;
 if(S.raceChamp&&!S.raceChamp.finished)return true;
 return false;
}
async function l240Sync(){
 if(!l240On())return;
 await l240BootSettle();
 const uid=typeof l43Sess==="function"&&l43Sess()&&l43Sess().uid;
 const fund=(L240.q.offers||[]).filter(o=>o.kind==="lend"&&o.accepted_at&&o.from_user===uid);
 for(const o of fund){
  const key=String(o.id);
  L240.fundWait=L240.fundWait||{};
  if(L240.fundWait[key]&&Date.now()<L240.fundWait[key])continue;
  const seen=!!(L240.fundSaid&&L240.fundSaid[key]);
  L240.quiet=seen?1:0;
  const out=await l240Transact("l240_loan_fund",null,o.id);
  L240.quiet=0;
  if(out)toast("Empréstimo pago pelo servidor: "+M(out.principal)+".");
  else{
   L240.fundSaid=L240.fundSaid||{};
   L240.fundSaid[key]=1;
   L240.fundWait[key]=Date.now()+60000;
  }
 }
 if(L240.q.inbox>0){
  const inn=await l240Transact("l240_inbox",null,"inbox");
  if(inn&&inn.claimed)toast("Recebido pelo servidor: "+M(inn.claimed)+".");
 }
 if(!l240CompBusy()&&(L240.q.entries||[]).some(e=>e.stale)){
  const back=await l240Transact("l240_entry_stale",null,"stale");
  if(back&&back.refund)toast("Inscrição parada reembolsada pelo servidor: "+M(back.refund)+".");
 }
 await l240Flush();
}
setInterval(()=>{try{if(typeof l43Sess==="function"&&l43Sess()&&(!L240.q||Date.now()-L240.stamp>15000))l240Refresh(true).then(()=>l240Sync())}catch(e){}},8000);
try{l240Refresh(true).then(()=>l240Sync())}catch(e){}
function l240Panel(){
 if(!l240On())return "";
 const q=L240.q||{}, uid=typeof l43Sess==="function"&&l43Sess()&&l43Sess().uid;
 const offers=(q.offers||[]).map(o=>{
  const mine=o.from_user===uid;
  const other=mine?o.to_user:o.from_user;
  const nome=(typeof l48Nick==="function"&&l48Nick(other))||"vizinho";
  const wait=o.kind==="lend"&&o.accepted_at;
  const btns=wait?(mine?B("Pagar","l240Fund",o.id,"y")+B("Cancelar","l240Cancel",o.id,"s2"):"<small>Aguardando o credor pagar.</small>"):(mine?B("Cancelar","l240Cancel",o.id,"s2"):B("Aceitar","l240Accept",o.id,"y")+B("Recusar","l240Decline",o.id,"s2"));
  return `<div class="it"><div><b>${o.kind==="lend"?"Oferta":"Pedido"} de ${esc(nome)} · ${M(o.principal)}</b><br><small>Juros 2% · vence em 48 h${wait?" · aceita, falta o pagamento":""}</small></div>${btns}</div>`;
 }).join("");
 const loans=(q.loans||[]).map(o=>{
  const owe=o.borrower===uid;
  const left=Math.max(0,(o.due||0)-(o.collected||0));
  return `<div class="it"><div><b>${owe?"Você deve":"A receber"} · ${M(left)}</b><br><small>Prazo 7 dias · juros 2%</small></div>${owe?B("Devolver","l240PayLoan",o.id,"y"):""}</div>`;
 }).join("");
 const inbox=Number(q.inbox)||0;
 return `<div class="card"><h2>Empréstimos</h2><p class="rpg-hint">O credor só paga quando o pedido é aceito. Oferta sem resposta em 48 h é cancelada.</p>${inbox?B("Receber "+M(inbox),"l240ClaimInbox","","g"):""}${offers||"<p>Nenhuma oferta aberta.</p>"}${loans||"<p>Nenhum empréstimo aberto.</p>"}</div>`;
}
A.l240Cancel=async function(id){if(!l240On())return;const out=await l240Transact("l240_loan_cancel",null,id);if(out)toast("Oferta cancelada. Nada ficou cobrado.")};
A.l240Decline=async function(id){if(!l240On())return;const out=await l240Transact("l240_loan_decline",null,id);if(out)toast("Pedido recusado.")};
A.l240ClaimInbox=async function(){if(!l240On())return;const out=await l240Transact("l240_inbox",null,"inbox");if(out)toast("Recebido pelo servidor: "+M(out.claimed)+".")};
if(typeof VW!=="undefined"&&typeof VW.viz==="function"){const old=VW.viz;VW.viz=function(){
 let h=l240Panel()+old.apply(this,arguments);
 if(l240On()&&typeof L48!=="undefined"&&L48.open)h+=`<div class="card">${B("Pedir empréstimo","l240AskLoan",L48.open,"y")}</div>`;
 return h;
}}
if(typeof relSV==="function"){const old=relSV;relSV=function(r){if(!l240On())return old.apply(this,arguments);const rows=(L240.q&&L240.q.sell)||[];const hit=rows.find(x=>x.kind==="relic"&&x.k===l240Rar(r&&r.rarity));return hit?hit.sale:0}}
if(typeof l156CVal==="function"){const old=l156CVal;l156CVal=function(c){if(!l240On())return old.apply(this,arguments);return l240SaleOf("contract","coach")||old.apply(this,arguments)}}
if(typeof VW!=="undefined"&&typeof VW.fut==="function"){const old=VW.fut;VW.fut=function(){
 let h=old.apply(this,arguments);
 if(!l240On())return h;
 return h.replace(/vitória R\$[^<]*/g,"prêmio pago pelo servidor, até o valor da taxa").replace(/Campeão[^<]{0,40}/g,m=>m);
}}
if(typeof l48Dividas==="function"){const old=l48Dividas;l48Dividas=function(){if(l240On())return "";return old.apply(this,arguments)}}
try{l240Refresh(true)}catch(e){}
try{L81_LOG.unshift(["Lote 240","29/12/2026","O que estava pausado volta pelo servidor","SERVIDOR\n- Empréstimo entre vizinhos, banco próprio, escritório, ligas, revendas e algumas rendas passam pelo servidor.\n- Cassino local, pacotes de cartas, compra inteligente e auto anunciar continuam ocultos.\n- Aluguel abaixo de 70% de conservação paga proporcionalmente."])}catch(e){}
