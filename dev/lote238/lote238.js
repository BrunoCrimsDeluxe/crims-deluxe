/* ===== Lote 238 · para de perder dinheiro online e devolve renda pelo servidor ===== */
var L238={uid:null,q:null,stamp:0,busy:false,tick:0};
const L238_BACK="Isso volta pelo servidor. Nada foi cobrado.";
function l238Online(){try{return typeof l232Online==="function"?l232Online():!!(typeof l43Sess==="function"&&l43Sess())}catch(e){return false}}
function l238Notice(msg){try{toast(msg||L238_BACK)}catch(e){}}
function l238PayAllow(tag){
 if(!tag)return false;
 if(/^vida__/.test(tag))return true;
 if(tag==="trabalho__gym"||tag==="trabalho__plan"||tag==="trabalho__trainStamina")return true;
 if(tag==="imoveis__imvRefresh"||tag==="imoveis__imvBuy")return true;
 if(/^trabalho__/.test(tag)||/^loja__/.test(tag)||/^vida__/.test(tag))return true;
 return false;
}
function l238DenyTag(tag){
 return /cassino__|futebol__yb|futebol__l156Y|futebol__fpick|futebol__wcBet|futebol__wcRegister|corridas__underground|loteria__ltbuy|hexen__l90Comprar|hexen__cgBuy/.test(String(tag||""));
}
if(typeof pay==="function"){const old=pay;pay=function(c){
 if(l238Online()){
  const tag=typeof L227_TAG!=="undefined"?L227_TAG:null;
  if(l238DenyTag(tag)||!l238PayAllow(tag)){l238Notice("🛡️ "+L238_BACK);return 0}
 }
 return old.apply(this,arguments);
}}
function l238PauseDaily(){
 if(typeof clubDaily==="function"){const old=clubDaily;clubDaily=function(){if(l238Online())return;return old.apply(this,arguments)}}
 if(typeof settleIndustry==="function"){const old=settleIndustry;settleIndustry=function(){if(l238Online())return;return old.apply(this,arguments)}}
 if(typeof l27Iptu==="function"){l27Iptu=function(){return 0}}
 if(typeof l211Close==="function"){l211Close=function(){return false}}
 if(typeof l168Pay==="function"){l168Pay=function(){return 0}}
 if(typeof collectWealthTax==="function"){collectWealthTax=function(){return 0}}
 if(typeof l223TaxDaily==="function"){const old=l223TaxDaily;l223TaxDaily=function(){const q=old.apply(this,arguments)||{};if(l238Online())return {gross:q.gross||0,net:q.net||0,ir:0,rate:0};return q}}
 try{IMV_BUY_TAX=0;IMV_SELL_FEE=0}catch(e){}
}
l238PauseDaily();
function l238Block(name,msg){
 const old=typeof A[name]==="function"?A[name]:null;
 if(old)A[name]=function(){if(l238Online())return l238Notice(msg||("🛡️ "+L238_BACK));return old.apply(this,arguments)};
}
["ybScout","ybSell"].forEach(k=>l238Block(k,"🛡️ A base de jovens volta pelo servidor. Nada foi cobrado."));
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
  if(l207SameSession(s)){L238.q=q;L238.stamp=Date.now()}
  return q;
 }catch(e){return L238.q}
}
function l238Enabled(){return L238.q?.enabled===true&&L238.uid===l43Sess()?.uid}
async function l238Run(action,amount=null,item=null){
 if(!l238Online()){toast("Entre na conta para usar o servidor.");return null}
 if(L238.busy||(typeof L232!=="undefined"&&L232.busy)||(typeof L43!=="undefined"&&L43.busy)){toast("Aguarde a operação em andamento.");return null}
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
  if(!l232Patch(owner,s,snapshot,r)){if(l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg="Pagamento registrado; confira o save oficial."}toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");return null}
  return r.outcome||{};
 }catch(e){toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):String(e.message||e)));return null}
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
 const out=await l238Run("l238_youth_sell",null,y.id||y.n);
 if(!out)return;
 t.youth.splice(+i,1);
 log("💵 Jovem vendido pelo servidor por "+M(out.money)+".");
}

