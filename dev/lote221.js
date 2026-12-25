
/* ===== LOTE 221 · economia: cada R$ 100 mil difícil =====
   Negócios rendem 15% do que rendiam (L221_BIZ), FII 0,2%/dia, CDB 0,08% a 0,18%/dia, História com prêmio fixo menor,
   prestígio: +25% de renda por prestígio até o 10º, depois +5% por prestígio. Copa do Mundo VIP: ₵ 1. */
function l221PresMul(p){p=Math.max(0,Number(p)||0);return 1+.25*Math.min(p,10)+.05*Math.max(0,p-10)}
function l221PresAdj(){const p=Math.max(0,Number(S.pres)||0);return l221PresMul(p)/(1+.25*p)}
{const _i=inc;inc=function(){const a=_i.apply(this,arguments);try{if(a>0)return a*l221PresAdj()}catch(e){}return a}}
try{L81_LOG.unshift(["Lote 221","25/12/2026","Economia: cada R$ 100 mil volta a ser difícil",`REAIS
- Negócios: rendem 15% do que rendiam. O primeiro nível de um negócio agora se paga em cerca de 7 horas de jogo (antes, 1 hora).
- Prestígio: cada um continua dando +25% de renda até o 10º. Do 11º em diante, cada prestígio dá +5%.
- Bônus de prestígio em dinheiro: R$ 10 mil por prestígio, até R$ 100 mil (antes R$ 100 mil por prestígio, sem limite).
- FII: 0,2% por dia (antes 0,6%). CDB: 0,08% a 0,18% por dia (antes 0,25% a 0,52%). O CDB continua rendendo menos que o FII.
- História: prêmios dos capítulos menores e fixos. Antes cresciam com o patrimônio, sem limite.

CCOIN
- Continua raro: vem do admin, de prêmios e do Câmbio de ciência e minérios, sem mudança.
- Copa do Mundo VIP: ₵ 1 (antes ₵ 0,02, quase de graça). Os outros preços VIP não mudaram.

Nenhum saldo existente foi alterado.`])}catch(e){}
