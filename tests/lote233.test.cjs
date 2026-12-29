const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8'),js=fs.readFileSync(root+'/dev/lote233/lote233.js','utf8');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);assert.ok(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1])>=234);
assert.ok(h.includes('action.startsWith("l233_")?"/rest/v1/rpc/l233_transact":"/rest/v1/rpc/l232_transact"'));
let saves=0,meta=null;const S={money:200,bank:100,cdb:[],l82:{ccu:'123456789012345678901'},other:1};
const c={S,L231:{group:{}},L224_SUSPEND:0,L43:{},L43_MK:'test',l207SameSession:s=>s==='session',l43Set:(k,v)=>meta=v,l43Strip:x=>x,save:()=>saves++,Date};
vm.createContext(c);vm.runInContext(h.slice(h.indexOf('function l232Same'),h.indexOf('async function l232Refresh')),c);
const snap=JSON.parse(JSON.stringify(S)),r={revision:'new',patch:{money:150,cdb:[{id:'c'}]},removed:[],data:'{"money":150,"cdb":[{"id":"c"}]}'};
assert.equal(c.l232Patch(S,'session',snap,r),true);assert.equal(S.money,150);assert.equal(S.other,1);assert.equal(saves,1);assert.equal(meta.at,'new');assert.equal(c.L43.last,r.data);
assert.equal(c.l232Patch(S,'session',snap,r),false);
assert.equal(c.l232Patch(S,'old-session',snap,r),false);
assert.equal(c.l232Patch(S,'session',JSON.parse(JSON.stringify(S)),{...r,duplicate:true}),false);
const mock={A:{},VW:{neg:()=>'LEGACY',brw:()=>'LEGACY',job:()=>'LEGACY',cas:()=>'LEGACY',sys:()=>'LEGACY'},l232Online:()=>true,l43Sess:()=>({uid:'synthetic'}),l232Why:()=>'',l34BizAuto:()=>9,l23AutoSell:()=>1,setInterval:()=>{},esc:s=>String(s).replace(/[&<>]/g,''),B:(label,action,key,cls,disabled)=>'<button '+(disabled?'disabled ':'')+'data-a="'+action+'">'+label+'</button>',l232When:s=>s,l15Bet:()=>100,CD3_SLOT:1,L81_LOG:[],Date,Number};
vm.createContext(mock);vm.runInContext(js,mock);mock.L233.uid='synthetic';mock.L233.stamp=Date.now();mock.L233.q={enabled:true,server_time:new Date().toISOString(),catalog:[{kind:'biz',k:'bar',label:'Bar',base_price:15000,base_income:1200},{kind:'factory',k:'br',label:'Cervejaria',base_price:20000},{kind:'product',k:'lag',label:'Lager',parent:'br',base_price:1500,base_income:220},{kind:'job',k:'jar',label:'Jardineiro',base_income:1000}],assets:{bar:{level:1,income:7785,due:7785},br:{level:1}},stock:{lag:10},batches:{},xp:{}};
assert.ok(mock.VW.neg().includes('LEGACY'));assert.ok(mock.VW.neg().includes('l233BizClaim'));assert.ok(mock.VW.brw().includes('l233FactorySell'));assert.ok(mock.VW.job().includes('l233JobStart'));assert.ok(mock.VW.cas().includes('l233DartStart'));assert.equal(mock.l34BizAuto(),0);assert.equal(mock.l23AutoSell(),0);assert.equal(mock.l233Price({kind:'biz',base_price:15000},{}),9750);
console.log('PASS: 10 scripts, version 234, RPC routing, string data sync, duplicate/conflict, five views and legacy preservation');
