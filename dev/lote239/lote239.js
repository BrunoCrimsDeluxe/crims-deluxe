/* ===== Lote 239 · penalidades sem travar e aluguéis pelo servidor ===== */
const L239_PENALTY=/^(mapa__l142Faint|mapa__l144Busted|vida__hurt|crime__crime|crime__l30RR|crime__l38FcGo|politica__l30Raid|politica__l30QuizEnd|corridas__newDay|gangue__conq)$/;
const L239_AFTER_SERVER=/^(vizinhos__l48Gift|vizinhos__l48Lend|vizinhos__l48Pay|vizinhos__l48Assoc|hexen__l90Forjar|vida__l159Buy)$/;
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
 return old.apply(this,arguments);
}}
["l48Gift","l48Lend","l48Pay","l48Assoc","l90Forjar"].forEach(name=>{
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
  if(!l232Patch(owner,s,snapshot,r)){toast("Movimento registrado no servidor. Carregue o save oficial em Sistema.");return null}
  L239.stamp=0;await l239Refresh(true);
  return r.outcome||{};
 }catch(e){toast("⚠️ "+(typeof l232Why==="function"?l232Why(e):String(e.message||e)));return null}
 finally{if(locked)L43.busy=0;if(typeof L238!=="undefined")L238.busy=false;try{R(1)}catch(e){}}
}
function l239Owned(){return (L239.q&&Array.isArray(L239.q.owned))?L239.q.owned:[]}
function l239Catalog(){return (L239.q&&Array.isArray(L239.q.catalog))?L239.q.catalog:[]}
function l239SyncLocal(){
 const I=typeof imvState==="function"?imvState():null;if(!I)return;
 I.owned=l239Owned().map(p=>({id:p.id,t:(l239Catalog().find(c=>c.k===p.k)||{}).t||"kit",b:(l239Catalog().find(c=>c.k===p.k)||{}).b||"per",area:(l239Catalog().find(c=>c.k===p.k)||{}).area||30,paid:p.paid,cond:p.cond,lv:p.lv,list:!!p.occupied,ten:p.occupied?{name:"Inquilino",rent:Math.round(p.rent_hour*24),days:30}:null,q:1}));
 I.market=l239Catalog().map(c=>({id:c.k,t:c.t,b:c.b,area:c.area,q:1,cond:100,price:c.price,rent_hour:c.rent_hour,need_lv:c.need_lv,payback_h:c.payback_h}));
}
if(typeof A.imvBuy==="function"){A.imvBuy=async function(id){
 if(!l239Online())return;
 await l239Refresh(true);
 const c=l239Catalog().find(x=>x.k===id)||l239Catalog().find(x=>x.k===String(id));
 if(!c)return toast("Este anúncio não está no catálogo do servidor.");
 if((S.lv||1)<c.need_lv)return toast("Requer nível "+c.need_lv+".");
 if(!await uiConfirm("Comprar por "+M(c.price)+"?\nAluguel do servidor: "+M(c.rent_hour)+" por hora real.\nRetorno do valor em cerca de "+c.payback_h+" horas. Revenda: 70% do que foi pago."))return;
 const out=await l239Transact("l239_imv_buy",c.k);
 if(out){l239SyncLocal();toast("Imóvel comprado pelo servidor.")}
}}
if(typeof A.imvSell==="function"){A.imvSell=async function(id){
 if(!l239Online())return;
 await l239Refresh(true);
 const p=l239Owned().find(x=>x.id===id);if(!p)return toast("Este imóvel não está no servidor.");
 if(!await uiConfirm("Vender por "+M(p.sale)+"? A revenda paga 70% do valor pago."))return;
 const out=await l239Transact("l239_imv_sell",id);
 if(out){l239SyncLocal();toast("Venda confirmada: "+M(out.sale))}
}}
if(typeof A.imvRefresh==="function"){A.imvRefresh=async function(){
 if(!l239Online())return;
 const out=await l239Transact("l239_imv_refresh","catalog");
 if(out){await l239Refresh(true);l239SyncLocal();toast("Catálogo do servidor atualizado. Nada foi cobrado.")}
}}
if(typeof A.imvFix==="function"){A.imvFix=async function(id){
 if(!l239Online())return;
 const out=await l239Transact("l239_imv_fix",id);
 if(out){l239SyncLocal();toast("Reforma confirmada: "+M(out.cost))}
}}
if(typeof A.l33ImvLv==="function"){A.l33ImvLv=async function(id){
 if(!l239Online())return;
 const out=await l239Transact("l239_imv_up",id);
 if(out){l239SyncLocal();toast("Modernização confirmada.")}
}}
["l33AgBuy","l33AgRef","l33AgAd","l33AgBuyNow","l33AgRefNow"].forEach(name=>{
 const old=typeof A[name]==="function"?A[name]:null;
 if(!old)return;
 A[name]=function(){if(l239Online())return toast("🛡️ Este serviço da imobiliária fica oculto online. Nada foi cobrado.");return old.apply(this,arguments)};
});
if(typeof VW!=="undefined"&&typeof VW.imv==="function"){const old=VW.imv;VW.imv=function(){
 if(!l239Online())return old.apply(this,arguments);
 l239Refresh();
 l239SyncLocal();
 const rows=l239Catalog().map(c=>`<div class="it"><div><b>${esc(c.t)} · ${c.area} m²</b><br><small>Nível ${c.need_lv} · ${M(c.price)} · aluguel ${M(c.rent_hour)}/hora real · retorno em ${c.payback_h} h · revenda ${M(Math.round(c.price*0.7))}</small></div>${B("Comprar","imvBuy",c.k,"y",(S.lv||1)<c.need_lv||S.money<c.price)}</div>`).join("");
 const mine=l239Owned().map(p=>`<div class="it"><div><b>${esc(p.id)}</b><br><small>Pago ${M(p.paid)} · ${p.occupied?"alugado":"vago"} · ${M(p.rent_hour)}/hora · venda ${M(p.sale)}</small></div>${B("Receber aluguel","l239Claim","","g")}${B("Reformar","imvFix",p.id,"s2")}${B("Vender","imvSell",p.id,"")}</div>`).join("");
 return `<div class="card"><h2>🏘️ Aluguéis</h2><p>Compra, aluguel e venda passam pelo servidor. O condomínio do imóvel vago sai só do aluguel e não deixa a carteira negativa. A Imobiliária automática fica oculta online.</p><p class="rpg-hint">Teto de aluguel hoje: ${M((L239.q&&L239.q.rent_day)||0)} de ${M((L239.q&&L239.q.rent_cap)||100000)}.</p>${B("Atualizar catálogo","imvRefresh","","s2")}<h3>À venda</h3>${rows||"<p>Catálogo ainda não carregou.</p>"}<h3>Seus imóveis</h3>${mine||"<p>Nenhum imóvel no servidor.</p>"}</div>`;
}}
A.l239Claim=async function(){
 if(!l239Online())return;
 const out=await l239Transact("l239_imv_claim","rent");
 if(out)toast("Aluguel creditado pelo servidor: "+M(out.rent||0));
};
try{L81_LOG.unshift(["Lote 239","29/12/2026","Aluguéis pelo servidor e penalidades sem travar","ALUGUÉIS\n- Compra, aluguel, reforma e venda de imóvel passam pelo servidor.\n- Revenda paga 70% do valor pago. O retorno leva cerca de 4 horas reais.\n- Penalidades continuam prendendo, internando e baixando a vida mesmo quando a multa em dinheiro não é cobrada."])}catch(e){}
