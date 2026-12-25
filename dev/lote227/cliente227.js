/* Lote 227: cada ganho e gasto leva o nome do sistema; o servidor confere e decide quanto vale. */
let L227_TAG=null;
function l227T(tag,x){L227_TAG=tag;queueMicrotask(()=>{if(L227_TAG===tag)L227_TAG=null});return x}
function l227Take(){const t=L227_TAG;L227_TAG=null;return t}
/* saldo cortado pelo servidor: acerta o aparelho sem criar lançamento novo */
function l227Aplicar(c){
 const n=k=>{const v=Number(c&&c[k]);return Number.isFinite(v)&&v>0?v:0},m=n("money"),b=n("bank"),f=n("fii"),cc=n("cc");
 if(!(m||b||f||cc))return false;
 L224_SUSPEND++;try{S.money=Math.max(0,S.money-m);S.bank=Math.max(0,(S.bank||0)-b);if(f&&S.fii)S.fii.principal=Math.max(0,S.fii.principal-f);if(cc)l214CCAdj(L82(),-cc,true)}finally{L224_SUSPEND--}
 const brl=m+b+f;log("⚖️ O servidor não reconheceu "+(brl?M(brl):"")+(brl&&cc?" e ":"")+(cc?l82C(cc):"")+" de ganhos e corrigiu o saldo.");
 try{toast("⚖️ Saldo corrigido pelo servidor.")}catch(e){}return true
}
let L227_MODO="",L227_VER=0;
async function l227Recibo(s,rev,dono){
 /* só o modo de bloqueio corta saldo; observando, confere o modo a cada 10 min */
 if(L227_MODO!=="enforce"&&Date.now()-L227_VER<600000)return;
 try{const r=await l43Fetch("/rest/v1/rpc/l227_recibo",{m:"POST",tok:s.at,b:{p_slot:+CD3_SLOT,p_rev:rev}});L227_VER=Date.now();L227_MODO=r&&r.modo||"";
  if(S===dono&&l207SameSession(s)&&r&&r.corte&&l227Aplicar(r.corte)){save();try{R(1)}catch(e){}}}catch(e){}
}
/* Loteria: com conta, o número sai do servidor. Sem resposta, o sorteio espera a próxima virada do dia. */
let L227_NUM=0,L227_LOT=0;
function l227Num(){const n=L227_NUM;L227_NUM=0;return n||ri(1,2000)}
async function l227Loteria(){
 if(L227_LOT)return;L227_LOT=1;const dono=S;
 try{const s=await l43Tok();if(!s)return;const t=S.lot.t.map(x=>+x);
  const r=await l43Fetch("/rest/v1/rpc/l227_loteria",{m:"POST",tok:s.at,b:{p_bilhetes:t,p_premio:Number(S.lot.cc)||200000}});
  if(!r||!r.numero||S!==dono)return;L227_NUM=+r.numero;S.lot.cc=+r.premio;l103LotDrawLocal();save();try{R(1)}catch(e){}
 }catch(e){}finally{L227_LOT=0}
}
/* nome do sistema no extrato */
const L227_NOME={renda:"Renda passiva",banco:"Banco",corridas:"Corridas",futebol:"Futebol",basquete:"Basquete",rpg:"Templo e RPG",hexen:"HeXeN",cassino:"Cassino e jogos",loteria:"Loteria",imoveis:"Imóveis",bolsa:"Bolsa de valores",espaco:"Espaço e mineração",cambio:"Câmbio",politica:"Política",guerra:"Guerras",gangue:"Gangue e território",vizinhos:"Vizinhos",crime:"Crimes e roubos",trabalho:"Trabalho",industria:"Fábricas",boate:"Boates",aeroporto:"Aeroporto",mapa:"Mapa e missões",fazenda:"Zona Rural",historia:"História e metas",vida:"Casa, saúde e loja",admin:"Administrador",geral:"Outros"};
function l227Nome(o){const [f,n]=String(o).split("__");return n&&L227_NOME[f]?L227_NOME[f]:o}
