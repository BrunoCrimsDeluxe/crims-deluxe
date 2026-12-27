# Lote 230 · Minigames leves no celular

Causa da queda de FPS: cada quadro redesenhava do zero o que não muda. No Hero Combat eram cerca de 3.600 a 4.200 desenhos por quadro na arena e 7.100 no passeio pela cidade (cada janela de prédio). Na mineração, o brilho usava `shadowBlur`, recalculado a cada quadro. E o menu atrás do jogo continuava sendo refeito a cada segundo.

- `l230Sprite(chave,w,h,desenha)`: guarda desenhos prontos. Usado em prédios, fachadas, campo de botão, mesa de pebolim, quadra, asteroide e chão do mapa. Jogo novo deve guardar o cenário fixo assim.
- `l230Dpr(max,emMovimento)`: nitidez automática, uma chamada por quadro. Baixa se o quadro passa de 24 ms; se não ajudar, volta e não mexe mais.
- `l230Busy()`: com um jogo cobrindo a tela, `R()` espera e `#top`, `#v` e `#nav` ficam ocultos. Ao fechar, o menu é refeito.
- Mapa: `l141Hit` confere só os obstáculos da região (`l230Near`), com o mesmo resultado.

Medido em celular simulado sem placa de vídeo, FPS antes e depois. Processador normal: arena do Hero Combat 31–37 → 52, passeio 22 → 48. Processador 4× mais lento: basquete 30 → 59, botão 27 → 46, pebolim 28 → 53, mineração 9 → 20.

Sem SQL. Nenhum saldo alterado. Não testado em aparelho real.

`node dev/lote230/build230.cjs` aplica sobre a v229. Teste: `node tests/lote230.test.cjs`.
