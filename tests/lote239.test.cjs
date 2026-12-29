const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote239/lote239.js','utf8');
const files=['01_prepare239.sql','02_rent239.sql','03_activate239.sql','05_fix239.sql','06_cap239.sql','04_version_gate239.sql'];
const sql=files.map(f=>fs.readFileSync(root+'/dev/lote239/'+f,'utf8')).join('\n');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);
assert.ok(h.includes('<title>Crims Deluxe 3 · v239</title>'));
assert.ok(h.includes('L43_VER="v239"'));assert.ok(h.includes('l214ver=239'));assert.ok(h.includes('S.l214ver=239'));
assert.ok(h.includes(js.trim()));
assert.ok(js.includes('l239_imv_buy'));assert.ok(js.includes('70%'));assert.ok(js.includes('limitado pelo teto'));
assert.ok(sql.includes('search_path=\'\''));
assert.ok(sql.includes('l239_imv_claim'));assert.ok(sql.includes('0.70'));
assert.ok(sql.includes('substring(v from 2)::int>=239'));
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
 for(const stmt of sqlStatements(fs.readFileSync(root+'/dev/lote239/'+f,'utf8'))){
  if(!/\bwhere\b/i.test(stmt)) assert.fail(f+' DELETE/UPDATE without WHERE: '+stmt);
 }
}
console.log('PASS: v239 syntax, rental markers, SQL WHERE, version gate');
