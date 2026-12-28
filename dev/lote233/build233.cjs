const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..'),input=process.argv[2]||path.resolve(root,'../01_ANTES/index.html');
let h=fs.readFileSync(input,'utf8');
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('expected one: '+a.slice(0,120));h=h.slice(0,i)+b+h.slice(i+a.length)}
one('<title>Crims Deluxe 3 · v232</title>','<title>Crims Deluxe 3 · v233</title>');one('L43_VER="v232"','L43_VER="v233"');h=h.replaceAll('l214ver=232','l214ver=233');
one('L43.last=l43Strip(JSON.stringify(r.data));','L43.last=l43Strip(typeof r.data==="string"?r.data:JSON.stringify(r.data));');
one('l43Fetch("/rest/v1/rpc/l232_transact",{m:"POST"','l43Fetch(action.startsWith("l233_")?"/rest/v1/rpc/l233_transact":"/rest/v1/rpc/l232_transact",{m:"POST"');
const js=fs.readFileSync(__dirname+'/lote233.js','utf8').trim(),css=fs.readFileSync(__dirname+'/lote233.css','utf8').trim();
const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
one('</head>','<style>\n'+css+'\n</style>\n</head>');
fs.writeFileSync(root+'/index.html',h);console.log('Built v233 '+Buffer.byteLength(h));
