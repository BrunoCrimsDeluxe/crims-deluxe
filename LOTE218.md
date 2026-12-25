# Crims Deluxe · Lote 218 — 25/12/2026

Basquete, Hero Combat, Sinuca e Futebol de Botão em tela cheia, na horizontal, no celular.

- Android: `requestFullscreen` na página inteira + `screen.orientation.lock("landscape")`; ao fechar o jogo, solta a trava e sai da tela cheia.
- Sem essas funções (iPhone, aplicativo) ou com o giro travado: a tela é desenhada girada por CSS (`body.l218-rot`) enquanto o aparelho está em pé. Ao virar, encaixa sozinha.
- `l218Pt(el,x,y)` converte o toque para as medidas do jogo. Todo toque nesses jogos deve usar essa função, nunca `getBoundingClientRect` direto.
- Layout deitado em `body.l218-land` (não depende de `@media orientation`). Avisos e janelas (`#toast`, `#uim`) giram junto.
- Escrevendo com o aparelho em pé (nome do herói, código da sala), a tela volta a ficar em pé.
- Basquete: só a partida fica deitada; o menu da arena continua em pé.
- Sinuca: `confirm()` trocado por `uiConfirm`; a tela cheia passou para a página inteira, porque avisos e janelas ficavam atrás da mesa.

Sem SQL. Nenhum saldo alterado. No computador, só a sinuca muda (janelas de confirmação).

Teste: `node tests/lote218.test.cjs`.
