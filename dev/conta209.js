/* Lote 209: senha da conta Supabase, independente da senha admin e do save. */
const L209_RECOVERY_URL="https://brunocrimsdeluxe.github.io/crims-deluxe/";
let L209_authBusy=false;
function l209AuthError(e){
 if(e?.net)return "Sem conexão ou tempo de resposta esgotado. Tente novamente.";
 if(e?.st===429)return "Muitas tentativas. Aguarde alguns minutos.";
 if(e?.st===401||e?.st===403)return "Sessão inválida ou expirada. Entre novamente ou recupere por e-mail.";
 if(/senha|password/i.test(String(e?.message||"")))return "Senha atual incorreta ou nova senha recusada. Escolha outra senha.";
 return "Não foi possível concluir a operação. Tente novamente ou use a recuperação por e-mail.";
}
async function l209NewPassword(){
 const pw=await uiShow({title:"🔐 Nova senha",msg:"Crie uma nova senha da conta (mínimo 8 caracteres).",input:true,password:true,ok:"Continuar"});
 if(pw===null)return null;
 if(pw.length<8){toast("A nova senha precisa ter pelo menos 8 caracteres.");return null}
 const confirm=await uiShow({title:"🔐 Confirme a nova senha",msg:"Digite a nova senha novamente.",input:true,password:true,ok:"Confirmar"});
 if(confirm===null)return null;
 if(pw!==confirm){toast("As senhas não conferem.");return null}
 return pw;
}
A.l209Change=async function(){
 if(L209_authBusy)return;
 const original=l43Sess();
 if(!original?.uid||!original?.em){toast("Entre na sua conta na aba Nuvem ou use Esqueci minha senha.");return}
 L209_authBusy=true;
 let fresh=null;
 try{
  const current=await uiShow({title:"🔐 Redefinir senha da conta",msg:"Confirme sua senha atual. Esta alteração não apaga seu progresso.",input:true,password:true,ok:"Continuar"});
  if(current===null)return;
  if(!current){toast("Informe a senha atual.");return}
  const next=await l209NewPassword();if(next===null)return;
  if(next===current){toast("Escolha uma senha diferente da atual.");return}
  if(!l207SameSession(original)){toast("A conta mudou. Tente novamente.");return}
  // Reautenticação cria uma sessão provisória; nunca passa pelo fluxo de entrada/save.
  fresh=await l43Fetch("/auth/v1/token?grant_type=password",{m:"POST",b:{email:original.em,password:current}});
  if(!fresh?.access_token||fresh.user?.id!==original.uid||!l207SameSession(original))throw new Error("Sessão inválida.");
  const updated=await l43Fetch("/auth/v1/user",{m:"PUT",tok:fresh.access_token,b:{password:next}});
  if(updated?.id!==original.uid)throw new Error("Alteração não confirmada.");
  if(l207SameSession(original)){
   l43Keep({...fresh,user:updated});fresh=null;
   toast("✅ Senha da conta redefinida com sucesso!");
  }else toast("✅ Senha alterada. Entre novamente com a nova senha.");
 }catch(e){toast("⚠️ "+l209AuthError(e))}
 finally{
  // Encerra somente a sessão provisória, se não foi adotada pelo jogo.
  if(fresh?.access_token)try{await l43Fetch("/auth/v1/logout?scope=local",{m:"POST",tok:fresh.access_token})}catch(_){}
  L209_authBusy=false;
 }
};
A.l209Forgot=async function(){
 if(L209_authBusy)return;
 L209_authBusy=true;
 try{
  const entered=await uiShow({title:"📧 Esqueci minha senha",msg:"Informe o e-mail cadastrado no Crims Deluxe para receber o link de recuperação.",input:true,def:l43Sess()?.em||l43Get("crims3_cloud_em")||"",ok:"Enviar link"});
  if(entered===null)return;
  const email=String(entered).trim().toLowerCase();
  if(!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)){toast("Informe um e-mail válido.");return}
  await l43Fetch("/auth/v1/recover?redirect_to="+encodeURIComponent(L209_RECOVERY_URL),{m:"POST",b:{email}});
  await uiShow({title:"📧 Recuperação solicitada",msg:"Se houver uma conta associada ao e-mail informado, você receberá um link para definir a nova senha. Confira também a pasta de spam. Abra o link mais recente e escolha sua nova senha.",ok:"Entendi",cancel:"Fechar"});
 }catch(e){toast("⚠️ "+l209AuthError(e))}
 finally{L209_authBusy=false}
};
function l209Buttons(){return '<div class="l43-row">'+B("Redefinir senha da conta","l209Change","","g")+B("Esqueci minha senha","l209Forgot","","s2")+'</div>'}
function l209PasswordCard(){return '<div class="card l209-auth"><h2>🔐 Senha da conta</h2><p class="rpg-hint">Altere sua senha de acesso ou solicite um link de recuperação por e-mail. Seu save continua intacto.</p>'+l209Buttons()+'</div>'}
{const old=VW.sys;VW.sys=function(){let h=old.apply(this,arguments);
 if(L35().sys==="opt")h=h.replace(/(<div class="l35-sb[^"]*">)/,'$1'+l209PasswordCard());
 if(L35().sys==="cloud"){const acc=h.indexOf('<div class="card l43');if(acc>=0){const end=l24DivEnd(h,acc);if(end>acc)h=h.slice(0,end-6)+l209Buttons()+h.slice(end-6)}}
 return h
}}
try{L81_LOG.unshift(["Lote 209","22/12/2026","Segurança da conta","Sistema › Opções e Nuvem: redefina a senha com a senha atual ou recupere por e-mail. O fluxo de recuperação não altera o save."])}catch(e){}
