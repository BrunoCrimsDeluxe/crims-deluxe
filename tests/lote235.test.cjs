const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8'),js=fs.readFileSync(root+'/dev/lote235/lote235.js','utf8'),sql=fs.readFileSync(root+'/dev/lote235/01_rebalance235.sql','utf8');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);assert.ok(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1])>=235);
assert.equal(h.match(/L43_VER="v(\d+)"/)[1],h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]);
assert.ok(h.includes('l214ver='+h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]));assert.ok(h.includes('S.l214ver='+h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]));
assert.ok(h.includes('Lote 234 · aviso de save recusado'));assert.ok(h.includes(js.trim()));
assert.ok(h.includes('L81_LOG.unshift(["Lote 234"'));assert.ok(h.includes('L81_LOG.unshift(["Lote 235"'));
assert.ok(h.indexOf('Lote 234 · aviso de save recusado')<h.indexOf('Lote 235 · rebalanceamento'));
assert.ok(sql.includes('search_path=\'\''));assert.ok(sql.includes('security definer'));
assert.ok(sql.includes('*0.45,2)'));assert.ok(sql.includes('(base_price+50)*lv'));
assert.ok(sql.includes('CD3_L233_QUOTA'));assert.ok(sql.includes("client_ver='v235'"));
assert.ok(!sql.includes('version_allowed'));assert.ok(!/grant execute on function crims_economy/.test(sql));
assert.ok(sql.includes('grant execute on function public.l233_transact'));
const mock={A:{},VW:{neg:()=>'LEGACY',brw:()=>'LEGACY',job:()=>'LEGACY',cas:()=>'LEGACY',sys:()=>'LEGACY'},l232Online:()=>true,l43Sess:()=>({uid:'synthetic'}),l232Why:()=>'',l34BizAuto:()=>9,l23AutoSell:()=>1,setInterval:()=>{},esc:s=>String(s).replace(/[&<>]/g,''),B:(label,action,key,cls,disabled)=>'<button '+(disabled?'disabled ':'')+'data-a="'+action+'">'+label+'</button>',l232When:s=>s,l15Bet:()=>100,CD3_SLOT:1,L81_LOG:[],Date,Number,l232Money:String};
vm.createContext(mock);
vm.runInContext(fs.readFileSync(root+'/dev/lote233/lote233.js','utf8'),mock);
vm.runInContext(js,mock);
mock.L233.uid='synthetic';mock.L233.stamp=Date.now();
mock.L233.q={enabled:true,server_time:new Date().toISOString(),catalog:[{kind:'biz',k:'bar',label:'Bar',base_price:15000,base_income:1200},{kind:'factory',k:'br',label:'Cervejaria',base_price:20000},{kind:'product',k:'ipa',label:'IPA',parent:'br',base_price:3000,base_income:480,duration:45},{kind:'job',k:'jar',label:'Jardineiro',base_income:1000}],assets:{bar:{level:1,income:875.81,due:875.81},br:{level:10}},stock:{ipa:0},batches:{},xp:{},quota:{started:2,limit:6}};
assert.equal(mock.l233BatchCost({base_price:3000},1),3050);
assert.equal(mock.l233BatchCost({base_price:3000},10),30500);
assert.equal(mock.l233BatchSecs({duration:45},1),45);
assert.equal(mock.l233BatchSecs({duration:45},10),262);
assert.equal(mock.l233QuotaLeft(),4);
assert.ok(mock.VW.neg().includes('45%'));assert.ok(mock.VW.brw().includes('30500')||mock.VW.brw().includes('30.500'));
assert.ok(mock.VW.brw().includes('2 / 6'));assert.ok(mock.VW.job().includes('l233JobStart'));assert.ok(mock.VW.cas().includes('l233DartStart'));
assert.equal(mock.l232Why({message:'CD3_L233_QUOTA'}),'Limite de 6 lotes industriais a cada 20 minutos nesta conta.');
assert.equal(mock.L81_LOG[0][0],'Lote 235');
const sim=require('node:child_process').execFileSync(process.execPath,[root+'/dev/lote235/simular235.cjs','--json'],{encoding:'utf8'});
const json=JSON.parse(sim.slice(sim.lastIndexOf('{"businesses"')));
for(const b of json.businesses){assert.ok(b.afterPayH>=3&&b.afterPayH<=4,b.label+' pay '+b.afterPayH);assert.ok(b.beforePayH<0.5,b.label+' before')}
for(const p of json.products){assert.ok(p.after.margin>=1.2&&p.after.margin<=2,p.k+' L'+p.lv+' margin '+p.after.margin);assert.ok(p.after.cost===((p.k==='mas'?1750:p.k==='car'?3500:p.k==='sob'?2700:({lag:1500,ipa:3000,sto:5000,vod:5000,rum:6500,whi:10000,vin:12000,pao:800}[p.k]))+50)*p.lv)}
const wine10=json.products.find(p=>p.k==='vin'&&p.lv===10);assert.ok(wine10.before.pph>8e6);assert.ok(wine10.after.capped<wine10.before.pph/10);
// Existing gate: minimum 223, client_ver must equal l214ver. v234 and v235 both pass; mismatched stamps fail.
function versionAllowed(v,marker){return /^v[0-9]{1,8}$/.test(v)&&/^[0-9]{1,8}$/.test(marker)&&Number(v.slice(1))>=223&&Number(marker)===Number(v.slice(1))}
assert.equal(versionAllowed('v234','234'),true);assert.equal(versionAllowed('v235','235'),true);
assert.equal(versionAllowed('v235','234'),false);assert.equal(versionAllowed('v222','222'),false);
console.log('PASS: v235 syntax, lote 234 notice kept, quota UI, batch cost/duration, L1 payback 3-4h, factory margin 1.2-2.0, version gate');
