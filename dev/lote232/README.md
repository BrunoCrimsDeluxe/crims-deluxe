# Lote 232 — Crims Deluxe
Six server-authoritative payment paths: CDB, FII, roulette, lottery, official Liga Nacional prizes, verified new stock trades.
The L231 strict gate stays enforced. All other unverified browser-generated rewards stay blocked.
SQL migration order: 01 prepare, 02 transactions, 03 gate, 04 exact decimal + quotes (corrective/replacement definitions), 05 restrictive grants, 06 activate only after deploy. Existing production migrations must not be reapplied; these sources are for audit/recovery. Disable only L232 enabled in an emergency, not L231.
- CDB: 20 min per game day; 3/7/14/30/60-day terms; new principal limited to BRL 100M per slot, 25 applications; legacy principal only.
- FII: verified deposits earn 0.2% per complete 20 min, new principal locked for 60 minutes; BRL 100M/50 lots per slot; legacy principal preserved, no retroactive yield.
- Lottery: round every 3h20, ticket BRL 5,000, 10 tickets/account/round, server draw and settlement. Only new server receipts qualify.
- Roulette: server RNG, BRL 100–1B per wager, 3-second cooldown.
- Liga: only previously unpaid server awards after L231 strict activation/admin reset; historic pending awards require review.
- Bolsa: server-side exact 12-decimal CCoin settlement, quote limit and per-slot verified inventory. Legacy positions retained but not sellable until debit validation. Unverified bar-shop market impact disabled.
- Cent precision enforced, existing sub-cent residual truncated only when the relevant cash account moves. Large incompatible values require review rather than approximate payout.
- Committed receipt, authorized change and revision match in a single transaction. Original save otherwise unchanged.
- tests/economia232.test.sql uses synthetic users and ROLLBACK; never use real accounts for test payment.
- tests/lote232.test.cjs checks inline syntax and mock sync/conflicts. No live multiplayer/browser session test.
