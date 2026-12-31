# Lote 249 — Revenda fixa de propriedades compradas em CCoin

Base: Lote 248, commit a0377ce0eb66be3b2b3644fbb85ece11af3990b4. Data: 31/12/2026.

- Boates e imóveis da carteira clássica comprados com CCoin: venda por R$ 10.000 por bem, sem devolver CCoin e sem alterar preço de compra, valorização, produção ou aluguel. Aplica-se também à liquidação de boates do impeachment.
- Compras em reais continuam com os cálculos anteriores. A carteira imobiliária oficial do Supabase cobra BRL e permanece com revenda de 70% da aquisição. Não altera veículos, melhorias, trocas de casa/estádio nem cria novas rotinas de venda.
- Novas compras persistem o campo `l249Currency` com a moeda efetivamente usada. Saves antigos não guardavam a moeda; inferência explícita pela regra VIP histórica: p >= R$ 10 mi (boates) e paid > R$ 10 mi (imóveis), nunca o valor de mercado atual para imóveis. Se o preço original foi alterado por admin ou se um bem histórico fora dessas regras foi adquirido em outra moeda, a inferência poderá não corresponder à origem real.
- A interface, confirmação, valor creditado e histórico local seguem a mesma regra. Revenda após confirmação verifica identidade e presença para impedir pagamento duplicado. Nenhuma alteração retroativa nos saldos ou nas propriedades existentes, além da marca de moeda inferida quando o save é carregado.
- O L247 permite as mecânicas clássicas no cliente; o servidor recebe os saves, mas não comprova a origem dos ganhos locais. Foi verificado no Supabase que a carteira oficial debita BRL, portanto nenhuma migração SQL é exigida para este ajuste. A revenda clássica não se torna uma transação autenticada individual pelo servidor.

## Validação
`node dev/lote249/test249.cjs`: PASS (10 scripts inline analisados; compra/registro de moeda e vendas comuns/VIP, cancelamento, duas confirmações concorrentes, histórico legado e liquidação).
Teste integral em navegador não executado: Chromium sem executável disponível no ambiente. Nenhum save de jogador utilizado.

## Rebuild
A partir de uma cópia íntegra do index.html L248, `python3 dev/lote249/build249.py index.html`.
