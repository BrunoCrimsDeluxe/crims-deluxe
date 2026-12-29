-- Ativar somente depois de 01–03 e do teste revertido. Não altera o mínimo de versão.
-- Emergência: update crims_economy.l238_config set enabled=false, changed_at=clock_timestamp() where id=1;
-- Nunca desligar o modo estrito L231.
do $$
begin
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'Strict L231 required'; end if;
 if not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'L232 required'; end if;
 if not exists(select 1 from crims_economy.l233_config where enabled) then raise exception 'L233 required'; end if;
 update crims_economy.l238_config set enabled=true, changed_at=clock_timestamp() where id=1;
 if not found then raise exception 'L238 missing'; end if;
end $$;
