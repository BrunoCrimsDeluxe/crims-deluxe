# Lote 227 · Servidor fiscal da economia

O jogo continua completo. Cada ganho e gasto (679 pontos) leva o nome do sistema, no formato `sistema__funcao`. A cada envio do save, o servidor refaz as contas por sistema e decide quanto daquele ganho vale.

**Estado: observando.** O servidor registra o que cortaria e não muda o saldo de ninguém.

## Como o servidor decide
- 28 sistemas em `crims_economy.l227_sistema`, cada um com um limite por dia de jogo contado no relógio do servidor.
- O que foi gasto em um sistema pode voltar para ele (venda, devolução, aposta).
- Pagamentos que nascem no servidor (liga, torneios, Copa, Conquista, vizinhos, ataques, Bolsa, ordens do admin) entram inteiros.
- Renda passiva: o teto é calculado pelos negócios, territórios e boates do save.
- Loteria: com conta, o número é sorteado no servidor, um sorteio a cada 45 min reais.

## O que ainda não é do servidor
Partidas, lutas e corridas são calculadas no aparelho. O servidor limita quanto elas podem render, não refaz a jogada. Itens e atributos também não são conferidos.

## Operação
- Ver o que seria cortado: `select * from crims_economy.l227_resumo where cortaria>0;`
- Ligar o bloqueio: `update crims_economy.l227_cfg set modo='enforce';`
- Voltar a observar: `modo='observe'`. Desligar: `modo='off'`.
- Antes de ligar: calibrar os limites com jogo real e testar a sequência completa jogo, corte, recibo e próximo envio, inclusive com o recibo perdido.

## Arquivos e testes
- `dev/economia227.sql` (migração `lote_227_fiscal_observando`), `tests/economia227.test.sql` (rodar em transação com ROLLBACK).
- `dev/lote227/build227.cjs <index v224> <saída>` aplica as etiquetas (precisa de `acorn` e `acorn-walk`).
- `node tests/lote227.test.cjs`; os testes anteriores rodam com `node -r ./tests/preparar227.cjs tests/loteNNN.test.cjs`, que retira a etiqueta antes de comparar trechos.
