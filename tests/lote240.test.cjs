const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote240/lote240.js','utf8');
const files=['01_prepare240.sql','02_apply240.sql','03_activate240.sql','05_fix240.sql','06_review240.sql','07_final240.sql','08_settle240.sql','09_touch240.sql','04_version_gate240.sql'];
const sql=files.map(f=>fs.readFileSync(root+'/dev/lote240/'+f,'utf8')).join('\n');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);
assert.ok(h.includes('<title>Crims Deluxe 3 · v240</title>'));
assert.ok(h.includes('L43_VER="v240"'));assert.ok(h.includes('l214ver=240'));assert.ok(h.includes('S.l214ver=240'));
assert.ok(h.includes(js.trim()));
assert.ok(h.includes('rel="icon"'));
assert.ok(js.includes('l240_loan_offer'));assert.ok(js.includes('proporcional')||js.includes('conservação'));
assert.ok(sql.includes("search_path=''"));
assert.ok(sql.includes('substring(v from 2)::int>=240'));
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
 for(const stmt of sqlStatements(fs.readFileSync(root+'/dev/lote240/'+f,'utf8'))){
  if(!/\bwhere\b/i.test(stmt)) assert.fail(f+' DELETE/UPDATE without WHERE: '+stmt);
 }
}
console.log('PASS: v240 syntax, server markers, SQL WHERE, version gate, favicon');
