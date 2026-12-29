-- Lote 241: salário de cada expediente = base × 1,25 × promoção.
-- A promoção usa a contagem de expedientes: 6, 18, 36 e 72.
-- O gate de versão fica no arquivo 11.

create or replace function crims_economy.l233_rank(xp integer)
returns numeric language sql stable set search_path='' as $$
 select case
  when crims_economy.l241_on() then case when xp>=72 then 2 when xp>=36 then 1.75 when xp>=18 then 1.5 when xp>=6 then 1.25 else 1 end
  else case when xp>=360 then 3 when xp>=180 then 2.2 when xp>=90 then 1.7 when xp>=30 then 1.3 else 1 end
 end::numeric
$$;

create or replace function crims_economy.l241_job_wage(p_k text, p_base numeric, p_xp integer, p_part boolean)
returns numeric language plpgsql stable set search_path='' as $$
declare
 v_rank numeric;
 v_full numeric;
begin
 if not crims_economy.l241_on() then
  v_rank:=crims_economy.l233_rank(p_xp);
  v_full:=round(p_base*20*v_rank,2);
  if p_part then return round(v_full/4,2); end if;
  return v_full;
 end if;
 v_rank:=crims_economy.l233_rank(greatest(0, coalesce(p_xp,0)/25));
 return round(p_base*1.25*v_rank,2);
end $$;

revoke execute on function crims_economy.l233_rank(integer),
 crims_economy.l241_job_wage(text,numeric,integer,boolean)
 from public, anon, authenticated;
