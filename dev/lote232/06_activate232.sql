-- Apply only after a successful deployment and rolled-back integration test.
do $$
begin
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'L231 strict mode is required';end if;
 update crims_economy.l232_config set enabled=true where id=1;
 if not found then raise exception 'L232 config does not exist';end if;
end $$;
-- Emergency rollback: UPDATE crims_economy.l232_config SET enabled=false WHERE id=1;
-- Do not deactivate the L231 strict gate.
