-- Lote 240: último passo. Sobe o mínimo de versão para 240.
create or replace function crims_economy.version_allowed(v text,marker text)
returns boolean language sql immutable security invoker set search_path='' as $$
 select case when v ~ '^v[0-9]{1,8}$' and marker ~ '^[0-9]{1,8}$'
             then substring(v from 2)::int>=240 and marker::int=substring(v from 2)::int
             else false end
$$;

revoke all on function crims_economy.version_allowed(text,text) from public;
grant execute on function crims_economy.version_allowed(text,text) to authenticated, anon;

do $$
begin
 if crims_economy.version_allowed('v239','239') or not crims_economy.version_allowed('v240','240')
    or crims_economy.version_allowed('v240','239') then
  raise exception 'L240 version gate regression';
 end if;
end $$;
