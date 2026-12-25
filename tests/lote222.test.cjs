// Lote 222: o "/dia" dos Negócios usa a renda real (l222BizK) e "Renda por dia" mostra o dia inteiro (l222Dia)
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const h=fs.readFileSync(__dirname+'/../index.html','utf8');
assert(Number(h.match(/· v(\d+)<\/title>/)[1])>=222);
assert.strictEqual((h.match(/D=bizDem\(\),mu=l222BizK\(\)(?:,base=l222Dia\(\))?;/g)||[]).length,2);
assert(!/M\(inc\(\)\)/.test(h));
const src=fs.readFileSync(__dirname+'/../dev/lote222.js','utf8');
const S={biz:{a:2,b:0},mult:1,pres:0};
const BIZ=[['a','A',0,100],['b','B',0,50]];
const bizInc=b=>b[3]*(S.biz[b[0]]||0);
const inc=()=>BIZ.reduce((a,b)=>a+bizInc(b),0)*.3*.9+40;
const ctx={S,BIZ,bizInc,inc,DAY:1200,L126_INC:300,L168_G:.3,l221PresMul:p=>1+.25*p,L81_LOG:[],Object,isFinite,Math};
vm.createContext(ctx);vm.runInContext(src,ctx);
const K=ctx.l222BizK();assert(Math.abs(K-.3*.9*4)<1e-9,K);
assert.deepStrictEqual(Object.assign({},S.biz),{a:2,b:0});
assert.strictEqual(ctx.l222Dia(),(200*.27+40)*4);
S.biz.a=0;assert(Math.abs(ctx.l222BizK()-1.08)<1e-9);assert.strictEqual(S.biz.a,0);
assert.strictEqual(ctx.L81_LOG[0][0],'Lote 222');
console.log('lote222 PASS');
