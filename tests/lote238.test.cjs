const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote238/lote238.js','utf8');
const readme=fs.readFileSync(root+'/dev/lote238/README.md','utf8');
const files=['01_prepare238.sql','02_jobs_upkeep238.sql','03_income238.sql','04_activate238.sql','05_refund_gean.sql','06_version_gate238.sql'];
const sql=files.map(f=>fs.readFileSync(root+'/dev/lote238/'+f,'utf8')).join('\n');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);
assert.ok(h.includes('<title>Crims Deluxe 3 · v242</title>'));
assert.ok(h.includes('L43_VER="v242"'));assert.ok(h.includes('l214ver=242'));assert.ok(h.includes('S.l214ver=242'));
assert.ok(h.includes(js.trim()));assert.ok(h.includes('L81_LOG.unshift(["Lote 238"'));
assert.ok(h.includes('l238GuitarPay'));
assert.ok(js.includes('l238PayAllow'));assert.ok(js.includes('L238_BACK'));
assert.ok(js.includes('clubDaily'));assert.ok(js.includes('l211Close'));assert.ok(js.includes('l238AchKey'));
assert.ok(js.includes('l238_restart'));assert.ok(js.includes('Próximo expediente'));
assert.ok(js.includes('l238SwapCard'));assert.ok(!js.includes('pacPrize='));assert.ok(!js.includes('A.l90Comprar'));
assert.ok(!js.includes('log=function'));assert.ok(js.includes('l238PacPrize'));assert.ok(js.includes('l238ServerRestart'));
assert.ok(sql.includes('l238_pac_abort'));assert.ok(sql.includes('variable_conflict')||sql.includes('v_cards'));
assert.ok(sql.includes("search_path=''")||sql.includes("search_path TO ''"));
assert.ok(sql.includes('SECURITY DEFINER')||sql.includes('security definer'));
assert.ok(sql.includes('l238_club_match'));assert.ok(sql.includes('l238_pac_end'));
assert.ok(sql.includes("p_item='casa'"));assert.ok(sql.includes('L238 reembolso'));
assert.ok(sql.includes("ilike '%gean%'"));assert.ok(sql.includes('79000'));
assert.ok(sql.includes('substring(v from 2)::int>=238'));
assert.ok(sql.includes('l238_upkeep_rate'));assert.ok(sql.includes('public.gov'));
assert.ok(readme.includes('backup')||readme.includes('Backup'));
assert.ok(readme.includes('06_version_gate238.sql'));
assert.ok(readme.includes('05_refund_gean.sql'));

function sqlStatements(src){
 const noComment=src.replace(/--.*$/gm,'');
 const out=[];
 const re=/\b(delete\s+from|update)\s+(?!of\b)([a-zA-Z_][\w\.]*)/gi;
 let m;
 while((m=re.exec(noComment))){
  if(/^update$/i.test(m[1]) && /do\s+$/i.test(noComment.slice(Math.max(0,m.index-4), m.index))) continue;
  const end=noComment.indexOf(';', m.index);
  const stmt=noComment.slice(m.index, end<0?noComment.length:end);
  out.push(stmt.replace(/\s+/g,' ').trim());
 }
 return out;
}
for(const f of files){
 const dml=sqlStatements(fs.readFileSync(root+'/dev/lote238/'+f,'utf8'));
 for(const stmt of dml){
  if(!/\bwhere\b/i.test(stmt)) assert.fail(f+' DELETE/UPDATE without WHERE: '+stmt);
 }
}

const notices=[];
const c={
 console,Date,Math,JSON,Number,toast:m=>notices.push(m),
 l232Online:()=>true,l43Sess:()=>({uid:'x'}),
 pay:c=>1,clubDaily:()=>{c.drained=1},settleIndustry:()=>{c.ind=1},
 l27Iptu:()=>99,l211Close:()=>true,l168Pay:()=>5,collectWealthTax:()=>1,
 l223TaxDaily:()=>({gross:10,net:8,ir:2,rate:20}),
 A:{ybScout(){c.scout=1},ybSell(){c.sell=1},crime(){c.crime=1},tutClaim(){},reset:async()=>{c.reset=1},l90Comprar:async()=>{}},
 S:{money:1000,lv:5,st:{cr:0},ach:{},l7:{casa:{}},clubTeam:{youth:[],cash:0}},
 log:()=>{},L227_TAG:null,L81_LOG:[],
 l227T:(t,x)=>x,M:n=>'R$ '+n,uiConfirm:async()=>true,
 l233JobCard:()=>'',l233Header:(a,b)=>a+b,l233Enabled:()=>true,l233Catalog:()=>[],l233Assets:()=>({}),
 l233Due:()=>0,l233Cash:String,l233Ready:()=>true,l233Price:()=>0,B:()=>'',esc:s=>s,CD3_SLOT:1,
 VW:{sys:()=>'',neg:()=>''},L233:{q:{}},l232When:s=>s,setInterval:()=>0,document:{hidden:true},
 IMV_BUY_TAX:0.04,IMV_SELL_FEE:0.06
};
vm.createContext(c);vm.runInContext(js,c);
assert.equal(c.pay(10),0);
c.L227_TAG='vida__eat';assert.equal(c.pay(10),1);
c.L227_TAG='imoveis__imvBuy';assert.equal(c.pay(10),0);
c.L227_TAG='trabalho__l39BkNew';assert.equal(c.pay(10),0);
c.L227_TAG='trabalho__topo';assert.equal(c.pay(10),0);
c.clubDaily();assert.equal(c.drained,undefined);
assert.equal(c.l27Iptu(),0);assert.equal(c.l211Close(),false);
c.A.ybScout();assert.equal(c.scout,undefined);
assert.ok(notices.some(x=>/servidor|cobrado/i.test(x)));
assert.equal(c.l238AchKey('Nível 5'),'lv5');assert.equal(c.l238AchKey('Casa completa'),null);
assert.equal(c.L81_LOG[0][0],'Lote 238');
console.log('PASS: v238 syntax, pay gate, daily pause, youth block, casa check, SQL WHERE, refund markers');
