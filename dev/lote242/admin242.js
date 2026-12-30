/* Lote 242 — administração autoritativa, sem teto de gameplay. */
const L242_FIN=new Set(["money","bank","loan","fii.principal","fii.earned","l82.cc"]);
function l242Decimal(raw){
 let t=String(raw).trim().replace(/−/g,"-").replace(/\s+/g,"").toLowerCase();
 let extra=0;const suff=/(mil|mi|bi|tri|k|m|b|t)$/.exec(t);
 if(suff){extra={mil:3,k:3,mi:6,m:6,bi:9,b:9,tri:12,t:12}[suff[1]];t=t.slice(0,-suff[1].length)}
 if(t.includes(",")){if(!/^[+-]?(?:\d+|\d{1,3}(?:\.\d{3})+),\d+(?:e[+-]?\d+)?$/.test(t))return null;t=t.replace(/\./g,"").replace(",",".")}
 if(t.startsWith("."))t="0"+t;else if(/^[+-]\./.test(t))t=t[0]+"0"+t.slice(1);
 const m=/^([+-]?)(\d+)(?:\.(\d*))?(?:e([+-]?\d+))?$/.exec(t);if(!m)return null;
 const e=Number(m[4]||0)+extra,f=m[3]||"",digits=m[2]+f;
 if(!Number.isSafeInteger(e)||Math.abs(e)>320||digits.length>400)return null;
 const p=m[2].length+e;
 let v=p<=0?"0."+"0".repeat(-p)+digits:p>=digits.length?digits+"0".repeat(p-digits.length):digits.slice(0,p)+"."+digits.slice(p);
 v=v.replace(/^0+(?=\d)/,"").replace(/(\.\d*?)0+$/,"$1").replace(/\.$/,"");
 return (m[1]==="-"&&v!=="0"?"-":"")+v;
}
function l242Current(path,o){if(path==="l82.cc")return l214Decimal(l214CCRead(o?.l82||{}));return path.split(".").reduce((a,k)=>a?.[k],o)}
const L242_PENDING=new Map();
let L242_SEND_BUSY=false,L242_SYNC_BUSY=false;
l49Send=async function(u,op,path,v,label){
 if(!l49Adm())return toast("🔒 Área administrativa bloqueada.");
 if(L242_SEND_BUSY)return toast("Aguarde a confirmação da ordem anterior.");
 if(L242_FIN.has(path)){v=l242Decimal(v);if(v===null)return toast("Digite um valor decimal válido.")}
 const s=await l43Tok().catch(()=>null);if(!s)return toast("Entre na conta administrativa da nuvem.");
 if(!l207SameSession(s))return false;
 const k=JSON.stringify([s.uid,u,op,path,v]);let id=L242_PENDING.get(k)||l231Uuid();
 L242_PENDING.set(k,id);L242_SEND_BUSY=true;
 try{
  let r;const req={p_target:u,p_op:op,p_path:path,p_value:v,p_request:id};
  try{r=await l43Fetch("/rest/v1/rpc/admin_apply_change",{m:"POST",tok:s.at,b:req})}
  catch(e){if(!e.net)throw e;r=await l43Fetch("/rest/v1/rpc/admin_apply_change",{m:"POST",tok:s.at,b:req})}
  if(!r?.ok||!r.receipts?.length)throw new Error("Servidor não confirmou a gravação.");
  L242_PENDING.delete(k);if(!l207SameSession(s))return false;
  const rec=r.receipts[0];toast("✅ Servidor confirmou #"+r.cmd_id+": "+String(rec.after??"alterado")+" ("+r.receipts.length+" save(s)).");
  if(rec.prior_unconfirmed>0)toast("Ordens antigas não confirmadas não foram repetidas automaticamente.");
  if(s.uid===u){await l49Cmds(true);return true}
  if(L49.sel===u)await l49LoadOne(u);else await l49Load();
  return true;
 }catch(e){if(!e.net)L242_PENDING.delete(k);toast("⚠️ "+(e.net?"Confirmação indisponível. Repetir a mesma ordem nesta sessão usa o mesmo protocolo.":l43SafeErr(e)));return false}
 finally{L242_SEND_BUSY=false}
};
async function l242Ask(u,path,op,def,title){
 if(!l49Adm())return;
 const before=l242Current(path,L49.save?.o);
 const raw=await uiShow({title,msg:"Saldo atual: "+String(before??"—")+". Digite o valor exato (vírgula decimal ou ponto decimal); negativo para retirar ao somar.",input:true,def:String(def),ok:"Confirmar no servidor"});
 if(raw==null)return;
 const n=l242Decimal(raw);if(n===null)return toast("Número inválido.");
 return l49Send(u,op,path,n,path);
}
A.l52Money=function(u){return l242Ask(u,"money","add","100000","💵 Somar / retirar dinheiro")};
A.l105CcAdm=function(u){return l242Ask(u,"l82.cc","add","100","🪙 Somar / retirar CCoin")};
A.l53FiiAdd=function(u){return l242Ask(u,"fii.principal","add","100000","🏢 Ajustar FII (negativo retira)")};
A.l53FiiSub=function(u){return l242Ask(u,"fii.principal","add","-100000","🏢 Retirar do FII (valor negativo)")};
A.l49Set=async function(p){
 const [u,path]=String(p).split("|");if(!u||!path||!l49Adm())return;
 const cur=l242Current(path,L49.save?.o);
 const raw=await uiShow({title:"✏️ "+path,msg:"Valor atual: "+String(cur??"—")+". Valor sem sinal define o saldo; + ou − soma/retira.",input:true,def:String(cur??""),ok:"Confirmar no servidor"});
 if(raw==null)return;const t=String(raw).trim(),n=l242Decimal(t);
 if(n===null)return toast("Digite um número válido.");
 const op=/^[+−-]/.test(t)&&String(cur)!==t?"add":"set";
 if(!L242_FIN.has(path)&&op==="set"&&(!Number.isFinite(Number(n))||l242Decimal(String(Number(n)))!==n))return toast("Valor fora da precisão numérica deste campo.");
 return l49Send(u,op,path,L242_FIN.has(path)||op==="add"?n:Number(n),path);
};
A.l49Edit=async function(u){
 if(!l49Adm())return;
 const path=await uiShow({title:"🧩 Editar campo",msg:"Caminho do save (ex.: money, bank, l82.cc, biz.bar, fb.vod.l, lv, xp).",input:true,def:"",ok:"Próximo"});if(path==null)return;
 const p=String(path).trim();if(!/^[A-Za-z0-9_]+(\.[A-Za-z0-9_]+){0,5}$/.test(p)||L49_BAD.test(p))return toast("Caminho inválido.");
 const cur=l242Current(p,L49.save?.o);
 if(L242_FIN.has(p))return l242Ask(u,p,"set",cur??"0","✏️ Definir "+p);
 const v=await uiShow({title:"✏️ "+p,msg:"Novo valor JSON (número, texto entre aspas, lista, objeto, true/false).",input:true,def:cur===undefined?"":JSON.stringify(cur),ok:"Confirmar no servidor"});
 if(v==null)return;let val;try{val=JSON.parse(String(v))}catch(e){return toast("JSON inválido.")}
 return l49Send(u,"set",p,val,p);
};
A.l97Sci=async function(){if(!l49Adm())return;const s=await l43Tok().catch(()=>null);if(!s)return toast("Entre na nuvem como administrador.");const v=await uiPrompt("Quanta Ciência adicionar? Negativo para retirar.","1000");if(v==null)return;const n=l242Decimal(v);if(n===null||n.includes("."))return toast("Digite uma quantidade inteira.");await l49Send(s.uid,"add","l40.sp.sci",n,"Ciência")};
l49Load=async function(){
 if(!l49Adm())return;const s=await l43Tok().catch(()=>null);if(!s){L49.err="Entre na conta administrativa da nuvem.";return}
 L49.busy=1;L49.err="";
 try{const a=await l43Fetch("/rest/v1/rpc/admin_accounts_list",{m:"POST",tok:s.at,b:{}});if(!l207SameSession(s))return;L49.list=Array.isArray(a)?a:[];L49.list.forEach(r=>L49.nick[r.user_id]=r.nick)}
 catch(e){L49.err=l43SafeErr(e)}finally{L49.busy=0;try{if(V==="admc")R(1)}catch(e){}}
};
{const old=l49LoadOne;l49LoadOne=async function(u){await old.call(this,u);if(L49.sel!==u||L49.save)return;const a=L49.list?.find(r=>r.user_id===u&&r.has_save===false);if(a){L49.save={o:fix({money:5000,bank:0,lv:1,day:1}),at:null,slot:1,seed:true};try{if(V==="admc")R(1)}catch(e){}}}}
{const old=l49Det;l49Det=function(u){let h=old.call(this,u);const o=L49.save?.o;if(o){h=h.replace(/(<div class="l49-r l105-cc"><span>🪙<\/span><b>CCoin<\/b><em>)[^<]*(<\/em>)/,(m,a,b)=>a+esc(l214CCText(o.l82||{}))+b);h=h.replace("Cada alteração vale na hora, direto no servidor. Se o jogador estiver jogando, o jogo dele recebe em até 30 segundos.","Alterações confirmadas pelo servidor. Separe centavos/CCoin com vírgula ou ponto decimal. O jogo recebe o save atualizado na próxima sincronização.");h=h.replace(/(<h2>💰 Conta<\/h2>)/,'$1<div class="l7-row">'+B("💵 Somar / retirar dinheiro","l52Money",u,"g")+B("🪙 Definir CCoin","l49Set",u+"|l82.cc","s2")+'</div>');if(L49.save.seed)h=C("Conta sem save",'<p class="rpg-hint">O primeiro ajuste confirmado cria o save inicial desta conta no servidor.</p>')+h}return h}}
// Never apply administrative orders locally; the server owns the cursor and balance.
l49Cmds=async function(force=false){
 if(L242_SYNC_BUSY||L53_BUSY||L43.busy||!l43Sess()||l59Foreign())return false;
 if(!force&&Date.now()-L53_T<5000)return false;
 L242_SYNC_BUSY=true;L53_T=Date.now();
 try{
  const s=await l43Tok();if(!l207SameSession(s)||l59Foreign())return false;
  const cursor=Number(S.l53a)||0;
  const c=await l43Fetch("/rest/v1/adm_cmd?select=id&alvo=eq."+s.uid+"&id=gt."+cursor+"&srv_at=not.is.null&order=id.desc&limit=1",{tok:s.at});
  if(!c?.length)return false;
  const rows=await l43Fetch("/rest/v1/saves?select=data,updated_at&user_id=eq."+s.uid+"&slot=eq."+CD3_SLOT+"&limit=1",{tok:s.at});
  const r=rows?.[0];if(!r||!l207SameSession(s)||l59Foreign())return false;
  const n=JSON.parse(r.data);if((Number(n.l53a)||0)<=(Number(S.l53a)||0))return false;
  toast("🛡️ Ajuste administrativo confirmado. Sincronizando seu save.");
  return !!l37Apply(fix(n),{at:r.updated_at,day:n.day,t:Date.now()});
 }catch(e){return false}finally{L242_SYNC_BUSY=false}
};
{const old=l43Up;l43Up=async function(force){if(L242_SYNC_BUSY)return false;if(await l49Cmds())return false;return old.apply(this,arguments)}}
try{L81_LOG.unshift(["Lote 242","29/12/2026","Administração autoritativa","Ajustes de contas e saldos confirmados diretamente no servidor, sem teto de gameplay. Valores decimais exatos em reais e CCoin. Proteções dos jogadores comuns mantidas."])}catch(e){}
