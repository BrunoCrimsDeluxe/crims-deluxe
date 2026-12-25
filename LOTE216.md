# Crims Deluxe · Lote 216 — 24/12/2026

Revisão geral: robô em todas as telas, mapa 2D, Hero Combat e minijogos (PC e celular), entradas inválidas em todos os campos, 60 dias de jogador parado, servidor e registros de erro.

- Xadrez: peças em SVG. Os símbolos Unicode viravam emoji preto em vários celulares e os dois lados ficavam pretos.
- Hero Combat › Casa › Missões: cobravam o ouro e não faziam nada. Agora têm objetivo, progresso (`S.hc.mis`) e prêmio: 5 vitórias na Arena (80), 3 monstros na floresta (120), 1 adversário de nível maior (250). Os preços não mudaram.
- Racha clandestino: só corre com 4 prestígios, como a tela já dizia. Antes, o carro de quem não tinha liberado corria sozinho e ganhava R$ 30 mil a cada 5 dias.
- Mapa 2D: o espaço (farol) e a letra E (palco) não roubam mais a tecla de quem está escrevendo.
- Fábricas: botão Distribuidora sem texto cortado em 360 px.

Nenhum saldo existente foi alterado. Sem SQL.

Teste: `node tests/lote216.test.cjs`.
