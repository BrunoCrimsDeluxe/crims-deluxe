/* ===== Lote 239 · penalidades sem travar e aluguéis pelo servidor ===== */
const L239_PENALTY=/^(mapa__l142Faint|mapa__l144Busted|vida__hurt|crime__crime|crime__l30RR|crime__l38FcGo|politica__l30Raid|politica__l30QuizEnd|corridas__newDay)$/;
const L239_AFTER_SERVER=/^(vizinhos__l48Gift|vizinhos__l48Assoc|hexen__l90Forjar|vida__l159Buy)$/;
function l239Online(){try{return typeof l238Online==="function"?l238Online():false}catch(e){return false}}
function l239Penalty(tag){return L239_PENALTY.test(String(tag||""))}
function l239AfterServer(tag){return L239_AFTER_SERVER.test(String(tag||""))}
if(typeof l238DebitAllowed==="function"){const old=l238DebitAllowed;l238DebitAllowed=function(){
 if(old())return true;
 const tag=typeof L227_TAG!=="undefined"?L227_TAG:null;
 return l239AfterServer(tag);
}}
if(typeof l227T==="function"){const old=l227T;l227T=function(tag,x){
 const y=old.apply(this,arguments);
 if(!l239Online()||x!==S||!y||typeof y!=="object")return y;
 return new Proxy(y,{set(t,k,v){
  if((k==="money"||k==="bank")&&Number(v)<Number(t[k])-1e-9&&typeof l238DebitAllowed==="function"&&!l238DebitAllowed()){
   if(l239Penalty(tag)||l239AfterServer(tag))return true;
   try{toast("🛡️ Isso volta pelo servidor. Nada foi cobrado.")}catch(e){}
   const err=new Error("CD3_L238_BLOCK");err.l238=1;throw err;
  }
  return Reflect.set(t,k,v);
 }});
}}
if(typeof l30QuizEnd==="function"){const old=l30QuizEnd;l30QuizEnd=function(){
 try{return old.apply(this,arguments)}
 catch(e){
  try{const el=document.getElementById("l30-q");if(el)el.remove()}catch(_){}
  try{L30_QZ=null}catch(_){}
  if(!(e&&e.l238))throw e;
 }
}}
if(typeof l23Result==="function"){const old=l23Result;l23Result=function(o,ok,opt){
 if(!l239Online())return old.apply(this,arguments);
 const m0=S.money;
 const r=old.apply(this,arguments);
 if(S.money>m0)S.money=m0;
 return String(r||"").replace(/\+R\$[^·]*/,"prêmio em dinheiro pausado online ");
}}
if(typeof A.conq==="function"){const old=A.conq;A.conq=function(id){
 if(!l239Online())return old.apply(this,arguments);
 if((S.en||0)<25)return toast("Energia insuficiente.");
 return toast("🛡️ Conquistar território volta pelo servidor. Nada foi cobrado.");
}}
function l239FixPenaltyLog(){
 try{
  if(!S.log||!S.log[0])return;
  S.log[0]=String(S.log[0]).replace(/ e perdeu R\$ [^.]*/,". A multa em dinheiro não foi cobrada online").replace(/Multa: R\$ [^.]*\./,"Multa em dinheiro não cobrada online.").replace(/Levaram R\$ [^.]*\./,"A multa em dinheiro não foi cobrada online.").replace(/o policial levou R\$ [^.]*\./,"a multa em dinheiro não foi cobrada online.").replace(/Conta: R\$ [^.]*\./,"A conta do hospital não foi cobrada online.").replace(/Fiança de R\$ [^.]*\./,"A fiança em dinheiro não foi cobrada online.");
 }catch(e){}
}
["l142Faint","l144Busted","hurt","l30Raid","l30QuizEnd"].forEach(name=>{
 const old=typeof window[name]==="function"?window[name]:null;
 if(!old)return;
 window[name]=function(){const r=old.apply(this,arguments);if(l239Online())l239FixPenaltyLog();return r};
});
["l48Lend","l48Pay"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;
 if(!old)return;
 A[name]=async function(){
  if(l239Online())return toast("🛡️ Empréstimo entre vizinhos volta pelo servidor. Nada foi cobrado e nada foi enviado.");
  return old.apply(this,arguments);
 };
});
["l48Gift","l48Assoc","l90Forjar"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;
 if(!old)return;
 A[name]=async function(){
  if(!l239Online())return old.apply(this,arguments);
  L239.hold=1;
  try{return await old.apply(this,arguments)}
  finally{L239.hold=0}
 };
});
if(typeof l159Buy==="function"){const old=l159Buy;l159Buy=async function(){
 if(!l239Online())return old.apply(this,arguments);
 L239.hold=1;
 try{return await old.apply(this,arguments)}
 finally{L239.hold=0;try{if(typeof L159!=="undefined")L159.busy=0}catch(e){}}
}}

