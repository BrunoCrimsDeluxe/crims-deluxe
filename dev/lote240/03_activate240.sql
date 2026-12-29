-- Ativar depois de 01–02 e do teste revertido. Não sobe o mínimo de versão.
do $$
begin
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'Strict L231 required'; end if;
 if not crims_economy.l239_on() then raise exception 'L239 required'; end if;
 update crims_economy.l240_config set enabled=true, changed_at=clock_timestamp() where id=1;
 if not found then raise exception 'L240 missing'; end if;
end $$;
