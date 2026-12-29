# Lote 235 — Rebalanceamento de negócios e fábricas
29/12/2026

- Keep L231 strict, L232, L233 and the Lote 234 save-notice client. Do not apply this SQL from automation; the owner reviews and applies `01_rebalance235.sql` after publishing the v235 client.
- Scope: verified business income and verified factory batch cost/duration/quota. Jobs, darts, purchase prices of businesses/factories, sell prices of products, stock capacity and L232/L233 security stay as they are.
- Businesses: L233 paid `(base*1.5*level + 1.5% invested)*4` per 20 minutes, so level-1 payback was about one period. New income is `round((base*1.5*level + invested*0.015)*0.45, 2)` per period. Level-1 payback is about 3.0–3.7 hours of real play; upgrade payback grows with the existing 1.7 cost curve.
- Factories: L233 charged `base_price + 50*level` for `10*level` units, so margin exploded with level. New batch cost is `(base_price + 50)*level`. Duration is `max(10, round(base_duration*level/(1+0.08*(level-1))))` seconds. Account-wide cap: 6 batch starts per 20 minutes.
- Food recipes Massas/Carne/Sobremesas: production `base_price` 1750/3500/2700 so level-1 margin sits at or above 1.20x. Sell prices unchanged.
- In-flight batches keep stored cost, quantity and `ready_at`. Existing stock still sells at 85% of the catalog reference. Already collected business income is not clawed back. Future claims use the new income formula.
- Owner decision: the verified brewery already at level 10 keeps that level. No refund and no reset. New batch rules apply to every future start. The migration does not rewrite `l233_asset` rows.
- Version gate: `crims_economy.version_allowed` stays minimum 223 and still requires `client_ver` to match `l214ver`. v234 clients already published remain accepted. The v235 client stamps both as 235. This migration does not raise the minimum and does not change the gate.
- Simulation: `node dev/lote235/simular235.cjs`
- Tests: `node tests/lote233.test.cjs`, `node tests/lote234.test.cjs`, `node tests/lote235.test.cjs`. Optional SQL: `tests/economia235.test.sql` in a rolled-back synthetic transaction after the migration.
- Deploy order: publish v235 Pages, apply `01_rebalance235.sql`, run the rolled-back SQL test. Never disable L231 strict.
