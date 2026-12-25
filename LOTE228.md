# Lote 228 · Venda de cartas e jogo mais leve

## Venda de cartas (HeXeN › Minha Loja)
O servidor recusava dois casos que o jogo permite:
- cartas criadas na Lista de Cartas (id como `nmxw91xu0`);
- preço em CCoin abaixo de ₵ 100, embora o jogo diga que o mínimo é ₵ 0,01.

As duas regras de `cg_anuncio` foram trocadas no Supabase (`supabase/migrations/20261225_228_venda_cartas.sql`). Se o servidor recusar, o jogo avisa em português.

## Fotos fora do arquivo principal
As 291 fotos ficam em `assets/img/`, com nome tirado do conteúdo, e o navegador só baixa as que aparecem na tela. `index.html`: 9,6 MB → 5,2 MB (comprimido: 5,0 MB → 1,7 MB).

- Foto nova embutida no `index.html`: `node dev/lote228/imagens.cjs separar index.html index.html .`
- Arquivo único para o zip e o link do celular: `node dev/lote228/imagens.cjs juntar index.html MASTER.html .`

Teste: `node tests/lote228.test.cjs`. `dev/lote228/build228.cjs` aplica o texto e a versão.
