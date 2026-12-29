# Lote 234 — Aviso de save recusado e centavos no cliente
29/12/2026
- Corrige o `ReferenceError: l231Before is not defined` na abertura: o rastreio do Lote 231 passa a existir antes do primeiro `tick`, da renda passiva e de `L82()`.
- Mantém o bloqueio rigoroso do servidor. Nenhum SQL de produção foi alterado.
- Com conta em modo rigoroso, a renda passiva e a renda ao dormir deixam de creditar reais no cliente.
- Antes de enviar, o cliente liquida o grupo L231, arredonda para baixo só os saldos que mudaram e evita reenviar um save que o fiscal recusaria.
- Recusa de save mostra aviso persistente em pt-BR, com motivo em linguagem simples e pedido para recarregar. O toast respeita intervalo de 60s.
- Causas que pedem mudança no servidor (não aplicadas): qualquer alteração de `bank`/`money`/`fii`/`cdb` acima de R$ 90.071.992.547.409,91 é recusada como `UNSAFE_BRL_PRECISION`, inclusive transferência ou saque de saldo histórico já acima desse teto.
