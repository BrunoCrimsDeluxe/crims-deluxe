const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const h=fs.readFileSync(__dirname+'/../index.html','utf8'),src=fs.readFileSync(__dirname+'/../dev/praca206.js','utf8').trim();assert(h.includes(src));assert(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)?.[1])>=208);
function cut(a,b){const i=h.indexOf(a),j=h.indexOf(b,i+1);assert(i>=0&&j>i);return h.slice(i,j)}
let now=1000000,fail=false,uid='own',calls=[],msgs=[];class Clock extends Date{static now(){return now}}
const last={id:8,fim:true,rodada:18,total:18,campeao:'Campeão A',campeao_b:'Campeão B',campeao_c:'Campeão C'},current={id:9,fim:false,rodada:3,total:18,proxima:'2026-12-22T12:00:00Z'};
const rows=(season)=>Array.from({length:30},(_,i)=>({temporada:season,slot:i,user_id:i===20?'own':null,nome:'Clube '+i,pts:50-(i%10),j:18,gp:40,gc:10}));
const past=rows(8),teams=rows(9),games=[{rodada:4,casa:0,fora:1,gc:null,gf:null},{rodada:4,casa:20,fora:21,gc:null,gf:null},{rodada:3,casa:22,fora:23,gc:1,gf:0}];
const trio=[8,9,10].map((id,i)=>({id,g:2,act:'chat',nm:'NPC '+id,x:10+i*10,y:0,say:'',sayT:0,t:0})),other={id:3,g:1,act:'chat',x:0,y:0,say:'',sayT:0,t:0},all=[...trio,other];
const game={day:12,clubTeam:{name:'Meu Clube'},football:{worldCupHistory:[{day:1,champion:'Brasil'}],worldCup:{status:'active',startDay:11,registered:true,stage:1,nextMatch:{stage:1,opponent:'Japão'}}}};
const math=Object.create(Math);math.random=()=>.99;
const c={Date:Clock,Math:math,console,AbortController,setTimeout,clearTimeout,S:game,L141:{pl:{x:2000,y:0}},L155:{d:null,err:'',at:0},l155Uid:()=>uid,l56Min:()=> 'em ~10 min',L155_SER:['A','B','C'],WC_ROUNDS:['Oitavas de final','Quartas de final','Semifinal','Final'],wcNextStart:d=>d+(10-(d-1)%10),l162PzBuild:()=>all,L162_TALK:['Papo antigo'],L162PZ:{cur:8,res:0,talk:{}},l141Panel(){},l141Msg:(s)=>msgs.push(s),M:String,save(){},l43Fetch:async p=>{calls.push(p);if(fail)throw Error('offline');if(p.includes('liga_temp'))return [current,last];if(p.includes('liga_time'))return p.includes('(8,9)')?[...past,...teams]:teams;if(p.includes('liga_jogo'))return games;throw Error(p)}};
vm.createContext(c);vm.runInContext(cut('function l155Ser(slot)','function l155Uid()')+src+'\n'+cut('function l162PzStep(dt)','function l162PzNear()')+cut('function l162PzAct(k)','{const _c=l141Click;'),c);const run=s=>vm.runInContext(s,c);
(async()=>{
 run('l162PzStep(.05)');assert.equal(calls.length,0,'no network away from plaza');
 await run('l206LoadLeague()');assert.equal(calls.length,3);
 let news=run('l206News()').join('\n');assert(news.includes('Campeão A foi campeão'));assert(news.includes('Clube 8 e Clube 9 foram rebaixados da Série A para a B'));assert(news.includes('Clube 18 e Clube 19 foram rebaixados da Série B para a C'));assert(!news.includes('Clube 28 e Clube 29 foram rebaixados'));
 assert(news.includes('Clube 20 × Clube 21'));assert(news.includes('rodada 4'));assert(news.includes('Brasil foi o último campeão'));assert(news.includes('Meu Clube × Japão · Quartas de final no dia 13'));
 uid=null;assert(run('l206News()').join(' ').includes('Clube 0 × Clube 1'));
 await run('l206LoadLeague()');assert.equal(calls.length,3,'rate limited');now+=61000;await run('l206LoadLeague()');assert.equal(calls.length,6);assert(calls[4].includes('(9)'),'cached standings from final season');
 c.L141.pl={x:20,y:0};const turns=new Set(),spoken=new Set();
 for(let i=0;i<2800;i++){run('l162PzStep(.05)');const active=trio.filter(n=>n.sayT>0);assert(active.length<=1);if(active[0]){turns.add(active[0].id);spoken.add(active[0].say)}}
 assert.equal(turns.size,3);assert([...spoken].some(s=>s.includes('rebaixados')));assert([...spoken].some(s=>s.includes('Copa do Mundo')));assert([...spoken].some(s=>s.includes('Próximo jogo da Liga')));assert.equal(other.say,'');
 run('l162PzAct("conv")');assert(msgs.at(-1).includes('NPC 8'));assert(trio[0].say.length>34);assert(trio[0].sayT>=6);
 game.football.worldCup.nextMatch={stage:0,opponent:'Confronto desatualizado'};assert(!run('l206WorldNews(S)').join(' ').includes('Confronto desatualizado'));
 game.football.worldCup={status:'signup',startDay:21};assert(run('l206WorldNews(S)').join(' ').includes('dia 21'));assert(!run('l206WorldNews(S)').join(' ').includes('Japão'));
 game.football.worldCup={status:'finished',champion:'França'};assert(run('l206WorldNews(S)').join(' ').includes('França foi o último campeão'));
 now+=125000;fail=true;await run('l206LoadLeague()');news=run('l206News()').join(' ');assert(news.includes('Campeão A'));assert(!news.includes('Clube 0 × Clube 1'));assert(news.includes('Aguardando a atualização'));
 const words='O melhor espetáculo entre Clube Longo e Outro Time na Copa do Mundo';c.measure={measureText:s=>({width:s.length*7})};c.words=words;const wrapped=run('l206Wrap(measure,words,115)');assert.equal(wrapped.join(' '),words);assert(wrapped.every(x=>x.length*7<=115));
 console.log('PASS: actual plaza step and talk action; three alternating speakers, no overlapping bubbles; real league standings/champions/fixtures, own team preference, World Cup actual opponent and date, signup/finished, stale/offline cache, bounded name wrapping and request rate');
})().catch(e=>{console.error(e);process.exitCode=1});