var L239={q:null,stamp:0};
async function l239Refresh(force=false){
 const s0=typeof l43Sess==="function"?l43Sess():null;if(!s0){L239.q=null;return null}
 if(!force&&Date.now()-L239.stamp<8000)return L239.q;
 try{
  const s=await l43Tok();if(!l207SameSession(s))return null;
  const q=await l43Fetch("/rest/v1/rpc/l239_status",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT},timeoutMs:10000});
  if(l207SameSession(s)){L239.q=q;L239.stamp=Date.now()}
  return q;
 }catch(e){return L239.q}
}
async function l239Run(action,item){
 if(typeof l238Run!=="function")return null;
 const prev=window.l238Run;
 return prev.length?null:null;
}
async function l239Transact(action,item){
 if(!l239Online()){toast("Entre na conta para usar o servidor.");return null}
 if(typeof L43!=="undefined"&&L43.busy){toast("Aguarde o salvamento em andamento.");return null}
 if(typeof L238!=="undefined"&&L238.busy){toast("Aguarde a operação em andamento.");return null}
 L238.busy=true;let locked=false,s=null,owner=S;
 try{
  s=await l43Tok();if(!l232Same(owner,s))throw Error("CD3_L232_LOGIN");
  if(!await l43Up(false)||!l232Same(owner,s)||L43.paused)throw Error("CD3_L232_REVISION");
  const rev=l43Meta().at;if(!rev)throw Error("CD3_L232_NO_SAVE");
  L43.busy=1;locked=true;if(typeof l231Settle==="function")l231Settle();
  const snapshot=JSON.parse(JSON.stringify(S));
  const request=typeof l231Uuid==="function"?l231Uuid():crypto.randomUUID();
  const r=await l43Fetch("/rest/v1/rpc/l239_transact",{m:"POST",tok:s.at,timeoutMs:20000,b:{p_slot:+CD3_SLOT,p_request:request,p_revision:rev,p_action:action,p_amount:null,p_item:item==null?null:String(item)}});
  if(!l232Patch(owner,s,snapshot,r)){if(l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg="Pagamento registrado; confira o save oficial."}toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");return null}
  L239.stamp=0;await l239Refresh(true);
  return r.outcome||{};
 }catch(e){if(locked&&l232Same(owner,s)){L43.paused=1;L43.st="conf";L43.msg=String(e.message||e)}toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):String(e.message||e)));return null}
 finally{if(locked)L43.busy=0;if(typeof L238!=="undefined")L238.busy=false;try{R(1)}catch(e){}}
}
function l239Owned(){return (L239.q&&Array.isArray(L239.q.owned))?L239.q.owned:[]}
function l239Catalog(){return (L239.q&&Array.isArray(L239.q.catalog))?L239.q.catalog:[]}
function l239Cap(){return Number((L239.q&&L239.q.rent_cap)||1000000)}
function l239OwnedHour(){return l239Owned().reduce((s,p)=>s+(p.occupied===false?0:Number(p.rent_hour)||0),0)}
function l239Payback(c){
 const add=Number(c&&c.rent_hour)||0,price=Number(c&&c.price)||0,cap=l239Cap(),owned=l239OwnedHour();
 if(!(add>0))return {h:null,limited:false,text:"sem aluguel"};
 if((owned+add)*24<=cap+0.009){const h=Math.round(price/add*10)/10;return {h,limited:false,text:"retorno em "+h+" h"}}
 const room=Math.max(0,cap-owned*24),eff=Math.min(add*24,room);
 if(!(eff>0))return {h:null,limited:true,text:"sem retorno enquanto o teto estiver cheio · limitado pelo teto"};
 const h=Math.round(price/(eff/24)*10)/10;
 return {h,limited:true,text:"retorno em "+h+" h · limitado pelo teto"};
}
function l239HasType(k){return l239Owned().some(p=>p&&p.k===k)}
const L239_OLD={buy:typeof A.imvBuy==="function"?A.imvBuy:null,sell:typeof A.imvSell==="function"?A.imvSell:null,refresh:typeof A.imvRefresh==="function"?A.imvRefresh:null,fix:typeof A.imvFix==="function"?A.imvFix:null};
if(typeof A.imvBuy==="function"){A.imvBuy=async function(id){
 if(!l239Online())return toast("Entre na conta para comprar aluguel pelo servidor.");
 await l239Refresh(true);
 const c=l239Catalog().find(x=>x.k===id)||l239Catalog().find(x=>x.k===String(id));
 if(!c)return toast("Este anúncio não está no catálogo do servidor.");
 if((S.lv||1)<c.need_lv)return toast("Requer nível "+c.need_lv+".");
 if(l239HasType(c.k))return toast("Você já tem este tipo de imóvel neste slot.");
 const used=(L239.q&&L239.q.rent_day)||0,cap=l239Cap(),pb=l239Payback(c);
 if(!await uiConfirm("Preço: "+M(c.price)+"\nAluguel: "+M(c.rent_hour)+" por hora real.\nRetorno efetivo: "+pb.text+".\nTeto diário: "+M(used)+" de "+M(cap)+" já usados.\nRevenda: 70% do que foi pago."))return;
 const out=await l239Transact("l239_imv_buy",c.k);
 if(out)toast("Imóvel comprado pelo servidor.")
}}
if(typeof A.imvSell==="function"){A.imvSell=async function(id){
 if(!l239Online())return toast("Entre na conta para vender aluguel pelo servidor.");
 await l239Refresh(true);
 const p=l239Owned().find(x=>x.id===id);if(!p)return toast("Este imóvel não está no servidor.");
 if(!await uiConfirm("Vender por "+M(p.sale)+"? A revenda paga 70% do valor pago."))return;
 const out=await l239Transact("l239_imv_sell",id);
 if(out)toast("Venda confirmada: "+M(out.sale))
}}
if(typeof A.imvRefresh==="function"){A.imvRefresh=async function(){
 if(!l239Online())return toast("Entre na conta para atualizar o catálogo do servidor.");
 const out=await l239Transact("l239_imv_refresh","catalog");
 if(out){await l239Refresh(true);toast("Catálogo do servidor atualizado. Nada foi cobrado.")}
}}
if(typeof A.imvFix==="function"){A.imvFix=async function(id){
 if(!l239Online())return toast("Entre na conta para reformar pelo servidor.");
 const p=l239Owned().find(x=>x.id===id);
 if(p&&p.cond>=98)return toast("O imóvel já está em bom estado.");
 const out=await l239Transact("l239_imv_fix",id);
 if(out)toast("Reforma confirmada: "+M(out.cost))
}}
if(typeof A.l33ImvLv==="function"){A.l33ImvLv=function(){
 if(l239Online())return toast("🛡️ Modernizar imóvel fica para depois. Nada foi cobrado.");
}}
["l33AgBuy","l33AgRef","l33AgAd","l33AgBuyNow","l33AgRefNow"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;
 if(!old)return;
 A[name]=function(){if(l239Online())return toast("🛡️ Este serviço da imobiliária fica oculto online. Nada foi cobrado.");return old.apply(this,arguments)};
});
if(typeof VW!=="undefined"&&typeof VW.imv==="function"){const old=VW.imv;VW.imv=function(){
 if(!l239Online())return old.apply(this,arguments);
 if(!L239.q)l239Refresh(true).then(()=>{try{R(1)}catch(e){}});
 const used=(L239.q&&L239.q.rent_day)||0,cap=l239Cap();
 const rows=l239Catalog().map(c=>{const pb=l239Payback(c),owned=l239HasType(c.k);return `<div class="it"><div><b>${esc(c.t)} · ${c.area} m²</b><br><small>Nível ${c.need_lv} · ${M(c.price)} · aluguel ${M(c.rent_hour)}/hora real · ${pb.text} · revenda ${M(Math.round(c.price*0.7))}</small></div>${owned?`<span class="rpg-hint">Já possui este tipo</span>`:B("Comprar · "+M(c.price),"imvBuy",c.k,"y",(S.lv||1)<c.need_lv||S.money<c.price)}</div>`}).join("");
 const mine=l239Owned().map(p=>{const c=l239Catalog().find(x=>x.k===p.k)||{};const nome=(c.t||"Imóvel")+" · "+(c.area||p.area||"")+" m²";const taxa=Math.round((Number(p.rent_hour)||0)*(Number(p.cond)||0))/100;return `<div class="it"><div><b>${esc(nome)}</b><br><small>Pago ${M(p.paid)} · conservação ${p.cond}% · aluguel ${M(taxa)}/hora pela conservação · venda ${M(p.sale)}</small></div>${B("Receber aluguel","l239Claim","","g")}${B(p.cond>=98?"Conservado":"Reformar","imvFix",p.id,"s2",p.cond>=98)}${B("Vender","imvSell",p.id,"")}</div>`}).join("");
 const legacy=(S.imv&&Array.isArray(S.imv.owned)?S.imv.owned:[]).filter(p=>p&&!String(p.id||"").includes("-")).length;
 return `<div class="card"><h2>🏘️ Aluguéis</h2><p>Compra, aluguel e venda passam pelo servidor. O condomínio do imóvel vago sai só do aluguel e não deixa a carteira negativa. A Imobiliária automática fica oculta online.</p><p class="rpg-hint">Teto de aluguel hoje: ${M(used)} de ${M(cap)} já usados.${legacy?" Imóveis antigos deste aparelho continuam guardados e não foram apagados.":""}</p>${B("Atualizar catálogo","imvRefresh","","s2")}<h3>À venda</h3>${rows||"<p>Carregando o catálogo do servidor…</p>"}<h3>Seus imóveis</h3>${mine||"<p>Nenhum imóvel no servidor.</p>"}</div>`;
}}
A.l239Claim=async function(){
 if(!l239Online())return toast("Entre na conta para receber o aluguel pelo servidor.");
 const out=await l239Transact("l239_imv_claim","rent");
 if(out)toast("Aluguel creditado pelo servidor: "+M(out.rent||0));
};
try{L81_LOG.unshift(["Lote 239","29/12/2026","Aluguéis pelo servidor e penalidades sem travar","ALUGUÉIS\n- Compra, aluguel, reforma e venda de imóvel passam pelo servidor.\n- Revenda paga 70% do valor pago. O retorno leva cerca de 4 horas reais.\n- Penalidades continuam prendendo, internando e baixando a vida mesmo quando a multa em dinheiro não é cobrada."])}catch(e){}
