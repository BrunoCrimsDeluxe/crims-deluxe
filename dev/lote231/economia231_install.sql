-- Install only after private preparation and gate function tests.
create trigger saves_01_l231_gate before insert or update on public.saves for each row execute function crims_economy.l231_gate();
