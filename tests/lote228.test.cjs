const fs=require('fs'),path=require('path'),assert=require('node:assert/strict'),vm=require('vm');const raiz=path.join(__dirname,'..');
const h=fs.readFileSync(raiz+'/index.html','utf8');
assert(/· v\d+<\/title>/.test(h.slice(0,8000)));assert(!/data:image\/(jpeg|webp);base64,[A-Za-z0-9+/]{100}/.test(h),'foto embutida no index.html: rode dev/lote228/imagens.cjs separar');
assert(!/"UklGR[A-Za-z0-9+/=]{100}/.test(h),'desenho de carta embutido');
const usadas=new Set(h.match(/assets\/img\/[0-9a-f]{16}\.(jpg|webp)/g)),pasta=new Set(fs.readdirSync(raiz+'/assets/img').map(f=>'assets/img/'+f));
assert(usadas.size>280);for(const u of usadas){assert(pasta.has(u),'falta '+u);const b=fs.readFileSync(raiz+'/'+u);assert(u.endsWith('jpg')?b[0]===0xff&&b[1]===0xd8:b.toString('latin1',8,12)==='WEBP',u)}
for(const p of pasta)assert(usadas.has(p),'sobra '+p);
assert(h.length<6.5e6);
const f=h.match(/function l90Err\(e\)\{.*\}/)[0],C={};vm.runInNewContext(f,C);
assert(/não aceitou/.test(C.l90Err({message:'new row violates check constraint "x"'})));assert.equal(C.l90Err({message:'Oi'}),'Oi');
const sql=fs.readFileSync(raiz+'/supabase/migrations/20261225_228_venda_cartas.sql','utf8'),re=new RegExp(sql.match(/carta ~ '([^']+)'/)[1]);
for(const c of ['nmxw91xu0','f1','sm12','u54'])assert(re.test(c),c);for(const c of ['coin','n<b>12345','NMXW91XU0',''])assert(!re.test(c),c);
console.log('Lote 228 ok');
