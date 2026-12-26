// node dev/lote229/build229.cjs   (aplica no index.html v228 e no espelho dev/cidadaos200.js)
const fs=require('fs'),path=require('path'),raiz=path.join(__dirname,'../..');
function troca(t,a,b){const c=t.split(a).length-1;if(c!==1)throw Error(c+' ocorrências: '+a.slice(0,90));return t.split(a).join(b)}
// Quem sai pela porta da Delegacia leva a marca "preso"; feridos e mortos continuam no hospital.
function delegacia(t){
 t=troca(t,'n.ai.wait=120;n.ai.ctl=1;n.ai.st="ferido";','n.ai.wait=120;n.ai.ctl=1;n.ai.st="ferido";n.ai.preso=1;');
 return troca(t,'a.ctl=1;a.st="ferido";a.hid=1;a.hx=del?.dx||100;','a.ctl=1;a.st="ferido";a.preso=1;a.hid=1;a.hx=del?.dx||100;');
}
const fi=raiz+'/index.html',fc=raiz+'/dev/cidadaos200.js';let h=delegacia(fs.readFileSync(fi,'utf8'));const c=delegacia(fs.readFileSync(fc,'utf8'));
h=troca(h,'l183Say(n,"Saí do hospital. Que dia...")','l183Say(n,a.preso?"Saí da cadeia! Nunca mais volto pra lá.":"Saí do hospital. Que dia...");delete a.preso');
h=troca(h,'· v228</title>','· v229</title>');h=h.replace(/l214ver=228\b/g,'l214ver=229');h=troca(h,'L43_VER="v228"','L43_VER="v229"');
const log='try{L81_LOG.unshift(["Lote 229","26/12/2026","Fala de quem sai da cadeia",`MAPA\n- O cidadão solto na porta da Delegacia agora diz "Saí da cadeia! Nunca mais volto pra lá.". Antes ele falava que tinha saído do hospital.\n- Quem foi ferido continua com a fala do hospital.`])}catch(e){}\n';
const k=h.indexOf('try{L81_LOG.unshift(["Lote 228"'),ke=h.indexOf('</script>',k);if(k<0)throw Error('sem dev log 228');
h=h.slice(0,ke)+'\n'+log+h.slice(ke);fs.writeFileSync(fi,h);fs.writeFileSync(fc,c);
