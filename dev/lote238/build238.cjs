const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(root+'/index.html','utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
if(h.includes('Lote 238 · para de perder dinheiro'))throw Error('lote 238 already applied');
if(!h.includes('Lote 237 · Resetar Mundo'))throw Error('lote 237 required first');
one('<title>Crims Deluxe 3 · v237</title>','<title>Crims Deluxe 3 · v238</title>');
one('L43_VER="v237"','L43_VER="v238"');
h=h.replaceAll('l214ver=237','l214ver=238');
h=h.replaceAll('S.l214ver=237','S.l214ver=238');
if(h.includes('const IMV_BUY_TAX=.04,IMV_SELL_FEE=.06;'))h=h.replace('const IMV_BUY_TAX=.04,IMV_SELL_FEE=.06;','const IMV_BUY_TAX=0,IMV_SELL_FEE=0;');
const guitar='l227T("mapa__pagar",S).money += valor;';
if(!h.includes(guitar))throw Error('guitar pay marker missing');
h=h.replace(guitar,'if(typeof l238GuitarPay==="function")l238GuitarPay(valor);else l227T("mapa__pagar",S).money += valor;');
const js=fs.readFileSync(__dirname+'/lote238.js','utf8').trim();
const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');
h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
fs.writeFileSync(root+'/index.html',h);
console.log('Built v238 '+Buffer.byteLength(h));
