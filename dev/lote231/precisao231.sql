-- Targeted exact fixed-point correction; behavior otherwise unchanged.
CREATE OR REPLACE FUNCTION crims_economy.financial_state(p_data text, p_stats jsonb, p_day integer, p_ver text)
 RETURNS jsonb
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
declare d jsonb; cash numeric; bank numeric; fii numeric; debt numeric; cdb numeric := 0; cc numeric; carry numeric; exact_cc numeric; malformed boolean;
begin
  d:=p_data::jsonb;
  cash:=crims_economy.safe_num(d->>'money'); bank:=crims_economy.safe_num(d->>'bank');
  fii:=coalesce(crims_economy.safe_num(d#>>'{fii,principal}'),0);
  debt:=coalesce(crims_economy.safe_num(d->>'loan'),0);
  cc:=coalesce(crims_economy.safe_num(d#>>'{l82,cc}'),0);
  carry:=coalesce(crims_economy.safe_num(d->>'l214BankCarry'),0)/100;
  if (d#>>'{l82,ccu}') ~ '^[0-9]{1,160}$' then
    exact_cc:=(d#>>'{l82,ccu}')::numeric * 0.000000000001;
    if exact_cc::double precision=cc::double precision then cc:=exact_cc; end if;
  end if;
  if jsonb_typeof(d->'cdb')='array' then
    select coalesce(sum(crims_economy.safe_num(j->>'principal')),0) into cdb from jsonb_array_elements(d->'cdb') j;
  end if;
  malformed:=jsonb_typeof(d) is distinct from 'object' or cash is null or bank is null;
  return jsonb_build_object('money',cash,'bank',bank,'fii',fii,'cdb',cdb,'debt',debt,'bank_carry',carry,'ccoin',cc,'financial_net',cash+bank+fii+cdb+carry-debt,'prestige',coalesce(crims_economy.safe_num(d->>'pres'),0),'day',p_day,'client_version',p_ver,'reported_nw',crims_economy.safe_num(p_stats->>'nw'),'local_treasury',crims_economy.safe_num(d#>>'{l18,pol,treas}'),'dictatorship',d#>'{l30,dit,on}','malformed',malformed);
exception when others then return jsonb_build_object('malformed',true,'day',p_day,'client_version',p_ver);
end $function$
;
CREATE OR REPLACE FUNCTION public.saves_l53_admin()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare d jsonb; base bigint; mx bigint; c record; arr text[]; cur numeric; had boolean; b4 numeric; af numeric; dnw numeric := 0; stale boolean := false; st jsonb; rid bigint;
begin
  if not exists (select 1 from public.adm_cmd where alvo = new.user_id and path <> 'l51_reset') then return new; end if;
  begin d := new.data::jsonb; exception when others then return new; end;
  if jsonb_typeof(d) is distinct from 'object' then return new; end if;
  had := (d->>'l53a') ~ '^[0-9]+$';
  base := case when had then (d->>'l53a')::bigint
               else (select coalesce(max(id), 0) from public.adm_cmd where alvo = new.user_id and aplicado_at is not null) end;
  select coalesce(max(id), 0) into rid from public.adm_cmd where alvo = new.user_id and path = 'l51_reset';
  base := greatest(base, rid);
  mx := base;
  for c in select id, op, path, v from public.adm_cmd
            where alvo = new.user_id and id > base and path <> 'l51_reset' order by id loop
    arr := string_to_array(c.path, '.');
    begin
      b4 := null; begin b4 := coalesce((d #>> arr)::numeric, 0); exception when others then b4 := null; end;
      if c.path = 'l82.cc' then
        -- Keep the fixed-point balance exact for administrative credits and debits.
        if jsonb_typeof(d->'l82') is distinct from 'object' then
          d := jsonb_set(d, '{l82}', '{}'::jsonb, true);
        end if;
        if (d #>> '{l82,ccu}') ~ '^[0-9]{1,160}$'
           and ((d #>> '{l82,ccu}')::numeric  * 0.000000000001)::double precision =
               coalesce((d #>> '{l82,cc}')::double precision, 0) then
          cur := (d #>> '{l82,ccu}')::numeric  * 0.000000000001;
        else
          cur := coalesce((d #>> '{l82,cc}')::numeric, 0);
        end if;
        cur := greatest(0, round(case when c.op='add' then cur+(c.v#>>'{}')::numeric else (c.v#>>'{}')::numeric end, 12));
        d := jsonb_set(d, '{l82,cc}', to_jsonb(cur), true);
        d := jsonb_set(d, '{l82,ccu}', to_jsonb(trunc(cur*1000000000000)::text), true);
      elsif c.op = 'add' then
        cur := coalesce((d #>> arr)::numeric, 0);
        d := jsonb_set(d, arr, to_jsonb(cur + (c.v #>> '{}')::numeric), true);
      else
        d := jsonb_set(d, arr, c.v, true);
      end if;
      af := null; begin af := coalesce((d #>> arr)::numeric, 0); exception when others then af := null; end;
      if c.path in ('money', 'bank', 'fii.principal') and b4 is not null and af is not null then dnw := dnw + (af - b4);
      elsif c.path = 'loan' and b4 is not null and af is not null then dnw := dnw - (af - b4);
      else stale := true; end if;
    exception when others then null; end;
    mx := greatest(mx, c.id);
    update public.adm_cmd set srv_at = coalesce(srv_at, now()) where id = c.id;
  end loop;
  if mx = base and had and (d->>'l53a')::bigint = mx then return new; end if;
  d := jsonb_set(d, '{l53a}', to_jsonb(mx));
  new.data := d::text;
  begin
    new.money := coalesce((d->>'money')::double precision, new.money);
    new.lv := coalesce(floor((d->>'lv')::numeric)::integer, new.lv);
    new.day := coalesce(floor((d->>'day')::numeric)::integer, new.day);
  exception when others then null; end;
  begin
    st := coalesce(new.stats, '{}'::jsonb);
    if jsonb_typeof(st) = 'object' then
      if st ? 'nw' and dnw <> 0 then st := jsonb_set(st, '{nw}', to_jsonb(round(coalesce((st->>'nw')::numeric, 0) + dnw))); end if;
      if stale then st := jsonb_set(st, '{nwx}', 'true'::jsonb); end if;
      new.stats := st;
    end if;
  exception when others then null; end;
  return new;
end $function$
;

