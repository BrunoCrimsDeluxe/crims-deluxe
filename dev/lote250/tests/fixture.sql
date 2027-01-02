-- Local synthetic database; no real accounts or saves.
create role anon; create role authenticated; create role service_role;
create schema auth; create schema crims_economy; create schema cron;
create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
grant usage on schema auth to authenticated;
create table public.adm(user_id uuid primary key);
create function public.is_adm() returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.adm where user_id=auth.uid())$$;
create table public.ranking(user_id uuid primary key,nick text);
create table public.adm_cmd(alvo uuid,at timestamptz);
create table public.saves(user_id uuid,slot smallint,data text,lv int,stats jsonb);
create table public.saves_audit_log(id bigint,user_id uuid,slot smallint,at timestamptz,old_lv int,new_lv int,old_pres numeric,new_pres numeric);
create table crims_economy.ledger224_batches(id bigint primary key,user_id uuid,slot smallint,at timestamptz,revision timestamptz,action text,before_state jsonb,after_state jsonb);
create table crims_economy.l243_proof(batch_id bigint primary key,coverage text);
create table cron.job(jobid bigint generated always as identity,jobname text unique,schedule text,command text);
create function cron.schedule(text,text,text) returns bigint language sql as $$insert into cron.job(jobname,schedule,command) values($1,$2,$3) on conflict(jobname) do update set schedule=excluded.schedule,command=excluded.command returning jobid$$;
create function cron.unschedule(bigint) returns boolean language sql as $$delete from cron.job where jobid=$1 returning true$$;
