/* Lote 222: os valores "/dia" mostram o que o jogador recebe de verdade */
function l222Dia(){return inc()*DAY/L126_INC}
function l222BizK(){
 /* reais por dia que cada unidade de bizInc rende de fato, com todos os ajustes da renda (Lote 168, IR, prestígio, política...) */
 const sv=Object.assign({},S.biz);let raw=0,K=0;
 try{
  BIZ.forEach(b=>raw+=bizInc(b));
  if(!(raw>0)){const k=BIZ[0][0];S.biz[k]=1;raw=bizInc(BIZ[0])}
  const i1=inc();BIZ.forEach(b=>S.biz[b[0]]=0);const i0=inc();
  K=raw>0?(i1-i0)*DAY/L126_INC/raw:0
 }catch(e){K=0}finally{Object.keys(S.biz).forEach(k=>{if(!(k in sv))delete S.biz[k]});Object.assign(S.biz,sv)}
 if(!(K>0)||!isFinite(K)){try{K=S.mult*l221PresMul(S.pres)*L168_G*DAY/L126_INC}catch(e){K=S.mult}}
 return K}
try{L81_LOG.unshift(["Lote 222","25/12/2026","Negócios mostram a renda certa por dia",`- O cartão de cada negócio, o total "Renda dos negócios", o "Próximo nível" e o "Se paga em" agora usam a renda que cai de fato no saldo, com o imposto, o limite do prestígio e os ajustes da economia.
- Antes o cartão ignorava esses ajustes e mostrava mais do que o jogador recebia (com 20 prestígios, cerca de 70% a mais).
- "Renda por dia" no Perfil, no Banco, no Início e no Painel também mostra o dia inteiro de jogo (20 min). Antes mostrava só 1/4 do dia.
- Nenhuma renda ou saldo mudou, só o que aparece na tela.`])}catch(e){}
