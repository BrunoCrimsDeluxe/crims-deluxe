# Crims Deluxe · Lote 217 — 25/12/2026

Basquete no celular.

- Rolagem: `VW.l190bb` reabria a arena a cada redesenho do jogo (1 s) e recriava a tela inteira, voltando ao topo. Agora `l190BbPaint` só troca o corpo quando o conteúdo muda e mantém a rolagem; o saldo é atualizado à parte (`.l217-sal`).
- A quadra da tela inicial bloqueava o arrasto (`touch-action:none`). Botão de jogar fica acima dela.
- Avisos (`#toast`) e janelas (`#uim`, ex.: renomear time) abriam atrás da arena.
- Código da sala online: o teclado não fecha mais enquanto se digita, e a tela "Procurando adversário" aparece mesmo com o campo em foco (iPhone).
- Botão Roubo: o alcance (52) era menor que a separação mínima entre jogadores (58) e nunca funcionava; agora 72, no solo e no online.
- Cesta com falta: 1 lance extra (dava 3 ou 4).
- Fôlego do elenco volta a 100 a cada dia; técnico +8 não cobra de novo.
- Partida: segurar Arremesso não seleciona texto nem cancela o toque. Sair da partida online usa `uiConfirm`.

Sem SQL. Nenhum saldo alterado.

Teste: `node tests/lote217.test.cjs`.
