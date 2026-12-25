// node -r ./tests/preparar227.cjs tests/loteNNN.test.cjs
// Os testes antigos comparam trechos do código. A etiqueta l227T("sistema__funcao",X) só devolve X, então é retirada da leitura.
const fs=require('node:fs'),ler=fs.readFileSync;
fs.readFileSync=function(p,...a){const r=ler.call(this,p,...a);return typeof r==='string'&&/index\.html$/.test(String(p))?r.replace(/l227T\("[\w$]+",([\w$]+)\)/g,'$1'):r};
