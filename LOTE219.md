# Crims Deluxe · Lote 219 — 25/12/2026

Sinuca com controle de jogo profissional.

- Mira: deslizar o dedo na mesa gira o taco em volta da branca (`l208Slide`); toque aponta direto; faixa da esquerda = ajuste fino. No computador: mouse, com setas ou roda para o ajuste fino.
- Força: taco da direita, puxar para baixo e soltar; voltar ao topo cancela.
- Bola na mão: na saída (atrás da linha) e depois de falta (mesa toda), a branca é arrastada (`l208Hand`, `l208Spot`).
- Efeito na branca: `sx` (lados) e `sy` (segue/volta).
- Física 2: passos menores e contato calculado no instante exato. Antes a bola saía em média 2° fora da linha, e até 24° em tacada forte; agora sai na linha.
- Banca: a imprecisão dela subiu para compensar a física exata e manter a dificuldade parecida.
- Online: `pool219_shot` (migration `20261225_219_sinuca.sql`) só acrescenta funções; `solve2` tem que continuar igual a `l208Physics`.

Teste: `node tests/lote219.test.cjs`. Paridade navegador × PostgreSQL em 120 tacadas: mesmo resultado, diferença máxima 3,4e-13.
