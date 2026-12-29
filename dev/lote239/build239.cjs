const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(root+'/index.html','utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
if(h.includes('Lote 239 · penalidades'))throw Error('lote 239 already applied');
if(!h.includes('Lote 238 · para de perder dinheiro'))throw Error('lote 238 required first');
one('<title>Crims Deluxe 3 · v238</title>','<title>Crims Deluxe 3 · v239</title>');
one('L43_VER="v238"','L43_VER="v239"');
h=h.replaceAll('l214ver=238','l214ver=239');
h=h.replaceAll('S.l214ver=238','S.l214ver=239');
const js=fs.readFileSync(__dirname+'/lote239.js','utf8').trim();
const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');
h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
fs.writeFileSync(root+'/index.html',h);
console.log('Built v239 '+Buffer.byteLength(h));
