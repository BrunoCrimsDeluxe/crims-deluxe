const vm=require("vm"),fs=require("fs"),assert=require("assert");
const final=fs.readFileSync("lote248/dev/classic248.js","utf8");
const src=fs.readFileSync("lote248/tests/script_09.js","utf8");
const classic={neg:()=>"Negócios clássicos",brw:()=>"Indústria clássica",job:()=>"Trabalho clássico"};
const later={neg:()=>"Negócios verificados",brw:()=>"Indústria verificada",job:()=>"Expedientes verificados",cas:()=>"Dardos verificados",sys:()=>"Sistema",bco:()=>"Banco"};
const c={VW:{...later},L247_BASE_VW:classic,L81_LOG:[]};vm.createContext(c);vm.runInContext(final,c);
for(const k of Object.keys(classic)){assert.strictEqual(c.VW[k],classic[k]);assert.strictEqual(c.VW[k](),classic[k]());}
for(const k of ["cas","sys","bco"])assert.strictEqual(c.VW[k],later[k]);
assert(src.includes('const L233_VIEWS=["cas","sys"];'));
assert(src.includes('for(const [view,card] of [["cas",l233DartCard]]){'));
assert(!src.includes('for(const [view,card] of [["neg",l233BizCard]'));
assert(!src.includes('return l238SwapCard(html,l238JobCard())'));
assert(!src.includes('return l238SwapCard(html,l238BizCard())'));
assert(src.includes("A[k]=L247_BASE_A[k]"));
console.log("PASS: três vistas clássicas; outros painéis intactos; sem wrappers de cards verificados nem polling L233 nesses menus.");
