-- Independent, additive session tracking; no existing tables, triggers, roles or scheduled jobs modified.
create table if not exists crims_economy.l231_visits (
 id bigint generated always as identity primary key, user_id uuid not null, auth_session uuid not null,
 visit uuid not null, entered_at timestamptz not null, last_seen timestamptz not null,
 exited_at timestamptz, exit_kind text check(exit_kind in ('explicit','timeout')),
 unique(user_id,auth_session,visit)
);
create index if not exists l231_visits_entered on crims_economy.l231_visits(entered_at desc);
create index if not exists l231_visits_open on crims_economy.l231_visits(last_seen) where exited_at is null;
alter table crims_economy.l231_visits enable row level security;
revoke all on crims_economy.l231_visits from public,anon,authenticated;
create or replace function crims_economy.l231_close_stale()
returns void language sql security definer set search_path='' as $$
 update crims_economy.l231_visits set exited_at=last_seen+interval '120 seconds',exit_kind='timeout'
 where exited_at is null and last_seen<clock_timestamp()-interval '120 seconds'
$$;
create or replace function public.l231_activity_ping(p_visit uuid,p_action text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); sid uuid; t timestamptz:=clock_timestamp(); v crims_economy.l231_visits%rowtype;
begin
 if u is null or p_visit is null or p_action not in ('heartbeat','leave') then raise exception 'Invalid activity request' using errcode='42501'; end if;
 begin sid:=(auth.jwt()->>'session_id')::uuid; exception when others then sid:=null; end;
 if sid is null then raise exception 'Authenticated session required' using errcode='42501'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l231-activity:'||u::text,0));
 update crims_economy.l231_visits set exited_at=last_seen+interval '120 seconds',exit_kind='timeout'
  where user_id=u and exited_at is null and last_seen<t-interval '120 seconds';
 select * into v from crims_economy.l231_visits where user_id=u and auth_session=sid and visit=p_visit;
 if p_action='leave' then
  update crims_economy.l231_visits set exited_at=t,last_seen=t,exit_kind='explicit' where id=v.id and exited_at is null;
  return jsonb_build_object('closed',true);
 end if;
 if v.id is not null and v.exited_at is not null then return jsonb_build_object('renew',true); end if;
 if v.id is null then
  if (select count(*) from crims_economy.l231_visits where user_id=u and entered_at>t-interval '1 minute')>=12 then return jsonb_build_object('rate_limited',true); end if;
  insert into crims_economy.l231_visits(user_id,auth_session,visit,entered_at,last_seen) values(u,sid,p_visit,t,t);
 else
  update crims_economy.l231_visits set last_seen=t where id=v.id and last_seen<t-interval '10 seconds';
 end if;
 return jsonb_build_object('ok',true);
end $$;
create or replace function public.l231_admin_activity(p_days integer default 7,p_limit integer default 200)
returns jsonb language plpgsql security definer set search_path='' as $$
declare since timestamptz:=clock_timestamp()-make_interval(days=>greatest(1,least(90,coalesce(p_days,7)))); out jsonb;
begin
 if not public.is_adm() then raise exception 'Acesso administrativo obrigatório' using errcode='42501'; end if;
 perform crims_economy.l231_close_stale();
 select jsonb_build_object(
 'active_players',(select count(distinct user_id) from crims_economy.l231_visits where exited_at is null),
 'players',(select count(distinct user_id) from crims_economy.l231_visits where entered_at>=since),
 'visits',(select count(*) from crims_economy.l231_visits where entered_at>=since),
 'rows',coalesce((select jsonb_agg(to_jsonb(q) order by q.entered_at desc) from
  (select coalesce(p.nick,'Jogador sem apelido') nick,v.entered_at,v.last_seen,v.exited_at,v.exit_kind,
    greatest(0,floor(extract(epoch from (coalesce(v.exited_at,clock_timestamp())-v.entered_at))))::bigint duration_seconds
   from crims_economy.l231_visits v left join public.profiles p on p.user_id=v.user_id
   where v.entered_at>=since order by v.entered_at desc limit greatest(1,least(500,coalesce(p_limit,200)))) q),'[]'::jsonb)) into out;
 return out;
end $$;

revoke execute on function crims_economy.l231_close_stale() from public,anon,authenticated;
revoke execute on function public.l231_activity_ping(uuid,text),public.l231_admin_activity(integer,integer) from public,anon;
grant execute on function public.l231_activity_ping(uuid,text),public.l231_admin_activity(integer,integer) to authenticated;
