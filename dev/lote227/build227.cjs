// node dev/lote227/build227.cjs <entrada.html> <saída.html>  (requer acorn e acorn-walk)
const fs=require('fs'),path=require('path'),{scan}=require('./sites.cjs');
const [,,src,out]=process.argv;let h=fs.readFileSync(src,'utf8');const nl=h.slice(0,3000).includes('\r\n')?'\r\n':'\n';
const M=JSON.parse(fs.readFileSync(path.join(__dirname,'sistemas.json')));const fam={};
for(const k in M)if(k[0]!=='_')M[k].split(' ').forEach(n=>fam[n]=k);
const skip=/^(pay|l24Pay|l82Pay|l168Convert|l214.*|1)$/;const ed=[];const usados={};
for(const m of h.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/g)){
 if(m[2].length<1000)continue;const st=m.index+m[0].indexOf('>')+1;
 for(const s of scan(m[2])){
  if(skip.test(s.n)||s.k==='l214Move')continue;const p=s.p+st,e=s.e+st;let f=s.k.startsWith('loan')?'banco':fam[s.n];
  if(!f&&M._trechos[s.n]){const cx=h.slice(p-260,e+90);const t=M._trechos[s.n].find(x=>cx.includes(x[0]));f=t&&t[1]}
  if(!f){if(s.n!=='step')throw Error('sem sistema: '+s.n+' @'+p);continue}
  ed.push([p,e,`${f}__${s.n}`]);usados[f]=(usados[f]||0)+1;
 }}
ed.sort((a,b)=>b[0]-a[0]);const parts=[];let end=h.length;
for(const [p,e,t] of ed){parts.push(h.slice(e,end),`l227T("${t}",${h.slice(p,e)})`);end=p}
parts.push(h.slice(0,end));h=parts.reverse().join('');
function r(a,b,n=1){a=a.replace(/\n/g,nl);b=b.replace(/\n/g,nl);const c=h.split(a).length-1;if(c!==n)throw Error(c+' ocorrências: '+a.slice(0,90));h=h.split(a).join(b)}
// a origem passa a ser a etiqueta explícita, sem depender do nome da função no navegador
r('function l224Record(o,account,before,after,source=l224Origin()){\n','function l224Record(o,account,before,after,source){\n const tag227=l227Take();if(!source)source=L224_CONTEXT||tag227||(L224_SUSPEND||before===after?"":l224Origin());\n');
r('esc(L224_ORIGEM[e.source]||e.source)','esc(L224_ORIGEM[e.source]||l227Nome(e.source))');
r('/* Lote 224: diário local para conciliação',fs.readFileSync(path.join(__dirname,'cliente227.js'),'utf8').replace(/\r?\n/g,'\n')+'/* Lote 224: diário local para conciliação');
r('function l103LotDraw(){const L=S.lot;','function l103LotDraw(){if(l43Sess())return void l227Loteria();return l103LotDrawLocal()}\nfunction l103LotDrawLocal(){const L=S.lot;');
r('if(!L.cc)L.cc=l103LotPz();const n=ri(1,2000);let cc=0,brl=0;','if(!L.cc)L.cc=l103LotPz();const n=l227Num();let cc=0,brl=0;');
r('if(S===ledgerOwner){l224Ack(S,ledger);save()}L43.last=l43Strip(j);','if(S===ledgerOwner){l224Ack(S,ledger);save()}L43.last=l43Strip(j);await l227Recibo(s,at,ledgerOwner);');
r('L43.last=stripped;l43Set(L43_MK,{at,day:o.day,t:Date.now(),flush:1});if(S===ledgerOwner){l224Ack(S,ledger);save()}','L43.last=stripped;l43Set(L43_MK,{at,day:o.day,t:Date.now(),flush:1});if(S===ledgerOwner){l224Ack(S,ledger);save();l227Recibo(s,at,ledgerOwner)}');
r('· v224</title>','· v227</title>');
h=h.replace(/l214ver=224\b/g,'l214ver=227');r('L43_VER="v224"','L43_VER="v227"');
const log='try{L81_LOG.unshift(["Lote 227","25/12/2026","O servidor confere a economia de todos os sistemas",`SERVIDOR\n- Todo ganho e todo gasto leva o nome do sistema: corridas, futebol, basquete, Templo, HeXeN, cassino, imóveis, bolsa, espaço, política, guerra, gangue, vizinhos, fábricas, boates, aeroporto, mapa e os demais.\n- O servidor confere cada ganho com um limite próprio do sistema, pelo relógio dele.\n- Por enquanto só observa: nenhum saldo muda.\n\nLOTERIA\n- Com conta, o número sorteado sai do servidor.`])}catch(e){}\n';
const k=h.indexOf('try{L81_LOG.unshift(["Lote 224"');if(k<0)throw Error('sem dev log 224');
// entra depois do 224 para aparecer no topo
const ke=h.indexOf('</script>',k);h=h.slice(0,ke)+nl+log.replace(/\n/g,nl)+h.slice(ke);
fs.writeFileSync(out,h);console.log(ed.length,'pontos',usados);
