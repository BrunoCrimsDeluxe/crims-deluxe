-- CRIMS SENTINEL / Lote 250. Additive only. No save/ledger/auth writes.
-- Install only after approval, then separately enable250.sql.
begin;
set local lock_timeout = '3s';
create schema sentinel250;
revoke all on schema sentinel250 from public, anon, authenticated, service_role;

create table public.sentinel250_alerts (
 id bigint generated always as identity primary key,
 user_id uuid not null, slot smallint not null,
 period_start timestamptz not null, period_end timestamptz not null,
 kind text not null check(kind in ('critical','weekly_money','weekly_ccoin','weekly_progress','weekly_assets','duplicate_property')),
 severity text not null check(severity in ('review','high')),
 evidence jsonb not null,
 created_at timestamptz not null default clock_timestamp(),
 status text not null default 'pending' check(status in ('pending','investigating','dismissed','block_requested')),
 unique(user_id,slot,period_start,kind),
 check(period_end > period_start)
);
create index sentinel250_alert_status_idx on public.sentinel250_alerts(status,created_at desc);
alter table public.sentinel250_alerts enable row level security;
revoke all on public.sentinel250_alerts from public, anon, authenticated, service_role;
grant select on public.sentinel250_alerts to authenticated;
create policy sentinel250_alert_admin on public.sentinel250_alerts for select to authenticated using ((select public.is_adm()));

create table public.sentinel250_decisions (
 id bigint generated always as identity primary key,
 alert_id bigint not null references public.sentinel250_alerts(id),
 admin_id uuid not null, decision text not null,
 reason text not null, at timestamptz not null default clock_timestamp()
);
create index sentinel250_decision_alert_idx on public.sentinel250_decisions(alert_id);
alter table public.sentinel250_decisions enable row level security;
revoke all on public.sentinel250_decisions from public, anon, authenticated, service_role;
grant select on public.sentinel250_decisions to authenticated;
create policy sentinel250_decision_admin on public.sentinel250_decisions for select to authenticated using ((select public.is_adm()));

create table public.sentinel250_runs (
 kind text not null check(kind in ('hourly','weekly')),
 period_start timestamptz not null, period_end timestamptz not null,
 finished_at timestamptz not null default clock_timestamp(),
 new_alerts integer not null,
 primary key(kind,period_start)
);
alter table public.sentinel250_runs enable row level security;
revoke all on public.sentinel250_runs from public, anon, authenticated, service_role;
grant select on public.sentinel250_runs to authenticated;
create policy sentinel250_run_admin on public.sentinel250_runs for select to authenticated using ((select public.is_adm()));

create table sentinel250.snapshots (
 user_id uuid not null, slot smallint not null, period_start timestamptz not null,
 captured_at timestamptz not null, lv integer, pres numeric, power numeric,
 clubs int, properties int, duplicate_properties int,
 primary key(user_id,slot,period_start)
);
alter table sentinel250.snapshots enable row level security;
revoke all on sentinel250.snapshots from public, anon, authenticated, service_role;

