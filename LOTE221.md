# Crims Deluxe · Lote 221 — 25/12/2026

Economia revisada: cada R$ 100 mil volta a ser difícil. O CCoin continua raro (escolha do Bruno).

- Negócios rendem 15% do que rendiam (`L221_BIZ`). O primeiro nível se paga em ~7 h de jogo (antes ~1 h).
- Prestígio: +25% de renda por prestígio até o 10º; do 11º em diante, +5% por prestígio (`l221PresAdj` no `inc`). 60 prestígios: ×6 (antes ×16).
- Bônus de prestígio em dinheiro: R$ 10 mil por prestígio, até R$ 100 mil (antes R$ 100 mil × prestígios, sem teto).
- FII 0,2%/dia (antes 0,6%). CDB 0,08% a 0,18%/dia (antes 0,25% a 0,52%).
- História: prêmio de capítulo = 20% do valor fixo da tabela; não cresce mais com o patrimônio.
- CCoin: Copa do Mundo VIP ₵ 1 (antes ₵ 0,02). Câmbio e demais preços VIP sem mudança.
- Nenhum saldo existente alterado. Sem SQL.

Robô só com renda passiva, comprando o negócio mais barato, do zero:

| | v220 | v221 |
|---|---|---|
| 1º R$ 100 mil | 8 h | 23 h |
| R$ 1 milhão acumulado | 14 h | 54 h |
| Renda com 100 h de jogo | R$ 13,5 mi/h | R$ 315 mil/h |
| Total em 150 h | R$ 1,43 bi | R$ 32 mi |

Teste: `node tests/lote221.test.cjs` (o teste 211 passou a esperar o FII de 0,2%).
