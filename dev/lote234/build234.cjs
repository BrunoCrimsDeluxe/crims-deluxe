const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
let h=fs.readFileSync(path.join(root,'index.html'),'utf8');
if(!h.includes('/* ===== Lote 234 · aviso de save recusado e centavos no cliente ===== */')){
 const js=fs.readFileSync(__dirname+'/lote234.js','utf8').trim(),css=fs.readFileSync(__dirname+'/lote234.css','utf8').trim();
 const i=h.lastIndexOf('</script>');if(i<0)throw Error('no final script');
 h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
 if(!h.includes('#l234-save'))h=h.replace('</head>','<style>\n'+css+'\n</style>\n</head>');
 fs.writeFileSync(path.join(root,'index.html'),h);
}
console.log('Lote 234 sources ready');
