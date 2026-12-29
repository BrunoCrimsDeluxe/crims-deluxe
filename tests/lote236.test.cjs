const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8');
const js=fs.readFileSync(root+'/dev/lote236/lote236.js','utf8');
const sql1=fs.readFileSync(root+'/dev/lote236/01_prepare236.sql','utf8');
const sql2=fs.readFileSync(root+'/dev/lote236/02_gate236.sql','utf8');
const sql3=fs.readFileSync(root+'/dev/lote236/03_activate236.sql','utf8');
let count=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++count)+'.js'});
}
assert.equal(count,10);
assert.ok(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1])>=236);
assert.equal(h.match(/L43_VER="v(\d+)"/)[1],h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]);
assert.ok(h.includes('l214ver='+h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]));
assert.ok(h.includes('S.l214ver='+h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]));
assert.ok(h.includes('Lote 234 · aviso de save recusado'));assert.ok(h.includes('Lote 235 · rebalanceamento'));
assert.ok(h.includes(js.trim()));assert.ok(h.includes('L81_LOG.unshift(["Lote 236"'));
assert.ok(h.indexOf('Lote 235 · rebalanceamento')<h.indexOf('Lote 236 · prestígio'));
assert.ok(sql1.includes("search_path=''"));assert.ok(sql1.includes('l236_nw'));assert.ok(sql1.includes('1000000'));
assert.ok(sql1.includes('grant execute on function public.l236_prestige'));
assert.ok(!/grant execute on function crims_economy/.test(sql1+sql2));
assert.ok(sql2.includes('saves_l64_l236_progress'));assert.ok(sql2.includes('UNVERIFIED_PRESTIGE'));assert.ok(sql2.includes('UNVERIFIED_LEVEL'));
assert.ok(sql2.includes('l236_progress'));assert.ok(sql3.includes('enabled=true'));
assert.ok(!sql1.includes('version_allowed'));assert.ok(sql1.includes('Não altera saves existentes')||sql1.includes('Não altera saves'));

function totalXp(lv,xp){return 50*(lv-1)*lv+xp}
function budget(hours){return 15000+40000*Math.min(48,Math.max(0,hours))}
function reason({b,a,isNew=false,hours=0,permit=false,legacy=false,admin=false}){
 if(!a)return 'INVALID_PROGRESS';
 if(a.xp>=a.lv*100)return 'INVALID_XP';
 if(isNew)return a.pres===0&&a.lv===1?null:'UNVERIFIED_INITIAL_PROGRESS';
 if(!b)return 'LEGACY_PROGRESS_REVIEW';
 if(admin)return null;
 if(a.pres<b.pres)return 'PRESTIGE_DECREASE';
 if(a.pres>b.pres+1)return 'UNVERIFIED_PRESTIGE';
 if(a.pres===b.pres+1){
  if(a.lv!==1||a.day!==1)return 'PRESTIGE_RESET_REQUIRED';
  if(permit||legacy)return null;
  return 'UNVERIFIED_PRESTIGE';
 }
 if(a.lv<b.lv)return a.lv===1&&a.day===1?null:'LEVEL_DECREASE';
 const d=totalXp(a.lv,a.xp)-totalXp(b.lv,b.xp);
 if(a.lv===b.lv)return null;
 if(d>budget(hours))return 'UNVERIFIED_LEVEL';
 return null;
}
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:3,lv:1,xp:0,day:1},permit:true}),null);
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:4,lv:1,xp:0,day:1},permit:true}),'UNVERIFIED_PRESTIGE');
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:3,lv:10,xp:20,day:8},permit:true}),'PRESTIGE_RESET_REQUIRED');
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:3,lv:1,xp:0,day:1},legacy:true}),null);
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:3,lv:1,xp:0,day:1}}),'UNVERIFIED_PRESTIGE');
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:1,lv:10,xp:20,day:8}}),'PRESTIGE_DECREASE');
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:2,lv:11,xp:0,day:8},hours:0}),null);
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:2,lv:1000,xp:0,day:8},hours:1}),'UNVERIFIED_LEVEL');
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:2,lv:4,xp:0,day:8}}),'LEVEL_DECREASE');
assert.equal(reason({b:{pres:2,lv:10,xp:20,day:8},a:{pres:2,lv:1,xp:0,day:1}}),null);
assert.equal(reason({a:{pres:0,lv:1,xp:0,day:1},isNew:true}),null);
assert.equal(reason({a:{pres:9,lv:1,xp:0,day:1},isNew:true}),'UNVERIFIED_INITIAL_PROGRESS');
assert.equal(reason({b:{pres:999,lv:1000,xp:10,day:20},a:{pres:999,lv:1000,xp:10,day:21}}),null);
assert.ok(budget(0)>=15000);assert.ok(totalXp(11,0)-totalXp(10,20)<budget(0));

const notices=[];
const c={
 console,Date,Math,JSON,Number,crypto:{randomUUID:()=>'00000000-0000-4000-8000-000000000236'},
 toast:m=>notices.push(m),l43Sess:()=>({uid:'x'}),l232Online:()=>true,l43Tok:async()=>({uid:'x',at:'t'}),
 l207SameSession:()=>true,l43Up:async()=>true,l43Meta:()=>({at:'rev'}),l43Fetch:async()=>({outcome:{pres_to:3}}),
 l43Err:(j)=>String(j&&j.message||''),l234Plain:m=>'OLD:'+m,l234Notice:(m)=>notices.push(m),
 uiConfirm:async()=>true,nw:()=>2e6,S:{pres:2,lv:10,day:8,xp:20},A:{pres:async function(){c.S.pres++}},
 L43:{last:JSON.stringify({pres:2,lv:10,day:8}),paused:0,st:'ok',msg:''},L81_LOG:[],CD3_SLOT:1,
 setTimeout:()=>0
};
vm.createContext(c);vm.runInContext(js,c);
c.L236.q={enabled:true};
assert.equal(c.l236WouldReject({pres:4,lv:1,day:1}),'UNVERIFIED_PRESTIGE');
assert.equal(c.l236WouldReject({pres:3,lv:1,day:1}),'UNVERIFIED_PRESTIGE');
c.L236.permit=true;assert.equal(c.l236WouldReject({pres:3,lv:1,day:1}),'');
assert.ok(c.l234Plain('UNVERIFIED_PRESTIGE').includes('prestígio'));
assert.equal(c.l234Plain('UNVERIFIED_BRL'),'OLD:UNVERIFIED_BRL');
assert.equal(c.L81_LOG[0][0],'Lote 236');
console.log('PASS: v236 syntax, prestige/level rules, ranking SQL markers, client notice without spam path');
