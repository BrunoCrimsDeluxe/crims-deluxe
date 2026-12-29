/* ===== Lote 237 · Resetar Mundo de verdade (temporada nova) ===== */
function l237AdmErr(e){
 const m=String(e&&e.message||"");
 return /administrador/i.test(m)?"O servidor não reconhece esta conta como administrador."
  :/42883|admin_reset_mundo/i.test(m)?"O servidor ainda não tem o reset novo. Aplique o SQL do Lote 237."
  :e&&e.net?"Sem conexão com a nuvem agora.":m.slice(0,180)||"Erro";
}
A.l237Preview=async function(){
 if(!adminOn())return toast("🔒 Área administrativa bloqueada.");
 const s=await l43Tok().catch(()=>null);if(!s)return toast("Entre na sua conta da nuvem primeiro (Sistema).");
 try{
  const p=await l43Fetch("/rest/v1/rpc/admin_reset_mundo_preview",{m:"POST",tok:s.at,b:{}});
  const tabs=(p&&p.tabelas)||[];
  const reset=tabs.filter(t=>t.classe==="RESET");
  const opt=tabs.filter(t=>t.classe==="OPTION");
  const linhas=reset.reduce((a,t)=>a+(+t.linhas||0),0);
  const top=reset.slice().sort((a,b)=>(+b.linhas||0)-(+a.linhas||0)).slice(0,12)
   .map(t=>t.schema+"."+t.tabela+": "+t.linhas).join("\n");
  const opts=opt.map(t=>t.tabela+" ("+t.padrao+", "+t.linhas+")").join(", ");
  await uiShow({title:"🔎 Prévia do reset",msg:"Contas: "+(p.contas||0)+" · Saves: "+(p.saves||0)+"\nLinhas em tabelas RESET: "+linhas+"\n\nMaiores tabelas RESET:\n"+top+"\n\nOPTION (padrão): "+opts+"\n\nPadrão: mantém chat e cartas autorais; apaga gangues; mantém auditoria.\nIsto não apaga nada. Faça backup antes de Resetar Mundo.",ok:"Fechar"});
 }catch(e){toast("⚠️ "+l237AdmErr(e))}
};
A.l87Mundo=async function(){
 if(!adminOn())return toast("🔒 Área administrativa bloqueada.");
 const s=await l43Tok().catch(()=>null);if(!s)return toast("Entre na sua conta da nuvem primeiro (Sistema).");
 const v=await uiShow({title:"🌍 Resetar Mundo",msg:"TODAS as contas recomeçam do zero ao mesmo tempo (a sua também): dinheiro, prestígio, nível, CCoin, negócios, fábricas, CDB, FII, ações verificadas, cartas da temporada e todo o resto.\n\nO mundo online também zera: Governo, cargos, leis, guerra, Liga, campeonatos, Vizinhos, bolsa, fazenda, mapa, ranking e a economia conferida no servidor (L224–L236).\n\nContinuam: logins, apelidos, lista oficial de cartas, chat e cartas criadas por jogadores. Gangues são desfeitas. Auditoria fica. Não dá para desfazer.\n\nFaça backup e rode a Prévia antes.\n\nPara confirmar, digite RESETAR MUNDO.",input:true,kb:"text",def:"",ok:"Resetar Mundo",okClass:""});
 if(v==null)return;if(String(v).trim().toUpperCase()!=="RESETAR MUNDO")return toast("Cancelado (precisa digitar RESETAR MUNDO).");
 try{
  const n=await l43Fetch("/rest/v1/rpc/admin_reset_mundo",{m:"POST",tok:s.at,b:{confirma:"RESETAR MUNDO"}});
  try{l43Set(L45_DK,null)}catch(e){}try{l43Set(L47_K,null)}catch(e){}
  toast("🌍 Mundo resetado: "+(+n||0)+" contas recomeçaram do zero.");
  await l51Check(true);
 }catch(e){toast("⚠️ "+l237AdmErr(e))}
 try{R(1)}catch(e){}
};
try{ADMIN_ACTIONS.add("l237Preview");ADMIN_ACTIONS.add("l87Mundo")}catch(e){}
function l237MundoCard(){
 const s=l43Sess();
 return `<div class="card l30-adm l87-adm l87-mundo"><h2>🌍 Resetar Mundo</h2><p class="rpg-hint">Temporada nova: todas as contas e o mundo online voltam ao zero, inclusive a economia conferida no servidor. Logins e apelidos continuam. Chat e cartas autorais ficam; gangues são desfeitas. Faça backup e a prévia antes. Não dá para desfazer.</p>
 ${B("🔎 Prévia do reset","l237Preview","","s2",!s)} ${B("🌍 Resetar Mundo","l87Mundo","","r",!s)}</div>`;
}
{const _c=l87AdmCards;l87AdmCards=function(){
 let h=_c.apply(this,arguments);
 try{h=h.replace(/<div class="card l30-adm l87-adm l87-mundo">[\s\S]*?<\/div>/,l237MundoCard())}catch(e){}
 return h;
}}
try{if(typeof L81_LOG!=="undefined"&&!L81_LOG.some(r=>r[0]==="Lote 237"))L81_LOG.unshift(["Lote 237","29/12/2026","Resetar Mundo zera a temporada inteira","RESET DO MUNDO\n- O botão Resetar Mundo agora apaga o progresso verificado (CDB, FII, fábricas, prestígio conferido, livro-caixa) além do save e do mundo online.\n- Prévia só leitura mostra quantas linhas cada tabela perderia.\n- Padrão: mantém chat e cartas criadas por jogadores; desfaz gangues; guarda auditoria.\n- Logins e apelidos continuam. Faça backup antes: não dá para desfazer."])}catch(e){}
