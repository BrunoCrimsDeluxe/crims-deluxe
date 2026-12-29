# Lote 239 — Aluguéis pelo servidor
29/12/2026

Corrige efeitos do Lote 238 e devolve a aba Aluguéis pelo servidor. L231 continua em enforce.

## Ordem de deploy

1. Backup do banco.
2. Aplicar `01_prepare239.sql`, `02_rent239.sql`, `03_activate239.sql`.
3. Rodar `tests/economia239.test.sql` numa cópia, sempre com rollback.
4. Publicar o cliente v239.
5. Aplicar `04_version_gate239.sql` por último.

## Testes

- `node tests/lote239.test.cjs`
- `node tests/lote239.browser.cjs`
- `node tests/lote239.sweep.cjs`
- `tests/economia239.test.sql`
