const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(root+'/index.html','utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
if(h.includes('Lote 234 · rebalanceamento'))throw Error('lote 234 already applied');
one('<title>Crims Deluxe 3 · v233</title>','<title>Crims Deluxe 3 · v234</title>');
one('L43_VER="v233"','L43_VER="v234"');
h=h.replaceAll('l214ver=233','l214ver=234');
h=h.replaceAll('S.l214ver=233','S.l214ver=234');
const js=fs.readFileSync(__dirname+'/lote234.js','utf8').trim();
const marker='try{L81_LOG.unshift(["Lote 233"';
const i=h.lastIndexOf(marker);if(i<0)throw Error('lote 233 log missing');
const end=h.indexOf('</script>',i);if(end<0)throw Error('no final script');
h=h.slice(0,end)+'\n'+js+'\n'+h.slice(end);
fs.writeFileSync(root+'/index.html',h);
console.log('Built v234 '+Buffer.byteLength(h));
