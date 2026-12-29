-- Lote 238: último passo. Sobe o mínimo de versão para 238.
-- Aplicar só depois de publicar o cliente v238. Clientes antigos passam a receber CD3_UPDATE_REQUIRED.
create or replace function crims_economy.version_allowed(v text,marker text)
returns boolean language sql immutable security invoker set search_path='' as $$
 select case when v ~ '^v[0-9]{1,8}$' and marker ~ '^[0-9]{1,8}$'
             then substring(v from 2)::int>=238 and marker::int=substring(v from 2)::int
             else false end
$$;

revoke all on function crims_economy.version_allowed(text,text) from public;
grant execute on function crims_economy.version_allowed(text,text) to authenticated, anon;

do $$
begin
 if crims_economy.version_allowed('v237','237') or not crims_economy.version_allowed('v238','238')
    or crims_economy.version_allowed('v238','237') then
  raise exception 'L238 version gate regression';
 end if;
end $$;
