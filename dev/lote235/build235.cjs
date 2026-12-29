const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(root+'/index.html','utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
if(h.includes('Lote 235 · rebalanceamento'))throw Error('lote 235 already applied');
if(!h.includes('Lote 234 · aviso de save recusado'))throw Error('lote 234 save notice required first');
one('<title>Crims Deluxe 3 · v234</title>','<title>Crims Deluxe 3 · v235</title>');
one('L43_VER="v234"','L43_VER="v235"');
h=h.replaceAll('l214ver=234','l214ver=235');
const js=fs.readFileSync(__dirname+'/lote235.js','utf8').trim();
const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');
h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
fs.writeFileSync(root+'/index.html',h);
console.log('Built v235 '+Buffer.byteLength(h));
