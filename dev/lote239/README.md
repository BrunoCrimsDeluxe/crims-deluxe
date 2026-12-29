# Lote 239 — Aluguéis pelo servidor
29/12/2026

Corrige efeitos do Lote 238 e devolve a aba Aluguéis pelo servidor. L231 continua em enforce.

## Ordem de deploy

1. Backup do banco.
2. Aplicar `01_prepare239.sql`, `02_rent239.sql`, `03_activate239.sql`, `05_fix239.sql`.

Catálogo (preço, aluguel/hora, retorno, teto diário da conta R$ 7.000.000):
kit R$ 81.900 · R$ 20.475/h · 4 h; apt R$ 322.000 · R$ 40.250/h · 8 h; sala R$ 605.000 · R$ 50.416,67/h · 12 h; casa R$ 794.880 · R$ 49.680/h · 16 h; loja R$ 1.334.000 · R$ 74.111,11/h · 18 h; galpão R$ 644.000 · R$ 26.833,33/h · 24 h; cobertura R$ 5.103.000 · R$ 141.750/h · 36 h; mansão R$ 13.125.000 · R$ 273.437,50/h · 48 h. Um imóvel sozinho não passa do teto. Revenda 70%.
3. Rodar `tests/economia239.test.sql` numa cópia, sempre com rollback.
4. Publicar o cliente v239.
5. Aplicar `04_version_gate239.sql` por último.

## Testes

- `node tests/lote239.test.cjs`
- `node tests/lote239.browser.cjs`
- `node tests/lote239.sweep.cjs`
- `tests/economia239.test.sql`
