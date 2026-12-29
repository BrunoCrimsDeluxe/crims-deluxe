const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(root+'/index.html','utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
if(h.includes('Lote 242 · prêmios'))throw Error('lote 242 already applied');
if(!h.includes('Lote 241 · rebalanceamento'))throw Error('lote 241 required first');
one('<title>Crims Deluxe 3 · v241</title>','<title>Crims Deluxe 3 · v242</title>');
one('L43_VER="v241"','L43_VER="v242"');
h=h.replaceAll('l214ver=241','l214ver=242');
h=h.replaceAll('S.l214ver=241','S.l214ver=242');
const js=fs.readFileSync(__dirname+'/lote242.js','utf8').trim();
const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');
h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
fs.writeFileSync(root+'/index.html',h);
console.log('Built v242 '+Buffer.byteLength(h));
