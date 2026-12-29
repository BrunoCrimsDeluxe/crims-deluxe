const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote242/lote242.js','utf8');
const files=['01_prepare242.sql','02_pay242.sql','03_activate242.sql','04_version_gate242.sql','05_fix242.sql','06_version_gate242.sql','07_game_fixes242.sql','08_version_gate242.sql'];
assert.ok(h.includes('<title>Crims Deluxe 3 · v242</title>'));
assert.ok(h.includes('L43_VER="v242"'));
assert.ok(h.includes(js.trim()));
const sql=files.map(f=>fs.readFileSync(root+'/dev/lote242/'+f,'utf8')).join('\n');
assert.ok(sql.includes("search_path=''"));
assert.ok(sql.includes('substring(v from 2)::int>=242'));
assert.ok(files[files.length-1]==='08_version_gate242.sql');
assert.ok(h.includes('l242Shown'));
assert.ok(!h.includes('pagamento suspenso/i.test'));
assert.ok(!/grant execute on function public\.l242_.* to anon/i.test(sql));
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
for(const st of sqlStatements(sql)){
 if(!/\bwhere\b/i.test(st)) throw new Error('missing WHERE: '+st);
}
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);
console.log('PASS v242 syntax, SQL WHERE, version gate');
