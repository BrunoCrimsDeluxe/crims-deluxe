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
        if (d #>> '{l82,ccu}') ~ '^[0-9]{1,160}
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

           and ((d #>> '{l82,ccu}')::numeric / 1000000000000)::double precision =
               coalesce((d #>> '{l82,cc}')::double precision, 0) then
          cur := (d #>> '{l82,ccu}')::numeric / 1000000000000;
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
end $function$;
-- Lote 214: private, append-only history and minimum client version.
-- The current rows are not updated. A baseline records balances as received.
create schema if not exists crims_economy;
revoke all on schema crims_economy from public, anon, authenticated;
create table if not exists crims_economy.save_financial_history (
  id bigint generated always as identity primary key,
  at timestamptz not null default clock_timestamp(),
  user_id uuid not null,
  slot smallint not null,
  action text not null check(action in ('baseline','insert','update','delete')),
  before_state jsonb,
  after_state jsonb,
  delta_brl numeric,
  delta_ccoin numeric,
  flags text[] not null default '{}'
);
alter table crims_economy.save_financial_history enable row level security;
revoke all on table crims_economy.save_financial_history from public, anon, authenticated;
revoke all on sequence crims_economy.save_financial_history_id_seq from public, anon, authenticated;
create index if not exists save_financial_history_user_time_idx on crims_economy.save_financial_history(user_id,slot,at desc);

create or replace function crims_economy.safe_num(v text)
returns numeric language plpgsql immutable security invoker set search_path='' as $$
begin
  if v is null or length(v)>180 or v !~ '^[+-]?[0-9]+([.][0-9]+)?([eE][+-]?[0-9]{1,3})?$' then return null; end if;
  return v::numeric;
exception when others then return null;
end $$;

create or replace function crims_economy.financial_state(p_data text,p_stats jsonb,p_day int,p_ver text)
returns jsonb language plpgsql immutable security invoker set search_path='' as $$
declare d jsonb; cash numeric; bank numeric; fii numeric; debt numeric; cdb numeric := 0; cc numeric; carry numeric; exact_cc numeric; malformed boolean;
begin
  d:=p_data::jsonb;
  cash:=crims_economy.safe_num(d->>'money'); bank:=crims_economy.safe_num(d->>'bank');
  fii:=coalesce(crims_economy.safe_num(d#>>'{fii,principal}'),0);
  debt:=coalesce(crims_economy.safe_num(d->>'loan'),0);
  cc:=coalesce(crims_economy.safe_num(d#>>'{l82,cc}'),0);
  carry:=coalesce(crims_economy.safe_num(d->>'l214BankCarry'),0)/100;
  if (d#>>'{l82,ccu}') ~ '^[0-9]{1,160}$' then
    exact_cc:=(d#>>'{l82,ccu}')::numeric/1000000000000;
    if exact_cc::double precision=cc::double precision then cc:=exact_cc; end if;
  end if;
  if jsonb_typeof(d->'cdb')='array' then
    select coalesce(sum(crims_economy.safe_num(j->>'principal')),0) into cdb from jsonb_array_elements(d->'cdb') j;
  end if;
  malformed:=jsonb_typeof(d) is distinct from 'object' or cash is null or bank is null;
  return jsonb_build_object('money',cash,'bank',bank,'fii',fii,'cdb',cdb,'debt',debt,'bank_carry',carry,'ccoin',cc,'financial_net',cash+bank+fii+cdb+carry-debt,'prestige',coalesce(crims_economy.safe_num(d->>'pres'),0),'day',p_day,'client_version',p_ver,'reported_nw',crims_economy.safe_num(p_stats->>'nw'),'local_treasury',crims_economy.safe_num(d#>>'{l18,pol,treas}'),'dictatorship',d#>'{l30,dit,on}','malformed',malformed);
exception when others then return jsonb_build_object('malformed',true,'day',p_day,'client_version',p_ver);
end $$;

create or replace function crims_economy.record_save()
returns trigger language plpgsql security definer set search_path='' as $$
declare b jsonb; a jsonb; d numeric; c numeric; f text[]:='{}'; uid uuid; sl smallint; v text;
begin
  if tg_op<>'INSERT' then b:=crims_economy.financial_state(old.data,old.stats,old.day,old.client_ver); end if;
  if tg_op<>'DELETE' then a:=crims_economy.financial_state(new.data,new.stats,new.day,new.client_ver); uid:=new.user_id; sl:=new.slot; v:=new.client_ver;
  else uid:=old.user_id; sl:=old.slot; v:=old.client_ver; end if;
  if tg_op='UPDATE' and b is not distinct from a then return null; end if;
  d:=crims_economy.safe_num(a->>'financial_net')-crims_economy.safe_num(b->>'financial_net');
  c:=crims_economy.safe_num(a->>'ccoin')-crims_economy.safe_num(b->>'ccoin');
  if d>1000000 and d>abs(coalesce(crims_economy.safe_num(b->>'financial_net'),0))*9 then f:=array_append(f,'financial_jump'); end if;
  if abs(c)>1000 then f:=array_append(f,'ccoin_large_change'); end if;
  if coalesce(crims_economy.safe_num(a->>'bank'),0)>9007199254740991 or coalesce(crims_economy.safe_num(a->>'money'),0)>9007199254740991 then f:=array_append(f,'legacy_brl_precision'); end if;
  if a->>'malformed'='true' then f:=array_append(f,'invalid_snapshot'); end if;
  if coalesce(crims_economy.safe_num(a->>'money'),0)<0 or coalesce(crims_economy.safe_num(a->>'bank'),0)<0 or coalesce(crims_economy.safe_num(a->>'ccoin'),0)<0 then f:=array_append(f,'negative_balance'); end if;
  insert into crims_economy.save_financial_history(user_id,slot,action,before_state,after_state,delta_brl,delta_ccoin,flags)
    values(uid,sl,lower(tg_op),b,a,d,c,f);
  return null;
end $$;
revoke all on function crims_economy.record_save() from public, anon, authenticated;
revoke all on function crims_economy.safe_num(text) from public, anon, authenticated;
revoke all on function crims_economy.financial_state(text,jsonb,int,text) from public, anon, authenticated;

-- Version guard is a security-invoker trigger: only authenticated/anon direct writes
-- are gated. Trusted server RPCs and existing administrative workflows remain intact.
create or replace function crims_economy.version_allowed(v text,marker text)
returns boolean language sql immutable security invoker set search_path='' as $$
  select case when v ~ '^v[0-9]{1,8}$' and marker ~ '^[0-9]{1,8}$'
              then substring(v from 2)::int>=214 and marker::int=substring(v from 2)::int
              else false end
$$;
create or replace function crims_economy.guard_client()
returns trigger language plpgsql security invoker set search_path='' as $$
declare d jsonb;
begin
  -- No blanket locking of existing saves or server-side admin commands.
  if current_user not in ('authenticated','anon') then return new; end if;
  begin d:=new.data::jsonb; exception when others then
    raise exception 'CD3_UPDATE_REQUIRED: atualize o jogo antes de salvar.' using errcode='22023';
  end;
  if not coalesce(crims_economy.version_allowed(new.client_ver,d->>'l214ver'),false)
     or jsonb_typeof(d) is distinct from 'object' then
     raise exception 'CD3_UPDATE_REQUIRED: versão mínima 214. Atualize a página; seu save na nuvem foi preservado.' using errcode='22023';
  end if;
  return new;
end $$;
-- The guard's helper is required by the authenticated invoker, and exposes no data.
grant usage on schema crims_economy to authenticated, anon;
revoke all on function crims_economy.version_allowed(text,text) from public;
grant execute on function crims_economy.version_allowed(text,text) to authenticated, anon;
revoke all on function crims_economy.guard_client() from public, anon, authenticated;

-- Installation is transactional. Keep prior audit/history systems.
insert into crims_economy.save_financial_history(user_id,slot,action,after_state)
select s.user_id,s.slot,'baseline',crims_economy.financial_state(s.data,s.stats,s.day,s.client_ver)
from public.saves s
where not exists(select 1 from crims_economy.save_financial_history h where h.user_id=s.user_id and h.slot=s.slot and action='baseline');

create trigger saves_00_l214_version before insert or update on public.saves for each row execute function crims_economy.guard_client();
create trigger saves_l214_financial_history after insert or update or delete on public.saves for each row execute function crims_economy.record_save();

-- deterministic assertions without writing a player save.
do $$
begin
 if crims_economy.version_allowed('v117','117') or crims_economy.version_allowed('v213','213') or not crims_economy.version_allowed('v214','214') or crims_economy.version_allowed('v214','213') or crims_economy.version_allowed('wrong','214') then
   raise exception 'L214 version guard regression';
 end if;
 if crims_economy.financial_state('{"money":10,"bank":20,"fii":{"principal":30},"cdb":[{"principal":40}],"loan":5,"l82":{"cc":1,"ccu":"1000000000000"},"l214BankCarry":"1"}','{}'::jsonb,1,'v214')->>'financial_net' <> '95.01000000000000000000' then
   if (crims_economy.financial_state('{"money":10,"bank":20,"fii":{"principal":30},"cdb":[{"principal":40}],"loan":5,"l214BankCarry":"1"}','{}'::jsonb,1,'v214')->>'financial_net')::numeric<>95.01 then raise exception 'L214 snapshot regression'; end if;
 end if;
end $$;
