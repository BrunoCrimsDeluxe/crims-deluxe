-- Activate only once the v233 Pages deployment and rolled-back integration test succeed.
do $$
begin
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') or not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'Strict L231 and L232 required';end if;
 update crims_economy.l233_config set enabled=true where id=1;
 if not found then raise exception 'L233 missing';end if;
end $$;
-- Emergency rollback: update crims_economy.l233_config set enabled=false where id=1;
-- Never turn off the L231 strict gate. Existing L232 paths remain enabled.
