/* Lote 195 — Basquete: lobby, partida tática PvP, ranking verdadeiro e visual. */
const L195_BB={state:null,rank:null,busy:false,err:"",uid:null,room:"",poll:0,rankAt:0};
function l195BbAccount(){
 const uid=l43Sess()?.uid||null;
 if(uid!==L195_BB.uid){Object.assign(L195_BB,{uid,state:null,rank:null,err:"",room:"",rankAt:0})}
 return uid;
}
function l195BbVisible(){return !!(L190_BB.ov&&L190_BB.tab==="champ"&&!L190_BB.g?.live&&!L190_BB.arcade204)}
function l195BbRefresh(){if(l195BbVisible())l190BbPaint()}
async function l195BbCall(op,args={}){
 if(L195_BB.busy)return;
 const uid=l195BbAccount();if(!uid){L195_BB.err="Entre na sua conta na nuvem para jogar online.";l195BbRefresh();return}
 const oldPhase=L195_BB.state?.phase;L195_BB.busy=true;L195_BB.err="";
 try{
  const s=await l43Tok();if(!s||s.uid!==uid)throw new Error("Sessão expirada. Entre novamente.");
  const r=await l43Fetch("/rest/v1/rpc/bb195_command",{m:"POST",tok:s.at,b:{p_op:op,...args}});
  if(l195BbAccount()!==uid)return;
  if(op==="rank"){if(!Array.isArray(r))throw new Error("Ranking indisponível.");L195_BB.rank=r;L195_BB.rankAt=Date.now()}
  else{if(!r||!["idle","waiting","playing","finished","abandoned"].includes(r.phase))throw new Error("Resposta inválida do servidor.");L195_BB.state=r}
 }catch(e){if(l195BbAccount()===uid)L195_BB.err=e.st===404?"Servidor PvP ainda não configurado. A partida local continua disponível.":l43SafeErr(e)}
 finally{L195_BB.busy=false;l195BbRefresh()}
 if(!L195_BB.err&&L195_BB.state?.phase==="finished"&&oldPhase!=="finished"&&op!=="rank")void l195BbCall("rank");
}
function l195BbArena(s){
 const attack=s.attack,actions=attack?[["drive","Infiltração","2 pts · segura contra defesa externa"],["mid","Média distância","2 pts · opção equilibrada"],["three","Bola de três","3 pts · maior risco"]]:[["paint","Fechar garrafão","Contém infiltrações"],["midguard","Marcar média distância","Contesta arremessos de dois"],["arc","Proteger perímetro","Contesta bolas de três"]];
 const court='<div class="l195-court" role="img" aria-label="Quadra de basquete com destaque para a posse"><div class="l195-half"><i></i><b>●</b><span></span></div><div class="l195-center"></div><div class="l195-half away"><i></i><b>●</b><span></span></div><div class="l195-possession '+(attack?'mine':'theirs')+'">🏀</div></div>';
 const done=s.phase==="finished",abandoned=s.phase==="abandoned";
 const title=done?(s.score>s.against?"Vitória!":s.score<s.against?"Derrota":"Empate"):abandoned?"Partida encerrada":attack?"Sua posse · ataque":"Posse adversária · defesa";
 return '<article class="l195-arena"><div class="l195-arena-top"><span>PARTIDA ONLINE · 4×4 TÁTICO</span><span>'+((done||abandoned)?"FINAL":"POSSE "+s.turn+" / "+s.total)+'</span></div><div class="l195-score"><div><small>'+esc(s.team)+'</small><strong>'+s.score+'</strong></div><div class="l195-vs">VS</div><div><small>'+esc(s.opponent)+'</small><strong>'+s.against+'</strong></div></div><div class="l195-progress"><i style="width:'+Math.min(100,(done?s.total:s.turn-1)/s.total*100)+'%"></i></div>'+court+'<h3>'+title+'</h3><p class="l195-last">'+esc(s.last||"")+'</p>'+((done||abandoned)?'<p>'+(done?"Resultado registrado no ranking online.":"Nenhum ponto foi registrado.")+'</p>':s.submitted?'<div class="l195-wait">✓ Jogada enviada. Aguardando a escolha do adversário…</div>':'<p>Escolha sua jogada. As duas decisões são reveladas juntas.</p><div class="l195-choices">'+actions.map(([k,n,d])=>'<button data-l190="pvp_move" data-v="'+k+'" '+(L195_BB.busy?"disabled":"")+'><b>'+n+'</b><small>'+d+'</small></button>').join("")+'</div>')+(!done&&!abandoned?'<div class="l195-arena-foot"><small>Prazo da posse: '+s.seconds+' s · volta ao entrar novamente</small><button data-l190="pvp_end" class="l195-secondary">Sair da partida</button></div>':'')+'</article>';
}
function l195BbRank(){const rows=L195_BB.rank;return '<div class="l195-rank"><div class="l195-rank-h"><h3>Ranking PvP</h3><button data-l190="pvp_rank" class="l195-secondary">Atualizar</button></div>'+(!rows?'<p>Atualize para consultar os resultados confirmados.</p>':!rows.length?'<p>Ainda não há partidas concluídas.</p>':'<div class="l195-rank-scroll"><table><thead><tr><th>#</th><th>Equipe</th><th>V</th><th>E</th><th>D</th><th>Pts</th></tr></thead><tbody>'+rows.map((r,i)=>'<tr><td>'+(i+1)+'</td><td>'+esc(r.team)+'</td><td>'+r.wins+'</td><td>'+r.draws+'</td><td>'+r.losses+'</td><td><b>'+r.points+'</b></td></tr>').join("")+'</tbody></table></div>')+'</div>'}
l190BbChampView=function(){
 const uid=l195BbAccount(),s=L195_BB.state||{phase:"idle"},active=s.phase==="playing",wait=s.phase==="waiting",result=["finished","abandoned"].includes(s.phase);
 return '<div class="l195-pvp"><div class="l195-online-h"><div><h3>Liga online</h3><p>Enfrente uma conta real. 12 posses alternadas, escolhas simultâneas, placar calculado no servidor.</p></div><span class="l195-tag">'+(uid?"CONTA CONECTADA":"SEM SESSÃO")+'</span></div>'+(!uid?'<p class="l195-alert">Entre na sua conta Supabase pela opção Nuvem do jogo.</p>':L195_BB.err?'<p class="l195-alert" role="status">'+esc(L195_BB.err)+'</p>':'')+
 (active||result?l195BbArena(s):"")+
 (wait?'<section class="l195-lobby"><h3>Buscando adversário…</h3><p>'+(s.room?"Sala privada "+esc(s.room):"Fila pública")+' · Não feche esta aba enquanto aguarda.</p><button data-l190="pvp_end" class="l195-secondary">Cancelar busca</button></section>':!active?'<section class="l195-lobby"><h3>'+((result)?"Nova partida":"Encontrar partida")+'</h3><p>Fila pública ou código combinado entre amigos. Os dois devem usar o mesmo código.</p><label>Código de sala (opcional)<input class="l195-room" maxlength="24" autocomplete="off" placeholder="Ex.: BRUNO-123" value="'+esc(L195_BB.room)+'" '+(!uid?"disabled":"")+'></label><div class="l195-choices"><button data-l190="pvp_join" '+(!uid||L195_BB.busy?"disabled":"")+'>Procurar jogador</button><button data-l190="pvp_status" class="l195-secondary" '+(!uid?"disabled":"")+'>Reconectar / atualizar</button></div></section>':'')+l195BbRank()+'</div>';
};
l190BbChampReg=function(){return l195BbCall("join",{p_team:L190S().team.name,p_room:L195_BB.room})};
l190BbChampSync=function(){return l195BbCall("status")};
// O placar local contra IA jamais é enviado à classificação PvP.
l190BbChampReport=async function(){};
(function(){
 const oldClick=l190BbClick;l190BbClick=function(e){
  const btn=e.target.closest("[data-l190]"),k=btn?.dataset.l190;
  if(k&&k.startsWith("pvp_")){
   e.preventDefault();e.stopPropagation();if(btn.disabled)return;
   if(k==="pvp_join"){const input=L190_BB.ov?.querySelector(".l195-room");L195_BB.room=(input?.value||"").trim().toUpperCase();if(!/^[A-Z0-9-]{0,24}$/.test(L195_BB.room))return toast("Use letras, números ou hífen no código.");return l190BbChampReg()}
   if(k==="pvp_move"){const s=L195_BB.state;if(s?.phase==="playing"&&!s.submitted)return l195BbCall("move",{p_match:s.id,p_turn:s.turn,p_move:btn.dataset.v})}
   if(k==="pvp_end"){if(L195_BB.state?.phase==="playing"&&!confirm("Cancelar a partida? Nenhum ponto será registrado."))return;return l195BbCall("leave")}
   if(k==="pvp_rank")return l195BbCall("rank");
   if(k==="pvp_status")return l195BbCall("status");return;
  }
  const r=oldClick.apply(this,arguments);
  if(k==="tab"&&btn.dataset.v==="champ"){if(l195BbVisible()&&!L195_BB.busy)void l195BbCall("status")}
  return r;
 };
 const oldPaint=l190BbPaint;l190BbPaint=function(){
  // Preserve o código digitado quando a atualização do servidor repinta a tela.
  const oldInput=L190_BB.ov?.querySelector(".l195-room");
  if(oldInput){L195_BB.room=oldInput.value; if(document.activeElement===oldInput&&l195BbVisible()&&!L195_BB.state?.id&&!L195_BB.err)return}
  const r=oldPaint.apply(this,arguments),ov=L190_BB.ov;if(!ov||L190_BB.g?.live)return r;
  const tab=ov.querySelector('[data-l190="tab"][data-v="champ"]');if(tab)tab.textContent="🌐 Liga online";
  if(L190_BB.tab==="jogo"){const body=ov.querySelector(".l190-bb-body"),hero=body?.querySelector(".l190-bb-hero");if(hero){const mode=document.createElement("div");mode.className="l195-mode";mode.innerHTML='<button data-l190="match"><small>PARTIDA LOCAL</small><b>4×4 arcade</b><span>Jogue em tempo real contra a IA.</span></button><button data-l190="tab" data-v="champ"><small>MULTIPLAYER</small><b>Liga online</b><span>Dispute contra jogadores reais.</span></button>';hero.after(mode)}}
  return r;
 };
 setInterval(()=>{if(!l195BbVisible()||L195_BB.busy||!l195BbAccount()||document.hidden)return;const s=L195_BB.state;if(!s||s.phase==="waiting"||s.phase==="playing"){void l195BbCall("status")}else if(Date.now()-L195_BB.rankAt>60000&&!L195_BB.err){void l195BbCall("rank")}},3000);
 const css=document.createElement("style");css.textContent=`
 .l190-bb-ov:not(.l191-live){--bb-bg:#101722;--bb-panel:#1a2534;--bb-line:#314257;--bb-orange:#fbad53;background:radial-gradient(ellipse at top,#293444,#101722 60%);font-family:system-ui,sans-serif}
 .l190-bb-ov:not(.l191-live) .l190-bb-box{width:min(1240px,100%);background:var(--bb-bg);border-inline:1px solid #354252}
 .l190-bb-hd{padding:15px 18px;background:#141d29}.l190-bb-tabs{padding:12px 16px;gap:8px;background:#192230}.l190-bb-tabs button{border-color:#34485e;border-radius:8px;padding:10px 15px}.l190-bb-tabs button.on{background:#fbad53;color:#18140f;border-color:#fbad53;box-shadow:none}
 .l190-bb-body{padding:20px 22px 30px;scrollbar-color:#556c81 #151e29}.l190-bb-hero{border-radius:16px;background:linear-gradient(110deg,#1e344c,#2a2634 72%,#73481f);border-color:#4e5365;padding:23px}.l190-bb-hero h3{font-size:clamp(22px,4vw,34px);letter-spacing:-.025em}.l190-bb-hero small{color:#ffc177}.l190-bb-card{background:#1a2534;border-color:#344558;border-radius:14px;padding:20px;margin-bottom:15px}.l190-bb-card h2{color:#f4f6fb}.l190-kpi>div{border:1px solid #35495d;border-radius:10px;background:#101b28;padding:13px}.l190-kpi small{color:#a7bbcf}.l190-kpi b{display:block;color:#f4f7fb;font-size:clamp(15px,2.3vw,23px);overflow-wrap:anywhere}.l190-it{border-color:#334458;background:#14202d;padding:13px}.l190-it small{color:#afc0d2}.l190-bb-card button.y,.l195-mode button,.l195-choices button,.l195-secondary{border:1px solid #5b6875;border-radius:10px;padding:12px;background:#26374b;color:#f4f6fa;font-weight:700;cursor:pointer}.l190-bb-card button.y,.l195-choices button:not(.l195-secondary){background:#fbad53;color:#211b14;border-color:#fbad53}.l190-bb-card button:disabled{opacity:.5;cursor:not-allowed}
 .l195-mode{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin:0 0 15px}.l195-mode button{text-align:left;display:grid;gap:7px;padding:20px;min-height:116px;background:linear-gradient(145deg,#233a51,#162433);border-color:#3b526a}.l195-mode button:last-child{background:linear-gradient(145deg,#614227,#2c2429);border-color:#b57b42}.l195-mode b{font-size:21px}.l195-mode small{color:#ffc177;letter-spacing:.07em}.l195-mode span{font-size:13px;color:#c5d1dc;font-weight:400}
 .l195-online-h,.l195-arena-top,.l195-arena-foot,.l195-rank-h{display:flex;justify-content:space-between;gap:12px;align-items:center;flex-wrap:wrap}.l195-online-h h3,.l195-pvp h3{margin:0;color:#f7f8fa}.l195-online-h p{max-width:620px}.l195-tag{font-size:11px;color:#b0e0b9;background:#233b35;border:1px solid #467360;padding:7px 10px;border-radius:20px;font-weight:800}.l195-alert{border:1px solid #a97844;background:#493623;padding:12px;border-radius:9px}.l195-lobby,.l195-rank,.l195-arena{margin-top:16px;background:#111c29;border:1px solid #3a4d61;border-radius:14px;padding:16px}.l195-lobby label{display:grid;gap:6px;color:#bdcce0;margin-top:12px}.l195-room{width:100%;max-width:300px;padding:12px;border:1px solid #506579;border-radius:9px;background:#0b141f;color:white;font:inherit;box-sizing:border-box}.l195-arena-top{font-size:11px;font-weight:800;letter-spacing:.07em;color:#ffbc76}.l195-score{display:grid;grid-template-columns:minmax(0,1fr) 40px minmax(0,1fr);gap:8px;align-items:center;text-align:center;margin:16px 0}.l195-score small{display:block;overflow-wrap:anywhere;color:#d0ddea;font-weight:700}.l195-score strong{display:block;font-size:clamp(36px,9vw,68px);font-variant-numeric:tabular-nums;line-height:1.1;color:#fff1d6}.l195-vs{color:#869aab;font-weight:800}.l195-progress{height:5px;background:#263649;border-radius:8px;overflow:hidden}.l195-progress i{display:block;background:#f5ac55;height:100%}.l195-court{height:clamp(110px,23vw,210px);max-width:660px;margin:15px auto;display:flex;position:relative;overflow:hidden;border:2px solid #f7e3ba;border-radius:8px;background:repeating-linear-gradient(90deg,#a96d38 0 30px,#b77d42 30px 60px)}.l195-half{position:relative;flex:1;border:1px solid #f5e5c7;overflow:hidden}.l195-half i{position:absolute;top:20%;left:-25%;width:75%;height:60%;border:2px solid #fff1d8;border-radius:50%}.l195-half span{position:absolute;left:0;top:35%;height:30%;width:25%;border:2px solid #fff0d5;background:#244a6d66}.l195-half.away{transform:scaleX(-1)}.l195-half b{position:absolute;left:4%;top:42%;color:#ffd4a1;z-index:2}.l195-center{position:absolute;top:34%;left:50%;transform:translateX(-50%);width:16%;height:32%;border:2px solid #fff0d5;border-radius:50%;z-index:2}.l195-possession{position:absolute;top:45%;font-size:24px;z-index:3;filter:drop-shadow(0 3px 3px #0008)}.l195-possession.mine{left:65%}.l195-possession.theirs{left:31%}.l195-last{padding:10px;background:#223449;border-radius:8px}.l195-choices{display:flex;gap:9px;flex-wrap:wrap;margin-top:10px}.l195-choices button{flex:1 1 145px;text-align:left}.l195-choices button small{display:block;font-size:12px;font-weight:500;margin-top:5px}.l195-choices button:disabled{opacity:.5}.l195-wait{padding:14px;background:#1e4339;border-radius:10px;color:#bce9c7}.l195-arena-foot{margin-top:12px;color:#b2c2d3}.l195-rank-scroll{overflow:auto}.l195-rank table{width:100%;border-collapse:collapse;margin-top:10px;text-align:center;min-width:300px}.l195-rank th,.l195-rank td{padding:10px 6px;border-bottom:1px solid #334457}.l195-rank th{color:#a9b9cb;font-size:12px}.l195-rank td:nth-child(2),.l195-rank th:nth-child(2){text-align:left}.l195-rank td:last-child{color:#fbc27d}
 @media(max-width:600px){.l190-bb-body{padding:10px 10px 24px}.l190-bb-hero,.l190-bb-card{padding:14px}.l195-mode{gap:8px}.l195-mode button{padding:12px;min-height:100px}.l195-mode b{font-size:16px}.l195-rank th,.l195-rank td{padding:8px 4px}.l190-it{gap:6px;padding:9px}.l195-lobby,.l195-arena,.l195-rank{padding:12px}}
 `;document.head.appendChild(css);
 try{L81_LOG.unshift(["Lote 195","21/12/2026","Basquete — Liga PvP","Partidas reais 4×4 táticas em 12 posses; busca pública e por código, placar servidor, ranking exclusivo de partidas concluídas; visual renovado. Requer a migração SQL do Lote 195."])}catch(e){}
})();
