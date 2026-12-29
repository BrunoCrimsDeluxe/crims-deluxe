# Lote 239 — Aluguéis pelo servidor
29/12/2026

Corrige efeitos do Lote 238 e devolve a aba Aluguéis pelo servidor. L231 continua em enforce.

## Ordem de deploy

1. Backup do banco.
2. Aplicar `01_prepare239.sql`, `02_rent239.sql`, `03_activate239.sql`, `05_fix239.sql`, `06_cap239.sql`.

Um imóvel por tipo e por slot (máximo 8). Teto de aluguel: R$ 1.000.000 por dia, por usuário, slot e época (`l239_config.rent_cap`).
Catálogo (preço, aluguel/hora, retorno sem teto, retorno se o imóvel for o único e o teto cortar):
kit R$ 81.900 · R$ 20.475/h · 4 h (R$ 491.400/dia, abaixo do teto);
apt R$ 322.000 · R$ 40.250/h · 8 h (R$ 966.000/dia, abaixo do teto);
galpão R$ 644.000 · R$ 26.833,33/h · 24 h (R$ 644.000/dia, abaixo do teto);
sala R$ 605.000 · R$ 50.416,67/h · 12 h, efetivo 14,5 h limitado pelo teto;
casa R$ 794.880 · R$ 49.680/h · 16 h, efetivo 19,1 h limitado pelo teto;
loja R$ 1.334.000 · R$ 74.111,11/h · 18 h, efetivo 32,0 h limitado pelo teto;
cobertura R$ 5.103.000 · R$ 141.750/h · 36 h, efetivo 122,5 h limitado pelo teto;
mansão R$ 13.125.000 · R$ 273.437,50/h · 48 h, efetivo 315 h limitado pelo teto.
A interface mostra o retorno efetivo com o portfólio atual. Revenda 70%.
3. Rodar `tests/economia239.test.sql` numa cópia, sempre com rollback.
4. Publicar o cliente v239.
5. Aplicar `04_version_gate239.sql` por último.

## Testes

- `node tests/lote239.test.cjs`
- `node tests/lote239.browser.cjs`
- `node tests/lote239.sweep.cjs`
- `tests/economia239.test.sql`
