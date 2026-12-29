# Lote 236 — Prestígio, nível e ranking conferidos
29/12/2026

- Keep L231 strict, L232, L233, L234 notice and L235 rebalance. Do not apply this SQL from automation; the owner reviews and applies it.
- Scope: prestige (`pres` / `stats.pres`), player level (`lv` / `data.lv` / `saves.lv`) and the online ranking copies of those two fields. Money gates stay as they are. Existing player values are not rewritten.
- Legitimate prestige: net worth `nw()` ≥ R$ 1.000.000, then prestige increases by exactly 1 and the run resets (`lv=1`, `day=1`). Each prestige still means +25% legacy client income; verified L233 payouts already ignore local prestige.
- Legitimate level: `gain(x)` adds XP and levels up while `xp >= lv*100`. XP sources stay client-side, so the server bounds the **total XP curve** `50*(lv-1)*lv + xp` by elapsed real time since the last accepted save (15.000 XP burst + 40.000 XP/hour, cap 48 h).
- Verified RPC `public.l236_prestige`: lock, receipt, revision match, exact NW check, SECURITY DEFINER, `search_path=''`, EXECUTE only for `authenticated`. The v236 client calls it, then performs the existing local prestige reset (CCoin, RPG, recibos, bônus) and uploads. The save gate consumes the permit.
- Clients older than v236 may still prestige locally: the gate accepts +1 only when the stored save already has NW ≥ 1.000.000 and the upload is a reset. Jumps of +2 or more are refused.
- Ranking: after activation, `rk_refresh` reads `l236_progress` (snapshot of current values at install, then only accepted saves). Tampered `stats.pres` cannot lift the board.
- Grandfather: install copies current `pres`/`lv`/`xp` into `l236_progress` and does not UPDATE `public.saves`. Extreme accounts keep 999/1000 until the owner chooses otherwise (see PR).
- Version gate unchanged: minimum 223, `client_ver` must match `l214ver`. v235 remains accepted. v236 stamps 236.
- Deploy: publish v236 Pages, apply `01_prepare236.sql` then `02_gate236.sql` (still disabled), run `tests/economia236.test.sql` in a rolled-back synthetic transaction, then `03_activate236.sql`. If SQL is applied before Pages, v235 prestige still works through the legacy +1 path; v236 RPC stays in maintenance until activation.
- Tests: `node tests/lote233.test.cjs`, `node tests/lote234.test.cjs`, `node tests/lote235.test.cjs`, `node tests/lote236.test.cjs`.
