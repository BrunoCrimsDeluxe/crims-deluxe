/* ===== Lote 206 · Futebol na Praça de Lazer =====
 * O trio em pé conversa com os dados da Liga Nacional (servidor)
 * e da Copa do Mundo (save ativo). Nada é simulado por este diálogo.
 */
const L206_PZ={league:null,busy:false,fetchAt:0,wait:0,turn:0,cursor:0,near:false};
const l206Name=v=>typeof v==="string"?v.replace(/[\u0000-\u001f\u007f]/g," ").replace(/\s+/g," ").trim().slice(0,80):"";
function l206LeagueNews(D,uid,now=Date.now()){
 const out=[],minor=[],drops=[],last=D?.last;
 if(last){
  for(const [serie,k] of [["A","campeao"],["B","campeao_b"],["C","campeao_c"]]){
   const n=l206Name(last[k]);if(n)(serie==="A"?out:minor).push("Liga Nacional, Série "+serie+": "+n+" foi campeão da temporada "+last.id+"!");
  }
  // A classificação final é a mesma exibida em Futebol > Tabelas.
  // A Série C não tem descenso. Não inferir queda de tabelas incompletas.
  for(const [serie,dest] of [["A","B"],["B","C"]]){
   const rows=l155Rank((D.past||[]).filter(x=>Number(x.temporada)===Number(last.id)&&l155Ser(x.slot)===serie&&l206Name(x.nome)));
   if(rows.length!==10||new Set(rows.map(x=>x.slot)).size!==10||rows.some(x=>Number(x.j)!==Number(last.total)))continue;
   const lost=rows.slice(-2),n=lost.map(x=>l206Name(x.nome)).join(" e ");
   const a=rows[7],b=rows[8],tie=a.pts===b.pts&&(a.gp-a.gc)===(b.gp-b.gc)&&a.gp===b.gp;
   drops.push(tie?"Na tabela final da Série "+serie+", "+n+" ficaram na zona de queda para a "+dest+".":n+" foram rebaixados da Série "+serie+" para a "+dest+".");
  }
 }
 if(drops.length)out.push(drops.shift());
 const T=D?.current;
 if(T&&now-(D.at||0)<=120000&&Number(T.rodada)<Number(T.total)){
  const by=new Map((D.teams||[]).filter(x=>Number(x.temporada)===Number(T.id)).map(x=>[Number(x.slot),x]));
  const rd=Number(T.rodada)+1,games=(D.games||[]).filter(g=>Number(g.rodada)===rd&&g.gc==null&&g.gf==null&&l206Name(by.get(Number(g.casa))?.nome)&&l206Name(by.get(Number(g.fora))?.nome)).sort((a,b)=>a.casa-b.casa||a.fora-b.fora);
  const mine=uid&&games.find(g=>[by.get(Number(g.casa)),by.get(Number(g.fora))].some(t=>t?.user_id===uid));
  const g=mine||games.find(g=>l155Ser(g.casa)==="A")||games[0];
  if(g){
   const when=Number.isFinite(Date.parse(T.proxima))?" · "+l56Min(T.proxima):"";
   out.push("Próximo jogo da Liga, Série "+l155Ser(g.casa)+": "+l206Name(by.get(Number(g.casa)).nome)+" × "+l206Name(by.get(Number(g.fora)).nome)+" · rodada "+rd+when+".");
  }else out.push("A próxima rodada da Liga Nacional ainda aguarda a tabela de jogos.");
 }else if(!D)out.push("Estou esperando as notícias da Liga Nacional chegarem.");
 else out.push("Aguardando a atualização da próxima rodada da Liga Nacional.");
 return [...out,...drops,...minor];
}
function l206WorldNews(state){
 const F=state?.football||{},W=F.worldCup,t=state?.clubTeam,day=Number(state?.day)||1,out=[];
 const h=(Array.isArray(F.worldCupHistory)?F.worldCupHistory:[]).filter(x=>l206Name(x?.champion)).slice().sort((a,b)=>Number(b.finishedDay||b.day)-Number(a.finishedDay||a.day))[0];
 const champ=W?.status==="finished"?l206Name(W.champion)||l206Name(h?.champion):l206Name(h?.champion);
 if(champ)out.push("Você viu? "+champ+" foi o último campeão da Copa do Mundo!");
 if(W?.status==="active"){
  const stage=Number(W.stage)||0,n=W.nextMatch,ns=Number(n?.stage);
  if(W.registered&&!W.eliminated&&stage<4&&l206Name(t?.name)&&l206Name(n?.opponent)&&Number.isInteger(ns)&&ns===stage&&WC_ROUNDS[ns]){
   const d=Number(W.startDay)+ns+1;
   out.push("Na Copa do Mundo, "+l206Name(t.name)+" × "+l206Name(n.opponent)+" · "+WC_ROUNDS[ns]+(Number.isFinite(d)&&d>=day?" no dia "+d:"")+".");
  }else if(stage<4){
   const phase=WC_ROUNDS[stage],d=Number(W.startDay)+stage+1;
   out.push("Copa do Mundo: próxima fase é "+phase+(Number.isFinite(d)&&d>=day?", dia "+d:"")+". O confronto ainda não está definido para seu clube.");
  }else out.push("A Copa do Mundo está chegando ao fim; aguardando o resultado oficial.");
 }else{
  const next=W?.status==="signup"&&Number(W.startDay)>=day?Number(W.startDay):wcNextStart(day);
  out.push("A próxima Copa do Mundo começa no dia "+next+". Os confrontos saem após a abertura.");
 }
 return out;
}
function l206News(){const L=l206LeagueNews(L206_PZ.league,l155Uid()),W=l206WorldNews(S);return [...L.slice(0,2),...W.slice(0,1),...L.slice(2,3),...W.slice(1),...L.slice(3)]}
async function l206LoadLeague(){
 const Q=L206_PZ,now=Date.now();
 if(Q.busy||(Q.fetchAt&&now-Q.fetchAt<60000))return;
 Q.fetchAt=now;Q.busy=true;
 // Reaproveita um carregamento recente e válido da aba Futebol.
 if(L155.d&&!L155.err&&now-L155.at<60000){
  const d=L155.d,last=d.ts.find(x=>x.fim);
  const past=last?d.times.filter(x=>Number(x.temporada)===Number(last.id)):[];
  // L155 pode limitar o histórico; consultar a temporada final se incompleto.
  if(!last||past.length>=30||past.length===10&&!last.campeao_b&&!last.campeao_c){
   Q.league={at:L155.at,last,current:d.T,past,teams:d.T?d.times.filter(x=>Number(x.temporada)===Number(d.T.id)):[],games:d.jogos};Q.busy=false;return
  }
 }
 const controller=typeof AbortController==="function"?new AbortController():null,timeout=controller?setTimeout(()=>controller.abort(),12000):null;
 try{
  // Dados públicos que já alimentam a aba Futebol. Apenas SELECT, sem tokens privados.
  const o=controller?{signal:controller.signal}:{};
  const ts=await l43Fetch("/rest/v1/liga_temp?select=id,rodada,total,proxima,fim,campeao,campeao_b,campeao_c&order=id.desc&limit=4",o);
  if(!Array.isArray(ts))throw Error("Temporadas indisponíveis");
  const last=ts.find(x=>x.fim),current=ts.find(x=>!x.fim);
  const ids=[last?.id,current?.id].map(Number).filter(x=>Number.isSafeInteger(x)&&x>0);
  const cached=last&&Q.league?.last?.id===last.id&&Q.league.past?.length>=(last.campeao_b||last.campeao_c?30:10);
  const queryIds=cached?ids.filter(x=>x!==Number(last.id)):ids;
  const rd=Number(current?.rodada)+1;
  const [teams,games]=await Promise.all([
   queryIds.length?l43Fetch("/rest/v1/liga_time?select=temporada,slot,user_id,nome,pts,j,gp,gc&temporada=in.("+queryIds.join(",")+")&order=temporada.desc,slot.asc&limit=60",o):[],
   current&&Number.isSafeInteger(Number(current.id))&&Number.isSafeInteger(rd)&&rd<=Number(current.total)?l43Fetch("/rest/v1/liga_jogo?select=rodada,casa,fora,gc,gf&temporada=eq."+Number(current.id)+"&rodada=eq."+rd+"&order=casa.asc,fora.asc&limit=30",o):[]]);
  if(!Array.isArray(teams)||!Array.isArray(games))throw Error("Jogos indisponíveis");
  Q.league={at:Date.now(),last,current,past:cached?Q.league.past:teams.filter(x=>Number(x.temporada)===Number(last?.id)),teams:teams.filter(x=>Number(x.temporada)===Number(current?.id)),games};
 }catch(e){/* Mantém os resultados confirmados; partidas antigas deixam de ser anunciadas depois de 2 min. */}
 finally{if(timeout!=null)clearTimeout(timeout);Q.busy=false}
}
function l206Group(){return l162PzBuild().filter(n=>n.g===2&&!n.seat&&!n.walk)}
function l206Speak(n,text,duration=Math.max(4.8,Math.min(10,text.length/18))){
 for(const other of l206Group())if(other!==n)other.sayT=0;
 n.say=text;n.sayT=duration;L206_PZ.wait=duration+.6;
}
function l206PzStep(dt,L){
 const Q=L206_PZ,group=L.filter(n=>n.g===2&&!n.seat&&!n.walk),p=L141.pl;
 if(!p||group.length!==3||!group.some(n=>Math.hypot(n.x-p.x,n.y-p.y)<650)){Q.near=false;return}
 if(!Q.near){Q.near=true;Q.wait=.35}
 if(!Q.fetchAt||Date.now()-Q.fetchAt>=60000)void l206LoadLeague();
 Q.wait-=Math.min(.15,Math.max(0,dt));
 if(Q.wait>0||group.some(n=>n.sayT>0))return;
 const lines=l206News();if(!lines.length)return;
 const n=group[Q.turn++%group.length],line=lines[Q.cursor++%lines.length];l206Speak(n,line);
}
function l206TalkTo(n){
 if(!L206_PZ.fetchAt||Date.now()-L206_PZ.fetchAt>=60000)void l206LoadLeague();
 const lines=l206News(),text=lines[L206_PZ.cursor++%lines.length]||"Estou aguardando notícias do futebol.";
 l206Speak(n,text,Math.max(6,Math.min(10,text.length/18)));return text
}
// Balão próprio do trio: texto completo, largura limitada, várias linhas.
function l206Wrap(c,text,width){
 const lines=[];let line="";
 for(const word of String(text).split(/\s+/)){
  if(!word)continue;
  if(c.measureText(word).width>width){if(line){lines.push(line);line=""}for(const ch of word){if(line&&c.measureText(line+ch).width>width){lines.push(line);line=""}line+=ch}continue}
  const combined=line?line+" "+word:word;
  if(line&&c.measureText(combined).width>width){lines.push(line);line=word}else line=combined;
 }
 if(line)lines.push(line);return lines
}
function l206Bubble(c,x,y,text){
 c.save();c.font="700 13px system-ui,sans-serif";const lines=l206Wrap(c,text,245),w=Math.min(265,Math.max(80,...lines.map(s=>c.measureText(s).width+20))),h=lines.length*17+14,top=y-h;
 c.fillStyle="#f5f7f9f5";c.strokeStyle="#1f3553";c.lineWidth=1.5;l141RR(c,x-w/2,top,w,h,9);c.fill();c.stroke();
 c.beginPath();c.moveTo(x-6,y);c.lineTo(x+6,y);c.lineTo(x,y+7);c.closePath();c.fill();
 c.fillStyle="#172638";c.textAlign="center";c.textBaseline="middle";lines.forEach((s,i)=>c.fillText(s,x,top+10+i*17+5));c.restore()
}
