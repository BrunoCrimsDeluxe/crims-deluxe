// Separa as fotos do index.html em assets/img (site) ou junta tudo de novo (zip e link do celular).
// node dev/lote228/imagens.cjs separar <entrada.html> <saída.html> <pasta do site>
// node dev/lote228/imagens.cjs juntar  <entrada.html> <saída.html> <pasta do site>
const fs=require('fs'),path=require('path'),{createHash}=require('crypto');
const [,,modo,src,out,raiz]=process.argv;let h=fs.readFileSync(src,'utf8');const DIR='assets/img/';
if(modo==='separar'){
 const pasta=path.join(raiz,DIR),nomes=new Set();fs.mkdirSync(pasta,{recursive:true});
 const grava=(b64,ext)=>{const b=Buffer.from(b64,'base64'),n=createHash('sha256').update(b).digest('hex').slice(0,16)+'.'+ext;fs.writeFileSync(path.join(pasta,n),b);nomes.add(n);return DIR+n};
 // desenhos das cartas: só o base64 no mapa, com o prefixo no CSS
 h=h.replace(/^const L(?:73|151|152|154)_ART=\{.*$/gm,l=>l.replace(/"(UklGR[A-Za-z0-9+/=]+)"/g,(m,b)=>'"'+grava(b,'webp')+'"'));
 h=h.replace(/url\(data:image\/webp;base64,(\$\{L\d+_ART\[k\]\})\)/g,'url($1)');
 h=h.replace(/data:image\/(jpeg|webp);base64,([A-Za-z0-9+/=]{100,})/g,(m,t,b)=>grava(b,t==='jpeg'?'jpg':'webp'));
 console.log(nomes.size,'fotos');
}else if(modo==='juntar'){
 let n=0;h=h.replace(/assets\/img\/([0-9a-f]{16})\.(jpg|webp)/g,(m,a,e)=>{n++;return 'data:image/'+(e==='jpg'?'jpeg':'webp')+';base64,'+fs.readFileSync(path.join(raiz,m)).toString('base64')});
 console.log(n,'fotos embutidas');
}else throw Error('use separar ou juntar');
fs.writeFileSync(out,h);console.log((h.length/1e6).toFixed(2),'MB');
