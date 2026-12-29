const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(root+'/index.html','utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
if(h.includes('Lote 240 · o que estava pausado'))throw Error('lote 240 already applied');
if(!h.includes('Lote 239 · penalidades'))throw Error('lote 239 required first');
one('<title>Crims Deluxe 3 · v239</title>','<title>Crims Deluxe 3 · v240</title>');
one('L43_VER="v239"','L43_VER="v240"');
h=h.replaceAll('l214ver=239','l214ver=240');
h=h.replaceAll('S.l214ver=239','S.l214ver=240');
if(!h.includes('rel="icon"'))one('<meta name="theme-color" content="#11151d">','<link rel="icon" href="data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 32 32%22><rect width=%2232%22 height=%2232%22 rx=%226%22 fill=%22%2311151d%22/><text x=%2216%22 y=%2222%22 text-anchor=%22middle%22 font-size=%2216%22 fill=%22%23ffd27a%22>C</text></svg>"><meta name="theme-color" content="#11151d">');
one('try{const L0=fbLive();if(L0){fbLiveSettle();S.football.watch=null}}catch(e){console.error(e)}','try{const L0=fbLive();if(L0){const bootMoney=S.money,bootFinal=typeof fbLiveFinal==="function"?fbLiveFinal(L0):null,bootPending=S.football&&S.football.pendingCup?JSON.parse(JSON.stringify(S.football.pendingCup)):null;fbLiveSettle();const bootPrize=Math.max(0,(S.football&&S.football.cups&&S.football.cups[0]&&Number(S.football.cups[0].prize))||0);window.l240BootLive={action:L0.action,final:bootFinal,money:bootMoney,prize:bootPrize,pending:bootPending};S.football.watch=null}}catch(e){console.error(e)}');
const js=fs.readFileSync(__dirname+'/lote240.js','utf8').trim();
const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');
h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
fs.writeFileSync(root+'/index.html',h);
console.log('Built v240 '+Buffer.byteLength(h));
