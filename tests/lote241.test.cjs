const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote241/lote241.js','utf8');
const files=['01_prepare241.sql','02_rates241.sql','03_goals241.sql','04_activate241.sql','05_version_gate241.sql','06_review241.sql','07_version_gate241.sql','08_review241.sql','09_version_gate241.sql','10_wage241.sql','11_version_gate241.sql'];
assert.ok(h.includes('<title>Crims Deluxe 3 · v242</title>'));
assert.ok(h.includes('L43_VER="v242"'));
assert.ok(h.includes(js.trim()));
assert.ok(h.includes('mínimo 8 caracteres, com letras e números'));
assert.ok(!h.includes('mínimo 6 caracteres'));
const sql=files.map(f=>fs.readFileSync(root+'/dev/lote241/'+f,'utf8')).join('\n');
assert.ok(sql.includes("search_path=''"));
assert.ok(sql.includes('substring(v from 2)::int>=241'));
function sqlStatements(src){
 const noComment=src.replace(/--.*$/gm,'');
 const out=[];const re=/\b(delete\s+from|update)\s+(?!of\b)([a-zA-Z_][\w\.]*)/gi;let m;
 while((m=re.exec(noComment))){
  if(/^update$/i.test(m[1]) && /do\s+$/i.test(noComment.slice(Math.max(0,m.index-4), m.index))) continue;
  const end=noComment.indexOf(';', m.index);
  out.push(noComment.slice(m.index, end<0?noComment.length:end).replace(/\s+/g,' ').trim());
 }
 return out;
}
for(const f of files){
 for(const stmt of sqlStatements(fs.readFileSync(root+'/dev/lote241/'+f,'utf8'))){
  if(!/\bwhere\b/i.test(stmt)) assert.fail(f+' DELETE/UPDATE without WHERE: '+stmt);
 }
}
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
console.log('PASS v242 syntax, signup text, SQL WHERE, version gate');
