/* Lote 247 — jogo local + armazenamento e operações compartilhadas na nuvem. */
l231Strict=()=>false;
l231Settle=()=>{L231.group=null};
l245ClientPermit=()=>true;
l238DebitAllowed=()=>true;
l238GuardCall=(fn,self,args)=>fn.apply(self,args);
l238InstallGuards=()=>{};
const L247_KEEP=new Set(("dep wd wdHalf depCustom wdCustom loan repay day cdbApply cdbBreak fiiApply fiiAll fiiHalf fiiRedeem rol ltbuy bj hit stand l85BjDbl l95Trade pres reset l63New l48Lend l48Pay l48Assoc l39BkNew l39BkAg l39BkPut l39BkTake l43Now l52Money l105CcAdm l53FiiAdd l53FiiSub l49Set l49Edit l87Mundo").split(" "));
const L247_LOCAL=("l82Cv biz bizSell l33BizMgr l33BizMk l34BizAll brbuild fbuild ffbuild brew fmake ffmake dbuy dbuyQty dsell dsellall dsellQty dsellgroup buyRawN buyRaw dartStart dartThrow jobShift fight eat sleep heal gym gymBox gymXp trainStamina buyHeatKit rpgBagExpand rpgBuyPower plan hsBuy hsRef hsEat bail movSell relicSell clubSell rpgRelSellAll l24RestEnter l24RestBuy l24RestPay l24RestLeave ybScout ybSell imvBuy imvRefresh imvSell imvFix l33ImvLv l33AgRef l33AgBuy l33AgAd l33AgBuyNow l33AgRefNow l40ExGo l40ExAns l40EscNew l40EscUp clubCup startRaceChamp rcgo crime story tutClaim conq org l97Sci sin maPack cgBuy hospTreat hospMed hospVac hospPlan hospDischarge").split(" ");
for(const k of Object.keys(L247_BASE_A)){
 const cur=A[k];
 // Remove blanket guards, never replace upgraded account/admin actions or shared money routes.
 if(!L247_KEEP.has(k)&&typeof L247_BASE_A[k]==="function"&&(L247_LOCAL.includes(k)||cur?._l238g))A[k]=L247_BASE_A[k];
}
for(const k of L247_LOCAL)if(typeof L247_BASE_A[k]==="function"&&!L247_KEEP.has(k))A[k]=L247_BASE_A[k];
// Restore daily functions wrapped by the blanket L238 scan, except official bank and financial instruments.
for(const [k,fn] of Object.entries(L247_BASE_DAILY)){
 if(k==="l39BkDay"||k==="l27Iptu"||k==="l211Close"||k==="l168Pay"||k==="collectWealthTax"||k==="l223TaxDaily"||k==="l27IR")continue;
 if(window[k]?._l238p)window[k]=fn;
}
pay=L247_BASE_F.pay;l214Debit=L247_BASE_F.l214Debit;l214CCAdj=L247_BASE_F.l214CCAdj;l33Bank=L247_BASE_F.l33Bank;l227T=L247_BASE_F.l227T;
l91Renda=L247_BASE_F.l91Renda;clubDaily=L247_BASE_F.clubDaily;settleIndustry=L247_BASE_F.settleIndustry;imvDaily=L247_BASE_F.imvDaily;l40EscDay=L247_BASE_F.l40EscDay;
imvSmartBuy=L247_BASE_F.imvSmartBuy;l34BizAuto=L247_BASE_F.l34BizAuto;l23AutoSell=L247_BASE_F.l23AutoSell;
l156CSell=L247_BASE_F.l156CSell;l156YBuy=L247_BASE_F.l156YBuy;l156YSell=L247_BASE_F.l156YSell;l156YVal=L247_BASE_F.l156YVal;l156CVal=L247_BASE_F.l156CVal;relSV=L247_BASE_F.relSV;
l147Buy=L247_BASE_F.l147Buy;l159Buy=L247_BASE_F.l159Buy;l30QuizEnd=L247_BASE_F.l30QuizEnd;l40Resolve=L247_BASE_F.l40Resolve;l39CrP=L247_BASE_F.l39CrP;
l24RestGen=L247_BASE_F.l24RestGen;l24RestPrice=L247_BASE_F.l24RestPrice;l24RestInside=L247_BASE_F.l24RestInside;l24RestList=L247_BASE_F.l24RestList;
clubMatch=L247_BASE_F.clubMatch;startClubLeague=L247_BASE_F.startClubLeague;fbLiveSettle=L247_BASE_F.fbLiveSettle;l23Result=L247_BASE_F.l23Result;
newDay=L247_BASE_F.newDay;
// Monetary RPCs use a revision and must finish before the simulation can modify its financial state.
step=function(){if(L232.busy||L238.busy||L243.busy)return;return L247_BASE_F.step.apply(this,arguments)};
check=function(){if(L232.busy||L238.busy||L243.busy)return;return L247_BASE_F.check.apply(this,arguments)};
settleCDB=function(){if(!l43Sess())return L247_BASE_F.settleCDB.apply(this,arguments)};
settleFII=function(){if(!l43Sess())return L247_BASE_F.settleFII.apply(this,arguments)};
// No second local settlement for a server-backed match already paid at entry.
{const official=l208Settle;l208Settle=function(g){return g?.l246Id?official.apply(this,arguments):L247_BASE_F.l208Settle.apply(this,arguments)}}
{const official=l208New;l208New=function(){return l43Sess()&&(L246.stats?.pool||l208Solo()?.l246Id&&!l208Solo()?.l246Paid)?official.apply(this,arguments):L247_BASE_F.l208New.apply(this,arguments)}}
// Do not generate two payouts for the same local action. Existing protocol recovery stays available.
l240BootSettle=async()=>{};
l238Enqueue=()=>{};
l238Pump=async()=>{};
l241Relabel=()=>{if(typeof ACH!=="undefined")ACH.forEach((a,i)=>{if(L247_BASE_ACH[i]!==undefined)a[2]=L247_BASE_ACH[i]})};
l241Relabel();
A.rol=function(c){return l43Sess()?l232Run("roulette",Math.floor(l15Bet()*100)/100,c):L247_BASE_A.rol.apply(this,arguments)};
l238GuitarAmt=()=>l26Dip("mus")?10000:2000;
l238GuitarPay=(v)=>{l227T("mapa__pagar",S).money+=v;};
VW.oab=function(){return L247_BASE_VW.oab.apply(this,arguments)+l245Panel("exam")};
// Official real-estate portfolio retained separately; use the original legacy ids for older assets.
{const live=VW.imv;VW.imv=function(){return L247_BASE_VW.imv.apply(this,arguments)+(l43Sess()?live.apply(this,arguments).replace("A Imobiliária automática fica oculta online.","A carteira oficial é separada das propriedades locais."):"")}}
for(const k of ["imvBuy","imvSell","imvFix"]){
 const local=A[k],online=L247_OFFICIAL_IMV[k];
 A[k]=function(id){const hit=k==="imvBuy"?l239Catalog().some(c=>String(c.k)===String(id)):l239Owned().some(c=>String(c.id)===String(id));return l43Sess()&&hit?online.apply(this,arguments):local.apply(this,arguments)};
}
{const local=A.imvRefresh;A.imvRefresh=function(){const r=local.apply(this,arguments);if(l43Sess())void l239Refresh(true);return r}}
l234WouldReject=function(o){
 const cloud=l234Cloud();if(!o)return "";
 for(const k of ["money","bank"]){if(cloud&&l234Same(o[k],cloud[k]))continue;const p=l224Parts(o[k]);if(!p||p.n<0n||p.scale>2||Number(o[k])>90071992547409.91)return "UNSAFE_BRL_PRECISION"}
 return "";
};
// An old rejection is not a reason to discard the local save; allow one explicit retry.
// Conflicts, admin commands, quarantined data and unknown payment receipts retain their recovery flow.
{const old=A.l43Now;A.l43Now=async function(){
 if(l43Sess()&&L43.paused&&/CD3_L231_BLOCKED|UNVERIFIED_BRL|SERVER_TRANSACTION_REQUIRED/.test(String(L43.msg||L234.reason||""))&&!l243Pending(l43Sess().uid,+CD3_SLOT)){
  L43.paused=0;L43.msg="";l234ClearNotice();
 }
 return old.apply(this,arguments)
}}
l246Card=function(){return l43Sess()?C("Economia compatível · v247","<p>As mecânicas locais voltaram a funcionar. Seus saves, histórico e operações oficiais continuam na nuvem. Ganhos locais são registrados, mas a origem não é comprovada pelo servidor.</p><p>Operações entre jogadores e instrumentos do banco permanecem no servidor.</p>"):""};
l233Legacy=function(){return '<div class="card l233-legacy"><b>Jogabilidade clássica</b><small>O patrimônio local voltou a ter suas funções; operações oficiais são independentes.</small></div>'};
try{L81_LOG.unshift(["Lote 247","31/12/2026","Compatibilidade de lançamento","Hospital e CCoin, compras, mapa, profissões, minigames, futebol, corridas, negócios e indústria: regras locais restauradas. Nuvem, extrato, autenticação e operações oficiais preservados. Ganhos locais não são provas de resultado."])}catch(e){}