-- Safe decoder: invalid/oversized values become NULL, never fail the save or job.
create function sentinel250.num(j jsonb) returns numeric
language sql immutable set search_path = '' as $$
 select case when jsonb_typeof(j) in ('number','string')
 and length(j#>>'{}')<=64
 and (j#>>'{}') ~ '^[+-]?[0-9]+(\.[0-9]+)?$' then (j#>>'{}')::numeric end
$$;
create function sentinel250.document(t text) returns jsonb
language plpgsql immutable set search_path = '' as $$
begin
 return t::jsonb;
exception when invalid_text_representation or numeric_value_out_of_range then return null;
end $$;
create function sentinel250.arrayval(j jsonb) returns jsonb language sql immutable set search_path='' as $$
 select case when jsonb_typeof(j)='array' then j else '[]'::jsonb end
$$;
create function sentinel250.liquid(j jsonb) returns numeric language sql immutable set search_path='' as $$
 select sentinel250.num(j->'money')+sentinel250.num(j->'bank')
 +sentinel250.num(j->'cdb')+sentinel250.num(j->'fii')-sentinel250.num(j->'loan')
$$;
revoke execute on all functions in schema sentinel250 from public, anon, authenticated, service_role;

-- Fixed, closed windows. Ledger proof excludes admin_verified/server_calculated batches.
-- "Unproven" = no specific linked proof, NOT fraud. No volume-only accusation.
create function sentinel250.scan(p_kind text,p_start timestamptz,p_end timestamptz)
returns integer language plpgsql set search_path='' as $$
declare v_added integer:=0; n integer;
begin
 if p_kind is null or p_kind not in ('hourly','weekly') or p_start is null or p_end is null
  or p_end>now() or p_end-p_start<>(case when p_kind='hourly' then interval '1 hour' else interval '7 days' end)
 then raise exception 'Janela invalida'; end if;
 if not pg_try_advisory_xact_lock(250250) then return 0; end if;
 if exists(select 1 from public.sentinel250_runs where kind=p_kind and period_start=p_start) then return 0;end if;

 -- Read only in legacy tables. Rate limits/thresholds are triage, not gameplay limits.
 with events as (
  select b.id,b.user_id,b.slot,b.at,b.action,
   sentinel250.liquid(b.before_state) old_cash,sentinel250.liquid(b.after_state) new_cash,
   sentinel250.num(b.before_state->'ccoin') old_cc,sentinel250.num(b.after_state->'ccoin') new_cc,
   coalesce(p.coverage in ('admin_verified','server_calculated'),false) verified
  from crims_economy.ledger224_batches b left join crims_economy.l243_proof p on p.batch_id=b.id
  where b.at>=p_start and b.at<p_end and b.before_state is not null and b.after_state is not null
 ), grouped as (
  select user_id,slot,count(*) total,count(*) filter(where not verified) unproven,
   count(*) filter(where verified) proven,
   coalesce(sum(new_cash-old_cash) filter(where not verified),0) money_net,
   coalesce(sum(new_cc-old_cc) filter(where not verified),0) cc_net,
   (array_agg(old_cash order by at,id) filter(where old_cash is not null))[1] start_cash,
   (array_agg(old_cc order by at,id) filter(where old_cc is not null))[1] start_cc,
   max(new_cash-old_cash) filter(where not verified) max_cash,
   max(new_cc-old_cc) filter(where not verified) max_cc,
   min(id) first_batch,max(id) last_batch
  from events group by user_id,slot
 ), audit as (
  select a.user_id,a.slot,count(*) audit_count,max(a.new_lv-a.old_lv) lv_jump,
    max(a.new_pres-a.old_pres) pres_jump,min(a.id) first_audit,max(a.id) last_audit
  from public.saves_audit_log a
  where a.at>=p_start and a.at<p_end
  group by a.user_id,a.slot
 ), candidates as (
  select coalesce(g.user_id,a.user_id) user_id,coalesce(g.slot,a.slot) slot,
   g.total,g.unproven,g.proven,g.money_net,g.cc_net,g.start_cash,g.start_cc,g.max_cash,g.max_cc,g.first_batch,g.last_batch,a.audit_count,a.lv_jump,a.pres_jump,a.first_audit,a.last_audit
  from grouped g full join audit a using(user_id,slot)
 ), flagged as (
  select c.*,k.kind,k.severity
  from candidates c cross join lateral (values
   ('critical','high',p_kind='hourly' and (
    coalesce(c.max_cash>greatest(10000000,coalesce(c.start_cash,0)*2),false)
    or coalesce(c.max_cc>greatest(1000,coalesce(c.start_cc,0)*2),false)
    or coalesce(c.audit_count,0)>0)),
   ('weekly_money','review',p_kind='weekly' and coalesce(c.money_net>greatest(10000000,coalesce(c.start_cash,0)*0.75),false)),
   ('weekly_ccoin','review',p_kind='weekly' and coalesce(c.cc_net>greatest(1000,coalesce(c.start_cc,0)*0.75),false))
  ) k(kind,severity,flag) where k.flag
 )
 insert into public.sentinel250_alerts(user_id,slot,period_start,period_end,kind,severity,evidence)
 select f.user_id,f.slot,p_start,p_end,f.kind,f.severity,jsonb_build_object(
  'nick',(select r.nick from public.ranking r where r.user_id=f.user_id),
  'batches',f.total,'unproven_batches',f.unproven,'proven_batches',f.proven,
  'unproven_liquid_net',f.money_net::text,'unproven_ccoin_net',f.cc_net::text,
  'start_liquid',f.start_cash::text,'start_ccoin',f.start_cc::text,
  'max_liquid_jump',f.max_cash::text,'max_ccoin_jump',f.max_cc::text,
  'first_batch',f.first_batch::text,'last_batch',f.last_batch::text,
  'audit_count',f.audit_count,'lv_jump',f.lv_jump,'pres_jump',f.pres_jump,
  'first_audit',f.first_audit::text,'last_audit',f.last_audit::text,
  'admin_commands',(select count(*) from public.adm_cmd c where c.alvo=f.user_id and c.at>=p_start and c.at<p_end),
  'note','Sinal de triagem; pode resultar de jogo legitimo, venda, premio, transferencias, ajustes ou diferencas de registro.')
 from flagged f on conflict(user_id,slot,period_start,kind) do nothing;
 get diagnostics n=row_count; v_added:=v_added+n;
 if p_kind='weekly' then
  -- Baseline from sync data only. No retroactive reconstruction of assets.
  insert into sentinel250.snapshots(user_id,slot,period_start,captured_at,lv,pres,power,clubs,properties,duplicate_properties)
  select s.user_id,s.slot,p_start,clock_timestamp(),s.lv,
    sentinel250.num(s.stats->'pres'),sentinel250.num(s.stats->'pw'),
    jsonb_array_length(sentinel250.arrayval(d.doc->'oc')),
    jsonb_array_length(sentinel250.arrayval(d.doc#>'{imv,owned}')),
    (select coalesce(sum(q.n-1),0)::int from
      (select count(*) n from jsonb_array_elements(sentinel250.arrayval(d.doc#>'{imv,owned}')) a(item)
       where jsonb_typeof(item->'id') in ('string','number') group by item->>'id' having count(*)>1) q)
  from public.saves s cross join lateral (select sentinel250.document(s.data) doc) d
  where d.doc is not null
  on conflict(user_id,slot,period_start) do nothing;

  insert into public.sentinel250_alerts(user_id,slot,period_start,period_end,kind,severity,evidence)
  select cur.user_id,cur.slot,p_start,p_end,k.kind,k.severity,jsonb_build_object(
   'nick',(select r.nick from public.ranking r where r.user_id=cur.user_id),
   'snapshot_at',cur.captured_at,'baseline_at',prev.captured_at,
   'lv_before',prev.lv,'lv_after',cur.lv,'prestige_before',prev.pres::text,'prestige_after',cur.pres::text,
   'power_before',prev.power::text,'power_after',cur.power::text,'clubs_before',prev.clubs,'clubs_after',cur.clubs,
   'properties_before',prev.properties,'properties_after',cur.properties,'duplicate_property_ids',cur.duplicate_properties,
   'admin_commands',(select count(*) from public.adm_cmd c where c.alvo=cur.user_id and c.at>=p_start and c.at<p_end),
   'note','Comparacao de saves sincronizados; nao comprova duplicacao ou fraude. Primeira leitura cria referencia.')
  from sentinel250.snapshots cur
  left join sentinel250.snapshots prev on prev.user_id=cur.user_id and prev.slot=cur.slot and prev.period_start=p_start-interval '7 days'
  cross join lateral (values
   ('weekly_progress','review',coalesce(cur.lv-prev.lv>30 or cur.pres-prev.pres>3 or cur.power-prev.power>greatest(100000,prev.power),false)),
   ('weekly_assets','review',coalesce(cur.clubs-prev.clubs>greatest(10,prev.clubs) or cur.properties-prev.properties>greatest(10,prev.properties),false)),
   ('duplicate_property','high',cur.duplicate_properties>0)
  ) k(kind,severity,flag)
  where cur.period_start=p_start and k.flag
  on conflict(user_id,slot,period_start,kind) do nothing;
  get diagnostics n=row_count; v_added:=v_added+n;
 end if;
 insert into public.sentinel250_runs(kind,period_start,period_end,new_alerts) values(p_kind,p_start,p_end,v_added);
 return v_added;
end $$;

-- One bounded job. Last completed hour plus last completed week (Brasilia).
-- Catch up last 24 hourly windows if there was a temporary interruption.
create function sentinel250.tick() returns void language plpgsql set search_path='' as $$
declare h timestamptz; w timestamptz; i integer;
begin
 h:=date_trunc('hour',now(),'UTC');
 w:=date_trunc('week',now(),'America/Sao_Paulo');
 for i in reverse 24..1 loop
  perform sentinel250.scan('hourly',h-i*interval '1 hour',h-(i-1)*interval '1 hour');
 end loop;
 perform sentinel250.scan('weekly',w-interval '7 days',w);
end $$;

-- Admin-only decision, never a ban. The Auth administrator must perform any actual ban separately.
-- Deliberately no write to auth.users, saves, ranking, ledger, balances or game permissions.
create function public.sentinel250_decide(p_alert_id bigint,p_decision text,p_reason text,p_confirmation text)
returns boolean language plpgsql security definer set search_path='' as $$
declare a public.sentinel250_alerts%rowtype; actor uuid:=auth.uid();
begin
 if actor is null or not public.is_adm() then raise exception 'Somente administrador' using errcode='42501'; end if;
 if p_decision is null or p_decision not in ('investigating','dismissed','block_requested')
    or p_reason is null or length(trim(p_reason)) not between 5 and 1000 then raise exception 'Decisao ou justificativa invalida'; end if;
 if p_decision='block_requested' and p_confirmation is distinct from 'SOLICITAR BLOQUEIO' then raise exception 'Confirmacao explicita obrigatoria';end if;
 select * into a from public.sentinel250_alerts where id=p_alert_id for update;
 if not found or a.status not in ('pending','investigating') then raise exception 'Alerta inexistente ou ja decidido'; end if;
 if p_decision='block_requested' and exists(select 1 from public.adm where user_id=a.user_id) then raise exception 'Conta administrativa nao pode ser alvo';end if;
 insert into public.sentinel250_decisions(alert_id,admin_id,decision,reason) values(a.id,actor,p_decision,trim(p_reason));
 update public.sentinel250_alerts set status=p_decision where id=a.id;
 return true;
end $$;
revoke execute on function public.sentinel250_decide(bigint,text,text,text) from public, anon, authenticated, service_role;
grant execute on function public.sentinel250_decide(bigint,text,text,text) to authenticated;
revoke execute on all functions in schema sentinel250 from public, anon, authenticated, service_role;
commit;
