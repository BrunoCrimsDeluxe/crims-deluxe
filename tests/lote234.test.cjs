const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.resolve(__dirname,'..'),h=fs.readFileSync(root+'/index.html','utf8'),js=fs.readFileSync(root+'/dev/lote234/lote234.js','utf8');
assert.ok(Number(h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1])>=234);
assert.equal(h.match(/L43_VER="v(\d+)"/)[1],h.match(/<title>Crims Deluxe 3 · v(\d+)<\/title>/)[1]);
assert.ok(h.includes(js.trim()));
assert.ok(h.indexOf('function l231Before')<h.indexOf('let S=l224Wrap(load())'),'L231 tracking must exist before the save proxy is used');
assert.ok(h.includes('if(typeof l231Before==="function")l231Before(raw)'));
assert.ok(h.includes('if(!(typeof l231Strict==="function"&&l231Strict()))S.money+=inc()*dt/300*incomeFactor'));
let scripts=0;
for(const m of h.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1])||/type=["']application\//.test(m[1]))continue;
 new vm.Script(m[2],{filename:'inline-'+(++scripts)+'.js'});
}
assert.equal(scripts,10);

const notices=[];
const c={
 console,Date,Math,BigInt,Number,JSON,setTimeout,queueMicrotask,document:{getElementById:()=>null,createElement:()=>({setAttribute(){},innerHTML:''}),body:{appendChild(){}}},
 toast:m=>notices.push(m),esc:s=>String(s),l43Sess:()=>({uid:'x'}),
 l231FloorCents:v=>{const n=Math.floor(Number(v)*100+1e-9)/100;return Number.isFinite(n)?n:v},
 l231Settle(){},l231Compare:(a,b)=>Number(a)===Number(b)?0:Number(a)>Number(b)?1:-1,
 l231Positive:v=>Number(v)>0,l231Diff:(a,b)=>String(Number(a)-Number(b)),
 l224Value:v=>String(v),l224Parts:v=>{const s=String(v);const m=/^(\d+)(?:\.(\d+))?$/.exec(s);return m?{n:1n,scale:(m[2]||'').length}:null},
 l224Account:(o,k)=>String(k==='fii'?o.fii?.principal||0:k==='cdb'?0:k==='carry'?0:o[k]??0),
 l224Sum:vals=>String(vals.reduce((a,b)=>a+Number(b),0)),
 L43:{last:JSON.stringify({money:2000,bank:10,fii:{principal:0},cdb:[]}),paused:0,st:'ok',msg:''},
 S:{money:2000,bank:10},R(){},A:{l43Now(){}},VW:{sys:()=>''},step(){},l91Renda:()=>1,l43Json:()=>'{}',l43Err:(j)=>String(j&&j.message||''),
 l43Up:async()=>true,l43Flush(){},l43Meta:()=>({}),l231Strict:()=>true,L81_LOG:[]
};
vm.createContext(c);vm.runInContext(js,c);
assert.equal(c.l234Plain('CD3_UPDATE_REQUIRED: versão mínima 223 e save íntegro obrigatório.').includes('Recarregue'),true);
assert.equal(c.l234Plain('CD3_L231_BLOCKED: saldo não confirmado').includes('nuvem'),true);
assert.equal(c.l234Plain('UNSAFE_BRL_PRECISION').includes('centavo'),true);
c.l234Notice('CD3_L231_BLOCKED: saldo não confirmado.','UNVERIFIED_BRL');
c.l234Notice('CD3_L231_BLOCKED: saldo não confirmado.','UNVERIFIED_BRL');
assert.equal(notices.length,1,'repeat notice must not spam toasts');
assert.equal(c.l91Renda(),0);
c.L43.last='';
const sanitized=c.l234Sanitize({money:2000.129,bank:10,fii:{principal:0},cdb:[]});
assert.equal(sanitized.money,2000.12);
c.L43.last=JSON.stringify({money:2000,bank:10,fii:{principal:0},cdb:[]});
assert.equal(c.l234WouldReject({money:2100,bank:10,fii:{principal:0},cdb:[],loan:0,l214BankCarry:0}),'UNVERIFIED_BRL');
assert.equal(c.l234WouldReject({money:2000.129,bank:10,fii:{principal:0},cdb:[],loan:0,l214BankCarry:0}),'UNSAFE_BRL_PRECISION');
assert.equal(c.l234WouldReject({money:2000,bank:10,fii:{principal:0},cdb:[],loan:0,l214BankCarry:0}),'');
console.log('PASS: '+scripts+' scripts, early L231 tracking, save notice, cent rounding and unverified gain preflight');
