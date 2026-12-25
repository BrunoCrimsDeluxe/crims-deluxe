/* Lote 224: extrato confirmado pela nuvem. Não modifica nenhuma conta. */
const L224_ST={uid:null,rows:[],busy:false,loaded:false,error:"",more:false};
const L224_NOME={money:"Carteira",bank:"Banco",fii:"FII",cdb:"CDB",loan:"Dívida",carry:"Juros a creditar",ccoin:"CCoin"};
const L224_KIND={opening:"Saldo de abertura",income:"Ganho informado",expense:"Despesa informada",prize:"Prêmio informado",transfer:"Transferência conciliada",debt_change:"Variação da dívida",accrual:"Juros a creditar",investment_settlement:"Vencimento de CDB",adjustment:"Ajuste informado",unattributed:"Movimentação sem origem detalhada"};
const L224_ORIGEM={renda_passiva:"Renda passiva",renda_passiva_offline:"Renda offline",dep:"Depósito",wd:"Saque",transfer_dep:"Depósito",transfer_wd:"Saque",cdbApply:"Aplicação CDB",cdbBreak:"Resgate antecipado CDB",settleCDB:"Vencimento CDB",settleFII:"Renda FII",fiiInvest:"Aplicação FII",fiiRedeem:"Resgate FII",gym:"Academia",story:"História",draw:"Loteria",l103LotDraw:"Loteria",l82Cv:"Câmbio",l82Pay:"Compra em CCoin",prestige_reset:"Prestígio",saldo_abertura:"Saldo de abertura",alteracao_observada:"Alteração sem detalhe"};
function l224Fmt(s,c){
 const m=/^(-?)(\d+)(?:\.(\d+))?$/.exec(String(s));if(!m)return "—";
 const frac=(m[3]||"").replace(/0+$/,"");return (m[1]?"−":"")+(c==="CCOIN"?"₵ ":"R$ ")+m[2].replace(/\B(?=(\d{3})+(?!\d))/g,".")+(frac?","+frac:"")
}
function l224Card(){
 const s=l43Sess(),pending=l224Journal(S);
 const hint="Entradas e saídas registradas na nuvem. Transferências não são lucro. A origem informada pelo jogo é conciliada com os saldos, mas não comprova a legitimidade do ganho.";
 if(!s)return C("📒 Extrato contábil",'<p class="muted">Entre na sua conta para consultar seu extrato na nuvem.</p>');
 const same=L224_ST.uid===s.uid,rows=same?L224_ST.rows:[],loading=same&&L224_ST.busy,loaded=same&&L224_ST.loaded;
 return C("📒 Extrato contábil",'<p class="muted">'+esc(hint)+'</p><small>'+pending.events.length+' movimentações locais ainda não confirmadas'+(pending.dropped?' · há dados a conciliar':'')+'.</small><div style="margin:8px 0"><button class="btn" data-m="l224Extrato">'+(loading?'Consultando…':'Atualizar extrato')+'</button></div>'+
 (same&&L224_ST.error?'<p class="muted">'+esc(L224_ST.error)+'</p>':'')+
 (loaded&&!rows.length?'<p class="muted">Ainda não há lançamentos.</p>':'')+
 rows.map(e=>'<div style="padding:9px 0;border-top:1px solid var(--line,#384054)"><div style="display:flex;justify-content:space-between;gap:8px"><b>'+esc(L224_NOME[e.account]||e.account)+' · '+esc(L224_KIND[e.kind]||e.kind)+'</b><b class="'+(e.amount.startsWith("-")?"rd":"gd")+'">'+(e.amount.startsWith("-")?"":"+")+esc(l224Fmt(e.amount,e.currency))+'</b></div><small>'+esc(new Date(e.at).toLocaleString("pt-BR",{timeZone:"America/Sao_Paulo"}))+' · dia '+esc(e.day??"—")+' · '+(e.confidence==="client_reconciled"?'Origem declarada e valor conciliado':e.confidence==="opening"?'Saldo inicial, não é lucro':'Delta confirmado; origem não detalhada')+'</small><div class="muted">Origem: '+esc(L224_ORIGEM[e.source]||l227Nome(e.source))+' · Saldo: '+esc(l224Fmt(e.before,e.currency))+' → '+esc(l224Fmt(e.after,e.currency))+(e.samples>1?' · '+esc(e.samples)+' intervalos de renda':'')+'</div></div>').join("")+
 (same&&L224_ST.more?'<button class="btn" data-m="l224More">Ver anteriores</button>':''))
}
async function l224Load(more=false){
 const prior=l43Sess();if(!prior)return toast("Entre na sua conta primeiro.");
 if(L224_ST.busy&&L224_ST.uid===prior.uid)return;
 if(!more||L224_ST.uid!==prior.uid){L224_ST.rows=[];L224_ST.loaded=false;L224_ST.more=false}
 L224_ST.uid=prior.uid;L224_ST.busy=true;L224_ST.error="";
 try{
  const s=await l43Tok();if(!s||!l207SameSession(s)||s.uid!==prior.uid)return;
  const before=more&&L224_ST.rows.length?L224_ST.rows[L224_ST.rows.length-1].id:null;
  const list=await l43Fetch("/rest/v1/rpc/l224_statement",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT,p_before:before,p_limit:40}});
  if(!l207SameSession(s)||L224_ST.uid!==s.uid)return;
  if(!Array.isArray(list)||list.some(x=>typeof x.id!=="string"||typeof x.amount!=="string"))throw new Error("Resposta inválida");
  const ids=new Set(L224_ST.rows.map(x=>x.id));L224_ST.rows.push(...list.filter(x=>!ids.has(x.id)));L224_ST.loaded=true;L224_ST.more=list.length===40
 }catch(e){if(L224_ST.uid===prior.uid)L224_ST.error="Extrato indisponível. Tente novamente após sincronizar."}
 finally{if(L224_ST.uid===prior.uid){L224_ST.busy=false;try{R(true)}catch(e){}}}
}
A.l224Extrato=()=>l224Load(false);A.l224More=()=>l224Load(true);
{const old=VW.bco;VW.bco=function(){return old.apply(this,arguments)+l224Card()}}
try{L81_LOG.unshift(["Lote 224","25/12/2026","Contabilidade centralizada e extrato","Livro-razão de BRL e CCoin no servidor, lançamentos por movimentação conciliada, transferências identificadas sem duplicar lucro, saldos de abertura e revisão de lacunas. O extrato é somente leitura; operações ainda calculadas no navegador têm origem declarada."])}catch(e){}
