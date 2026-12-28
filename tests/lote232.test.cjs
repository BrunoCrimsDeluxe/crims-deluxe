const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8'),js=fs.readFileSync(root+'/dev/lote232/lote232.js','utf8');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.ok(count>0);
assert.ok(h.includes('<title>Crims Deluxe 3 · v232</title>'));
assert.equal(h.split('/* ===== Lote 232 · pagamentos calculados e liquidados pelo Supabase ===== */').length,2);
let saves=0,meta=null;const S={money:200,bank:100,cdb:[],l82:{ccu:'123456789012345678901'},other:1};
const ctx={S,L231:{group:{}},L224_SUSPEND:0,L43:{},L43_MK:'test',l207SameSession:s=>s==='session',l43Set:(k,v)=>meta=v,l43Strip:x=>x,save:()=>saves++,Date};
vm.createContext(ctx);vm.runInContext(js.slice(js.indexOf('function l232Same'),js.indexOf('async function l232Refresh')),ctx);
const snap=JSON.parse(JSON.stringify(S)),r={revision:'new',patch:{money:150,cdb:[{id:'c'}]},removed:[],data:{money:150,cdb:[{id:'c'}]}};
assert.equal(ctx.l232Patch(S,'session',snap,r),true);assert.equal(S.money,150);assert.equal(S.other,1);assert.equal(saves,1);assert.equal(meta.at,'new');assert.equal(ctx.L43.last,JSON.stringify(r.data));assert.equal(ctx.L224_SUSPEND,0);
assert.equal(ctx.l232Patch(S,'session',snap,r),false);
assert.equal(ctx.l232Patch(S,'other',snap,r),false);
assert.equal(ctx.l232Patch(S,'session',JSON.parse(JSON.stringify(S)),{...r,duplicate:true}),false);
assert.equal(saves,1);
assert.ok(js.includes('/rest/v1/rpc/l232_transact'));assert.ok(js.includes('p_revision:rev'));assert.ok(js.includes('p_request:request'));
console.log('PASS: '+count+' inline scripts, v232, server route, stale session, stale local snapshot, duplicate receipt and suspended tracking');
