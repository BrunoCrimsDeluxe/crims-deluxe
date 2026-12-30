/* ===== Lote 245 — fronteira monetária estrita ===== */
const L245={key:"",q:null,loading:false,stamp:0,error:""};
const L245_BLOCK="🛡️ Operação sem comprovação no servidor. Nenhum valor cobrado.";
function l245Online(){return !!l43Sess()}
function l245Unproven(){try{l238Notice(L245_BLOCK)}catch(e){toast(L245_BLOCK)}return false}
function l245ClientPermit(){return !l245Online()||!!L224_SUSPEND}
// Restore the entire financial vector, including debits, not just increases.
l231Settle=function(){
 const g=L231.group;if(!g)return;L231.group=null;
 if(g.owner!==S||!l245Online())return;
 const r=g.raw,b=g.values;
 if(!L224_ACCOUNTS.some(k=>l231Compare(l224Account(r,k),b[k])!==0)&&JSON.stringify(r.cdb||[])===JSON.stringify(g.cdb))return;
 r.money=g.cash;r.bank=g.bank;r.fii=g.fii;r.cdb=g.cdb;r.loan=g.loan;
 if(g.carry===undefined)delete r.l214BankCarry;else r.l214BankCarry=g.carry;
 if(r.l82){if(g.cc===undefined)delete r.l82.cc;else r.l82.cc=g.cc;if(g.ccu===undefined)delete r.l82.ccu;else r.l82.ccu=g.ccu}
 // Journal events from attempted changes cannot represent a posted transaction.
 l224Clear(r);L231.held++;if(Date.now()-L231.lastNotice>60000){L231.lastNotice=Date.now();toast(L245_BLOCK)}
};
{const old=pay;pay=function(c){if(!l245ClientPermit()&&Number(c)!==0)return l245Unproven();return old.apply(this,arguments)}}
{const old=l214Debit;l214Debit=function(a,k,n){if(!l245ClientPermit()&&["money","bank"].includes(k)&&Number(n)!==0)return l245Unproven();return old.apply(this,arguments)}}
{const old=l33Bank;l33Bank=function(c){if(!l245ClientPermit()&&Number(c)!==0)return l245Unproven();return old.apply(this,arguments)}}
{const old=l214CCAdj;l214CCAdj=function(G,delta){if(!l245ClientPermit()&&l214Units(delta)!==0n)return l245Unproven();return old.apply(this,arguments)}}
l238DebitAllowed=l245ClientPermit;
const L245_LEGACY_BLOCK=new Set(["l240_league_enter","l240_cup_enter","l240_race_enter","l240_league_prize","l240_cup_prize","l240_race_prize","l240_police","l240_sell","l240_race_wage","l240_org_day","l240_exam","l240_exam_pass","l240_office_new","l240_office_day","l240_org_start","l240_org_claim"]);
{const old=l240Transact;l240Transact=function(action,amount,item){if(l245Online()&&L245_LEGACY_BLOCK.has(action)){L240.perm=1;L240.err="CD3_L245_UNPROVEN";return Promise.resolve(null)}return old.apply(this,arguments)}}
{const old=l240Queue;l240Queue=function(action,item){if(l245Online()&&L245_LEGACY_BLOCK.has(action))return;return old.apply(this,arguments)}}
{const old=l240Sell;l240Sell=function(){if(l245Online())return l245Unproven();return old.apply(this,arguments)}}
{const old=l238Run;l238Run=function(action,amount,item,quiet){
 if(l245Online()&&action==="l238_tut"){if(!["wk","cr","biz","gym"].includes(item))return Promise.resolve(null);return l243Run("l245_tut",null,item)}
 if(l245Online()&&(action==="l238_club_match"||action==="l238_guitar"||action==="l238_ach"&&!["cr1","cr25","job50"].includes(item)))return Promise.resolve(null);
 return old.apply(this,arguments)
}}
{const old=l238Enqueue;l238Enqueue=function(kind,k){if(l245Online()&&!(kind==="tut"?["wk","cr","biz","gym"]:["cr1","cr25","job50"]).includes(k))return;return old.apply(this,arguments)}}
{const old=l238Pump;l238Pump=function(){if(l245Online()&&Array.isArray(S.l238q))S.l238q=S.l238q.filter(x=>x.done||(x.kind==="tut"?["wk","cr","biz","gym"]:["cr1","cr25","job50"]).includes(x.k));return old.apply(this,arguments)}}
function l245Bind(k,fn){const old=A[k];if(typeof old==="function")A[k]=function(){return l245Online()?fn.apply(this,arguments):old.apply(this,arguments)}}
for(const k of ["gymBox","trainStamina","rpgBagExpand","rpgBuyPower","plan","hsBuy","bail","movSell","relicSell","clubSell","rpgRelSellAll"])l245Bind(k,l245Unproven);
async function l245Service(k){
 const owner=S;
 if(k==="sleep"&&!await uiConfirm("Dormir por R$ 1.000? O servidor confirma o pagamento e o descanso."))return;
 if(owner!==S)return;
 const prev=S.day;
 const o=await l243Run("l245_service",null,k);if(!o||owner!==S)return;
 // The server owns this charge. Keep old offline day routines out of online wallet settlement.
 if(k==="sleep"){const day=S.day;try{S.day=prev;newDay()}catch(e){console.warn("Rotina diária local interrompida",e)}finally{S.day=day;l231Settle()}try{l139Conta(prev)}catch(e){}}
 toast("✅ "+(k==="sleep"?"Descanso concluído":"Serviço confirmado")+" · "+M(Number(o.cost)));
 try{R(1)}catch(e){}
}
l245Bind("eat",i=>l245Service("food"+String(i)));
l245Bind("sleep",()=>l245Service("sleep"));
l245Bind("heal",()=>l245Service("heal"));
l245Bind("gym",i=>l245Service("gym"+String(i)));
l245Bind("gymXp",()=>l245Service("gymxp"));
l245Bind("buyHeatKit",()=>l245Service("heatkit"));
l245Bind("fight",()=>l245Service("fight"));
function l245Context(){const k=(l43Sess()?.uid||"")+":"+CD3_SLOT;if(L245.key!==k){L245.key=k;L245.q=null;L245.stamp=0;L245.error=""}return k}
async function l245Refresh(force=false){
 if(!l245Online())return null;const key=l245Context();
 if(L245.loading||!force&&Date.now()-L245.stamp<20000)return L245.q;
 L245.loading=true;L245.stamp=Date.now();
 try{const s=await l43Tok();if(!s)return null;const q=await l43Fetch("/rest/v1/rpc/economy_official_state",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
 if(key===l245Context()){L245.q=q;L245.error=""}return q}
 catch(e){L245.error=l232Why(e);return null}
 finally{L245.loading=false}
}
async function l245Run(action,item=null){
 const key=l245Context(),o=await l243Run(action,null,item);
 if(key===l245Context()){await l245Refresh(true);try{R(1)}catch(e){}}
 return o
}
A.l245Refresh=async()=>{await l245Refresh(true);R(1)};
const L245_TOURS={league:["Liga oficial",20000],race:["Campeonato de corrida",75000],rel:["Torneio Relâmpago",3000],nac:["Copa nacional",10000],est:["Copa das Estrelas",40000],taca:["Taça",100000],wc:["Copa do Mundo",250000]};
A.l245Enter=async k=>{const t=L245_TOURS[k];if(!t)return;if(await uiConfirm("Inscrição em "+t[0]+" por "+M(t[1])+"? Os resultados serão gerados no servidor.")){const o=await l245Run("l245_tour_enter",k);if(o)toast("✅ Inscrição confirmada.");}};
A.l245Play=async id=>{const o=await l245Run("l245_tour_play",id);if(o)toast("Resultado confirmado · "+M(Number(o.money||0))+" de prêmio.")};
A.l245Close=async id=>{if(await uiConfirm("Encerrar a competição? A taxa só é devolvida antes da primeira rodada.")){const o=await l245Run("l245_tour_close",id);if(o)toast("Competição encerrada · devolução "+M(Number(o.money||0)))}};
A.l245PatrolStart=()=>l245Run("l245_patrol_start");
A.l245PatrolDecide=async p=>{const o=await l245Run("l245_patrol_decide",p);if(o)toast("Patrulha concluída · "+M(Number(o.money||0)))};
A.l245StageStart=()=>l245Run("l245_stage_start");
A.l245StageClaim=async id=>{const o=await l245Run("l245_stage_claim",id);if(o)toast("🎸 Apresentação confirmada: "+M(o.money))};
A.l245ExamStart=async()=>{if(await uiConfirm("Começar prova oficial da OAB por R$ 5.000?"))return l245Run("l245_exam_start")};
A.l245ExamAnswer=async p=>{const o=await l245Run("l245_exam_answer",p);if(o?.exam?.result==="pass")toast("✅ Aprovado no exame oficial!");};
A.l245OfficeNew=async()=>{if(await uiConfirm("Abrir escritório oficial por R$ 3.000.000?"))return l245Run("l245_office_new")};
A.l245OfficeDay=async()=>{const o=await l245Run("l245_office_day");if(o)toast("Renda do escritório: "+M(o.net))};
l245Bind("l40ExGo",A.l245ExamStart);l245Bind("l40EscNew",A.l245OfficeNew);
function l245Panel(section){
 if(!l245Online())return "";l245Context();
 if(!L245.loading&&Date.now()-L245.stamp>20000)l245Refresh().then(()=>{try{R(1)}catch(e){}});
 const q=L245.q,refresh=B("Atualizar","l245Refresh","","s2",L245.loading);
 let h="",title="Operações oficiais";
 if(!q)return C("🛡️ "+title,'<p class="rpg-hint">'+esc(L245.error||"Consultando estado oficial…")+'</p>'+refresh);
 const busy=L243.busy||L43.busy;
 if(section==="fut"||section==="race"){
  title=section==="race"?"🏁 Campeonato oficial":"⚽ Competições oficiais";
  h='<p class="rpg-hint">Taxas, placares e prêmios calculados pelo servidor. Partida local não gera dinheiro.</p>';
  for(const [k,[name,fee]] of Object.entries(L245_TOURS)){
   if((k==="race")!==(section==="race"))continue;
   const t=q.tournaments?.find(x=>x.kind===k);
   h+='<div class="it"><div><b>'+esc(name)+'</b><br><small>'+esc(t&&!t.done?("Rodada "+t.round+"/"+t.rounds+" · pontos "+t.points):M(fee))+'</small></div>';
   if(t&&!t.done){h+=B("Jogar rodada","l245Play",t.id,"y",busy)+B("Encerrar","l245Close",t.id,"s2",busy)}
   else h+=B("Inscrever","l245Enter",k,"y",busy||S.money<fee);
   h+='</div>';
   if(t?.last){const a=t.last;h+='<p class="rpg-hint">'+esc(a.closed?"Encerrado":k==="race"?"Posição: "+a.place:"Placar: "+a.x+" × "+a.y)+(a.champion?" · Campeão":"")+' · '+M(Number(a.prize||a.refund||0))+'</p>'}
  }
 }else if(section==="pol"){
  title="🚓 Patrulha oficial";const p=q.patrol;
  h='<p class="rpg-hint">Caso gerado pelo servidor. Acima de 60% em roubo ou mercado ilegal: prêmio de até R$ 500. Prisão injusta: multa de até R$ 500. Ações locais no mapa não pagam.</p>';
  if(p&&!p.done)h+='<p>Roubo: <b>'+p.theft+'%</b> · Mercado ilegal: <b>'+p.illegal+'%</b></p>'+B("Prender","l245PatrolDecide",p.id+"|arrest","y",busy)+B("Liberar","l245PatrolDecide",p.id+"|release","s2",busy);
  else h+=B("Iniciar patrulha","l245PatrolStart","","y",busy);
 }else if(section==="stage"){
  title="🎸 Palco oficial";h='<p class="rpg-hint">Apresentação de 10 segundos, R$ 500 por serviço concluído. Diploma local não multiplica o prêmio.</p>';
  h+=q.stage?B("Receber apresentação","l245StageClaim",q.stage.id,"y",busy):B("Iniciar apresentação","l245StageStart","","y",busy);
 }else if(section==="exam"){
  title="⚖️ OAB e escritório oficiais";const ex=q.exam;
  if(!ex||ex.result&&ex.result!=="pass")h+=B("Iniciar exame · R$ 5.000","l245ExamStart","","y",busy||S.money<5000);
  if(ex&&!ex.result&&ex.question){
   h+='<p><b>Questão '+(ex.seq+1)+'/14</b> · '+esc(ex.question.question)+'</p>';
   ex.question.options.forEach((x,i)=>{h+=B(esc(x),"l245ExamAnswer",ex.id+"|"+ex.seq+"|"+i,"s2",busy)})
  }
  if(ex?.result==="pass"){h+='<p>✅ Exame aprovado pelo servidor.</p>';h+=q.office?.lv?B("Receber rendimento diário","l245OfficeDay","","g",busy):B("Abrir escritório · R$ 3 mi","l245OfficeNew","","y",busy||S.money<3000000)}
 }else h='<p class="rpg-hint">Nenhum pagamento ou despesa local é autorizado. Abra as abas Futebol, Corridas, Delegacia ou OAB para as modalidades oficiais. As operações sem comprovação permanecem bloqueadas.</p>';
 return C(title,h+'<div class="l7-row">'+refresh+'</div>')
}
for(const [k,section] of [["fut","fut"],["rc","race"],["gar","race"],["del","pol"],["sys","stage"]]){
 const old=VW[k];if(typeof old==="function")VW[k]=function(){return l245Panel(section)+old.apply(this,arguments)}
}
{const old=VW.oab;VW.oab=function(){return l245Online()?l245Panel("exam"):old.apply(this,arguments)}}
{const old=startClubLeague;startClubLeague=function(){if(l245Online())return A.l245Enter("league");return old.apply(this,arguments)}}
l245Bind("clubCup",k=>A.l245Enter(k));l245Bind("startRaceChamp",()=>A.l245Enter("race"));
{const old=clubMatch;clubMatch=function(kind){
 if(!l245Online()||kind==="friendly")return old.apply(this,arguments);
 if(!S.clubTeam)return toast("Crie seu time primeiro.");
 const owner=S;
 return l245Run("l245_match").then(o=>{if(!o||owner!==S)return;
  const t=S.clubTeam,F=S.football,x=Number(o.x),y=Number(o.y),pr=Number(o.prize||0);if(!t||!F)return;
  t.gf=(t.gf||0)+x;t.ga=(t.ga||0)+y;t.fixtures=(t.fixtures||0)+1;
  if(x>y){t.w=(t.w||0)+1;t.points=(t.points||0)+3}else if(x===y){t.d=(t.d||0)+1;t.points=(t.points||0)+1}else t.l=(t.l||0)+1;
  t.cash=(t.cash||0)+pr;F.lastMatch={kind,x,y,rival:o.opponent,rivalName:"Adversário oficial",reward:pr,day:S.day};
  try{setFootballAnimation(t.name,"Adversário oficial",x,y,"Partida oficial",{ap:o.opponent})}catch(e){}
  toast("⚽ "+x+" × "+y+" · prêmio "+M(pr));save();R(1)
 })
}}
{const old=l23Result;l23Result=function(){const r=old.apply(this,arguments);return l245Online()?String(r||"").replace(/prêmio pago pelo servidor/gi,"sem pagamento local · use patrulha oficial"):r}}
{const old=l238GuitarPay;l238GuitarPay=function(){if(l245Online())return;return old.apply(this,arguments)}}
{const old=l232Why;l232Why=function(e){const m=String(e?.message||e||"");if(/L245_UNPROVEN|SERVER_TRANSACTION_REQUIRED/.test(m))return "Operação sem comprovação no servidor. Nenhum valor cobrado.";if(/L245_OPEN/.test(m))return "Já existe uma operação oficial ativa ou concluída hoje.";if(/L245_UNAVAILABLE/.test(m))return "Você não atende aos requisitos deste serviço.";return old.apply(this,arguments)}}
Object.assign(L243_LABELS,{l245_match:"Futebol oficial",l245_tour_enter:"Inscrição oficial",l245_tour_play:"Competição: rodada oficial",l245_tour_close:"Encerramento de competição",l245_patrol_start:"Patrulha oficial",l245_patrol_decide:"Patrulha: resultado",l245_service:"Serviço verificado",l245_tut:"Tutorial comprovado",l245_stage_start:"Apresentação oficial",l245_stage_claim:"Apresentação: prêmio",l245_exam_start:"Exame OAB",l245_exam_answer:"Exame OAB: resposta",l245_office_new:"Escritório oficial",l245_office_day:"Escritório: renda"});
try{L81_LOG.unshift(["Lote 245","30/12/2026","Economia estrita","O servidor autoriza toda alteração dos sete saldos. Rotas sem comprovação bloqueadas. Futebol, corridas, patrulha, prova OAB e serviços oficiais. Saldos e progresso anteriores preservados."])}catch(e){}
