# Crims Deluxe · Lote 220 — 25/12/2026

Plano de saúde volta a funcionar.

- Causa: desde o Lote 214, `l214Vip` só considera paga a compra que chama `pay()`. O plano de saúde ainda tirava R$ 1 direto do dinheiro, então nada era cobrado nem ativado.
- Planos Básico (₵ 15) e Premium (₵ 40): contratar, trocar e renovar descontam a CCoin e ativam 30 dias. O plano entra no mesmo save da compra.
- Mesma origem: casas VIP, imóveis acima de R$ 10 milhões, estádios e suborno do promotor mostravam preço em CCoin, mas cobravam em reais depois de uma segunda pergunta. Agora cobram só a CCoin mostrada, com uma confirmação.
- Sem mudança no servidor.

Teste: `node tests/lote220.test.cjs`.
