// node dev/lote228/build228.cjs <index v227 com as fotos já separadas> <saída>
const fs=require('fs');const [,,src,out]=process.argv;let h=fs.readFileSync(src,'utf8');
function r(a,b){const c=h.split(a).length-1;if(c!==1)throw Error(c+' ocorrências: '+a.slice(0,90));h=h.split(a).join(b)}
r('· v227</title>','· v228</title>');h=h.replace(/l214ver=227\b/g,'l214ver=228');r('L43_VER="v227"','L43_VER="v228"');
r('if(e&&e.net)return "Sem conexão com a internet agora.";return String(','if(e&&e.net)return "Sem conexão com a internet agora.";if(/violates check constraint/.test(e&&e.message||""))return "O servidor não aceitou essa carta ou esse preço. Ela continua na sua coleção.";return String(');
const log='try{L81_LOG.unshift(["Lote 228","25/12/2026","Venda de cartas consertada e jogo mais leve",`HEXEN\n- Cartas criadas na Lista de Cartas agora podem ser vendidas em Minha Loja.\n- O preço em CCoin pode ir de ₵ 0,01 a ₵ 1 bilhão, como o jogo já dizia. Antes o servidor recusava menos de ₵ 100.\n\nJOGO MAIS LEVE\n- As fotos saíram do arquivo principal e só são baixadas quando aparecem na tela.\n- Abrir ou atualizar o jogo baixa cerca de um terço do que baixava.`])}catch(e){}\n';
const k=h.indexOf('try{L81_LOG.unshift(["Lote 227"'),ke=h.indexOf('</script>',k);if(k<0)throw Error('sem dev log 227');
h=h.slice(0,ke)+'\n'+log+h.slice(ke);fs.writeFileSync(out,h);