function l238WrapCasino(){
 if(typeof pacEnd==="function"){const old=pacEnd;pacEnd=function(full){
  if(!l238Online())return old.apply(this,arguments);
  const P=typeof pacG==="function"?pacG():null;if(!P||P.done)return;
  P.done=1;const n=typeof pacCount==="function"?pacCount(P):0;
  l238Run("l238_pac_end",n,String(P.md||1)).then(out=>{
   const g=out?Number(out.money)||0:0;P.got=g;P.res=g>(P.bet+(P.paid||0))?"win":"lose";
   if(out)log("🂡 Paciência liquidada pelo servidor: "+M(g)+".");
   else log("🂡 Paciência encerrada. O prêmio só entra depois da confirmação do servidor.");
   try{pacRender()}catch(e){}
  });
 }}
 if(typeof pacStock==="function"){const old=pacStock;pacStock=function(){
  if(!l238Online())return old.apply(this,arguments);
  const P=typeof pacG==="function"?pacG():null;if(!P||P.done)return;
  if(P.stock.length){const n=Math.min(P.md,P.stock.length);for(let i=0;i<n;i++)P.waste.push(P.stock.pop());P.mv++;P.msg="";P.nw={w:n};return}
  if(!P.waste.length)return;
  const cost=typeof pacRcCost==="function"?pacRcCost(P):Math.round(P.bet*.1*P.pass);
  if(S.money<cost){P.msg="Rodar o monte custa "+M(cost)+" e você não tem saldo.";return typeof pacNo==="function"?pacNo(P,P.msg):toast(P.msg)}
  l238Run("l238_pac_recycle").then(out=>{if(!out)return;P.paid=(P.paid||0)+Number(out.cost||cost);P.stock=P.waste.reverse();P.waste=[];P.pass++;P.msg="Monte recolocado por "+M(out.cost||cost)+". A próxima custa "+M(out.next||0)+".";try{pacRender();save()}catch(e){}});
 }}
 if(typeof pacPrize==="function"){const old=pacPrize;pacPrize=function(P){if(!l238Online())return old(P);const pc=P&&P.md===3?.30:.25;return Math.round((P.bet||0)*pc*(typeof pacCount==="function"?pacCount(P):0))}}
 try{
  const G=L118_G&&L118_G.pac;if(G&&G.click){const old=G.click;G.click=function(k,p){
   if(l238Online()&&k==="go"){
    const bet=typeof l15Bet==="function"?l15Bet():1000;
    if(S.money<bet)return toast("Faltam "+M(bet-S.money)+".");
    l238Run("l238_pac_start",bet).then(out=>{if(!out)return;l118S().pac=pacNew(bet,pacMd());try{R(1)}catch(_){}pacRender()});
    return;
   }
   return old.apply(this,arguments);
  }}
 }catch(e){}
 ["bj","sin","rol","dartStart"].forEach(k=>l238Block(k,"🛡️ Este jogo de cassino volta pelo servidor. Dardos e roleta verificados continuam no painel. Nada foi cobrado."));
}
l238WrapCasino();

if(typeof clubMatch==="function"){const old=clubMatch;clubMatch=function(kind){
 if(!l238Online())return old.apply(this,arguments);
 const m0=S.money,t=S.clubTeam,cash0=t?t.cash:0;
 const r=old.apply(this,arguments);
 if(S.money!==m0)S.money=m0;if(t)t.cash=cash0;
 if(kind!=="friendly")l238Run("l238_club_match",null,"random").then(out=>{if(out&&out.prize)log("⚽ Premiação confirmada pelo servidor: "+M(out.prize)+".")});
 else log("⚽ Amistoso encerrado. Sem premiação.");
 return r;
}}
if(typeof A.crime==="function"){const old=A.crime;A.crime=function(i){
 if(!l238Online())return old.apply(this,arguments);
 const c=typeof CR!=="undefined"?CR[+i]:null;if(c&&S.lv<c[6])return toast("Requer nível "+c[6]);
 l238Run("l238_crime",null,String(+i||0)).then(out=>{
  if(!out)return;
  S.st.cr=(S.st.cr||0)+1;
  if(out.ok)log("✅ "+(c?c[0]:"Crime")+": +"+M(out.money)+" (servidor).");
  else log("❌ Crime falhou. Multa do servidor: "+M(out.fine||0)+".");
 });
}}
if(typeof A.tutClaim==="function"){const old=A.tutClaim;A.tutClaim=function(k){
 if(!l238Online())return old.apply(this,arguments);
 const T=typeof L8==="function"?L8().tut:null,t=typeof TUT!=="undefined"?TUT.find(x=>x[0]===k):null;
 if(!t||(T&&T.done[k])||!t[3]())return;
 if(!t[4]){if(T)T.done[k]=1;return}
 l238Run("l238_tut",null,k).then(out=>{if(!out)return;if(T)T.done[k]=1;toast("Tarefa concluída · +"+M(out.money)+" (servidor)")});
}}
function l238CasaOk(){const c=(S.l7&&S.l7.casa)||{};return ["cofre","quarto","gar","lab"].every(k=>Number(c[k])>=3)}
if(typeof check==="function"){const old=check;check=function(){
 if(!l238Online())return old.apply(this,arguments);
 if(typeof ACH==="undefined")return;
 ACH.forEach((a,i)=>{
  if(S.ach[i])return;
  let ok=false;try{ok=!!a[1]()}catch(e){ok=false}
  if(a[0]==="Casa completa")ok=l238CasaOk();
  if(!ok)return;
  S.ach[i]=1;S.res=(S.res||0)+20;
  if(a[2]>0){
   const key=a[0]==="Casa completa"?"casa":a[0]==="Primeiro crime"?"cr1":a[0]==="Nível 5"?"lv5":a[0]==="Nível 10"?"lv10":a[0]==="5 vitórias no blackjack"?"bj5":null;
   if(key)l238Run("l238_ach",null,key).then(out=>{if(out)log("🏆 Meta: "+a[0]+" (+"+M(out.money)+", servidor).")});
   else log("🏆 Meta: "+a[0]+". O prêmio em dinheiro desta meta ainda não é pago pelo servidor.");
  }else log("🏆 Meta: "+a[0]+".");
 });
}}
function l238GuitarPay(valor){
 if(!l238Online()){l227T("mapa__pagar",S).money+=valor;return}
 l238Run("l238_guitar",null,valor>=10000?"mus":"ok").then(out=>{if(out){try{l141Msg("🎸 +"+M(out.money)+" · servidor",1400)}catch(e){}log("🎸 Show pago pelo servidor: +"+M(out.money)+".")}});
}

