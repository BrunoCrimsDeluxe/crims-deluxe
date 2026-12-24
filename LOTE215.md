# Crims Deluxe · Lote 215 — 24/12/2026

- Ginásio de basquete: `l190BbDay` só paga a renda, e só cobra o técnico, de quem já gastou no basquete (ampliação, patrocínio ou técnico contratado). Antes pagava R$ 8.000 por dia a todos. A aba Estádio mostra R$ 0 e explica como começar a receber.
- Saves alterados por versões antigas: até a v167 a renda dos negócios crescia 1,7× por nível. Abrir um save atual com negócios perto do nível 50 numa dessas versões cria quatrilhões em 12 minutos de progresso offline, e a versão atual aceitava e enviava esse save à nuvem.
  - Toda gravação leva o carimbo `l215s`, igual a `last`. Versão antiga muda `last` e não muda o carimbo.
  - Carimbo diferente: o jogo volta para `crims3_l215_<slot>` (última cópia da versão atual), guarda o save recusado em `crims3_old_<slot>` e avisa na tela.
  - Continuam aceitos: save sem carimbo, save enviado pela v214 e, quando não há cópia boa, o próprio save.
- Nenhum saldo existente foi alterado. Sem SQL.

Limite: o saldo ainda é calculado no navegador; isto não impede um cliente modificado de propósito.

Teste: `node tests/lote215.test.cjs`.