if(typeof A.reset==="function"){const old=A.reset;A.reset=async function(){
 if(!l238Online())return old.apply(this,arguments);
 if(!await uiConfirm("Reiniciar este slot pelo servidor?\nO saldo volta a R$ 5.000. Os limites anti-farm da conta continuam."))return;
 const out=await l238Run("l238_restart");
 if(out)toast("Slot reiniciado pelo servidor. Saldo R$ 5.000.");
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
if(typeof l233JobCard==="function"){
 l233JobCard=function(){
  const q=L233.q||{},en=l233Enabled(),sh=q.shift,local=sh&&Number(sh.slot)===Number(CD3_SLOT),pending=sh&&!sh.claimed_at;
  const wait=l238JobWait(sh),held=!!(pending||wait);
  const parts=sh?Number(sh.parts)||0:0;
  let h=l233Header("💼 Expedientes verificados","Jardineiro e Pescador: 4 expedientes de 5 minutos por conta a cada 20 minutos reais. Cada um paga 1/4 do salário antigo. O relógio é do servidor.");
  if(wait)h+='<p>Próximo expediente em <b>'+esc(wait)+'</b> · '+parts+'/4 neste ciclo.</p>';
  if(pending)h+='<p>Expediente em andamento · '+esc(l233Catalog("job").find(c=>c.k===sh.k)?.label||sh.k)+' · slot '+sh.slot+' · pronto '+l232When(sh.ready_at)+'</p>'+B("Receber salário","l233JobClaim","","g",!en||!local||!l233Ready(sh.ready_at));
  for(const c of l233Catalog("job")){const xp=Number(q.xp?.[c.k]||0),m=xp>=360?3:xp>=180?2.2:xp>=90?1.7:xp>=30?1.3:1;h+='<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>'+xp+' XP verificado · '+l233Cash(c.base_income*20*m/4)+' por expediente (1/4)</small></div>'+B(held&&wait?"Aguarde "+wait:"Iniciar expediente","l233JobStart",c.k,"y",!en||!!held)+'</div>'}
  return h+'<p class="rpg-hint">O total a cada 20 minutos permanece o mesmo. O botão mostra a contagem regressiva.</p></div>';
 };
}
if(typeof l233BizCard==="function"){
 const prev=l233BizCard;
 l233BizCard=function(){
  const a=l233Assets(),en=l233Enabled(),due=l233Due();
  let h=l233Header("🏢 Negócios verificados","A manutenção sai só da renda do negócio (10% a 25% conforme o nível) e vai para o tesouro. A carteira não é cobrada.");
  h+='<div class="l232-grid"><div><small>Renda líquida disponível</small><b>'+l233Cash(due)+'</b></div><div><small>Período</small><b>20 min</b></div></div>'+B("Receber renda","l233BizClaim","","g",!en||due<=0);
  h+='<div class="l233-list">'+l233Catalog("biz").map(c=>{
   const x=a[c.k]||{},lv=Number(x.level)||0,gross=Number(x.gross!=null?x.gross:x.income)||0,up=Number(x.upkeep)||0,net=Number(x.income)||0;
   const rate=lv?Math.min(25,10+1.67*(lv-1)):10;
   return '<div class="l233-row"><div><b>'+esc(c.label)+'</b><small>Nível '+lv+'/10 · bruto '+l233Cash(gross)+' − manutenção '+l233Cash(up||gross*rate/100)+' = líquido '+l233Cash(net||gross*(1-rate/100))+'/período · manutenção '+rate.toFixed(0)+'%</small></div>'+B(lv>=10?"Nível máximo":"Comprar "+l233Cash(l233Price(c,x)),"l233BizBuy",c.k,"y",!en||lv>=10)+'</div>';
  }).join("")+'</div>';
  return h+'<p class="rpg-hint">Antes de comprar: bruto − manutenção = líquido. Imposto de renda, IPTU, grandes fortunas e taxas de compra/venda de imóvel foram desligados.</p></div>';
 };
 const prevNeg=VW.neg;
 if(typeof prevNeg==="function")VW.neg=function(){const html=prevNeg.apply(this,arguments);if(!l232Online())return html;return html};
}
if(typeof l27TaxCard==="function"){l27TaxCard=function(){return '<div class="card"><h2>🏛️ Impostos</h2><p class="rpg-hint">Imposto de renda, IPTU e imposto sobre grandes fortunas foram desligados. Negócios pagam manutenção só sobre a própria renda.</p></div>'}}
if(typeof l168Card==="function"){l168Card=function(){return '<div class="card l168-tx"><h2>🏛️ Impostos</h2><p class="rpg-hint">O imposto sobre grandes fortunas foi desligado. A manutenção dos negócios vai para o tesouro.</p></div>'}}

function l238LuxCard(){
 const items=(L238.q&&L238.q.luxury)||[{k:"iate",label:"Iate particular",price:5000000},{k:"cobertura",label:"Cobertura na orla",price:8000000},{k:"jato",label:"Jato executivo",price:15000000}];
 return '<div class="card"><h2>🛥️ Luxo de fim de jogo</h2><p class="rpg-hint">Compras cosméticas confirmadas no servidor. Não geram renda.</p>'+items.map(x=>'<div class="l233-row"><div><b>'+esc(x.label)+'</b><small>'+l233Cash(x.price)+'</small></div>'+B("Comprar","l238Lux",x.k,"y",!l238Enabled())+'</div>').join("")+'</div>';
}
A.l238Lux=async k=>{if(!await uiConfirm("Comprar este item de luxo? O débito é feito no servidor."))return;const out=await l238Run("l238_luxury",null,k);if(out)toast("Compra confirmada: "+(out.label||k))};
{const old=VW.sys;if(typeof old==="function")VW.sys=function(){const h=old.apply(this,arguments);if(!l238Online())return h;l238Refresh();return h+l238LuxCard()}}

{const old=A.l90Comprar;if(typeof old==="function")A.l90Comprar=async function(aid){
 if(!l238Online())return old.apply(this,arguments);
 const a=L90.anu.find(x=>String(x.id)===String(aid));if(!a)return toast("Esse anúncio não existe mais.");
 const c=MA_ID[a.carta];if(!c)return toast("Carta desconhecida.");
 const p=+a.preco,fee=Math.round(p*0.05*100)/100;
 if(!await uiConfirm("Comprar "+c[1]+" por "+M(p)+"?\nTaxa entre jogadores: "+M(fee)+" (5%), vai para o tesouro.\nTotal: "+M(p+fee)+"."))return;
 const paid=await l238Run("l238_p2p_fee",p,String(aid));
 if(!paid)return;
 try{await l90Rpc("cg_comprar",{p_id:+aid});const G=MAS();G.col[a.carta]=(G.col[a.carta]||0)+1;log("🃏 Compra P2P confirmada. Taxa "+M(paid.fee)+" ao tesouro.");toast("Carta na coleção.")}catch(e){toast("⚠️ "+(typeof l90Err==="function"?l90Err(e):e))}
 await l90Load(true);
}}

if(typeof log==="function"){const old=log;log=function(m){
 const t=String(m||"");
 if(l238Online()&&/\+|ganhou|Premiação|Você ganhou|vendido por/i.test(t)&&!/servidor|confirmad/i.test(t))return;
 return old.apply(this,arguments);
}}

setInterval(()=>{if(!l238Online()||document.hidden)return;if(typeof V!=="undefined"&&V==="job"){try{R(1)}catch(e){}}},1000);
try{L81_LOG.unshift(["Lote 238","29/12/2026","Economia online sem perdas e renda pelo servidor","ECONOMIA ONLINE\n- No online, cobrança local só segue se a ação puder ser paga no servidor. Folha do clube, IPTU, impostos e apostas sem prêmio foram pausados.\n- Expedientes em 4 partes de 5 minutos, com contagem regressiva. Reiniciar passa pelo servidor (R$ 5.000).\n- Partidas, crimes iniciais, tutorial, metas, paciência, base, violão e luxo com teto e livro-caixa.\n- Manutenção dos negócios no lugar dos impostos. Taxa só em troca entre jogadores."])}catch(e){}
