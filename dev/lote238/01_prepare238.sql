-- Lote 238: preparação. Não altera saldos. Não liga o mínimo de versão.
-- Aplicar só depois da revisão do dono. L231 permanece em enforce.
-- Ordem: 01 prepare → 02 jobs/upkeep → 03 renda verificada → 04 activate → teste → reembolso → publicar → 06 version gate.

create table if not exists crims_economy.l238_config(
 id integer primary key check(id=1),
 enabled boolean not null default false,
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l238_config(id,enabled) values(1,false)
 on conflict (id) do nothing;

-- Tetos horários/diários. Créditos só pelo livro (permit L232).
create table if not exists crims_economy.l238_caps(
 k text primary key,
 hourly integer,
 daily integer,
 amount numeric not null default 0,
 note text not null default ''
);
insert into crims_economy.l238_caps(k,hourly,daily,amount,note) values
 ('club_match',null,8,3500,'partidas aleatórias pagas por dia'),
 ('crime',12,40,4000,'crimes iniciais por hora/dia'),
 ('guitar',6,48,2000,'shows de violão por hora'),
 ('pac',null,12,0,'partidas de paciência por dia'),
 ('youth_cd_min',null,null,20,'minutos de espera para revenda'),
 ('p2p_fee_bps',null,null,500,'taxa P2P em pontos-base (5%)'),
 ('restart_hours',null,null,24,'intervalo mínimo entre reinícios'),
 ('refund_gean',null,null,79000,'reembolso único do Lote 238')
on conflict (k) do nothing;

create table if not exists crims_economy.l238_usage(
 user_id uuid not null,
 epoch timestamptz not null,
 k text not null,
 window_start timestamptz not null,
 n integer not null default 0 check(n>=0),
 primary key(user_id,epoch,k)
);

create table if not exists crims_economy.l238_once(
 user_id uuid not null,
 epoch timestamptz not null,
 kind text not null,
 k text not null,
 paid numeric not null default 0,
 at timestamptz not null default clock_timestamp(),
 primary key(user_id,epoch,kind,k)
);

create table if not exists crims_economy.l238_pac(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 bet numeric not null,
 paid numeric not null default 0,
 pass integer not null default 1,
 started_at timestamptz not null,
 done_at timestamptz,
 cards integer,
 payout numeric not null default 0,
 primary key(user_id,epoch)
);

create table if not exists crims_economy.l238_youth(
 id uuid primary key,
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 name text not null,
 cost numeric not null check(cost>0),
 bought_at timestamptz not null,
 sold_at timestamptz,
 sale numeric
);
create index if not exists l238_youth_owner on crims_economy.l238_youth(user_id,epoch,slot) where sold_at is null;

create table if not exists crims_economy.l238_restart(
 user_id uuid primary key,
 last_at timestamptz not null,
 n integer not null default 1 check(n>=1)
);

create table if not exists crims_economy.l238_refund(
 k text primary key,
 user_id uuid not null,
 amount numeric not null,
 at timestamptz not null default clock_timestamp(),
 note text not null
);

create table if not exists crims_economy.l238_luxury(
 k text primary key,
 label text not null,
 price numeric not null check(price>0)
);
insert into crims_economy.l238_luxury(k,label,price) values
 ('iate','Iate particular',5000000),
 ('cobertura','Cobertura na orla',8000000),
 ('jato','Jato executivo',15000000)
on conflict (k) do nothing;

do $$
declare t text;
begin
 foreach t in array array['l238_config','l238_caps','l238_usage','l238_once','l238_pac','l238_youth','l238_restart','l238_refund','l238_luxury'] loop
  execute format('alter table crims_economy.%I enable row level security',t);
  execute format('revoke all on crims_economy.%I from public,anon,authenticated',t);
 end loop;
end $$;

create or replace function crims_economy.l238_cap(p_k text)
returns crims_economy.l238_caps language sql stable set search_path='' as $$
 select * from crims_economy.l238_caps where k=p_k
$$;

create or replace function crims_economy.l238_take(u uuid,e timestamptz,p_k text,p_hourly boolean)
returns void language plpgsql set search_path='' as $$
declare cap crims_economy.l238_caps%rowtype; rec crims_economy.l238_usage%rowtype; n timestamptz:=clock_timestamp(); lim integer; win interval;
begin
 select * into cap from crims_economy.l238_caps where k=p_k;
 if cap.k is null then raise exception 'CD3_L238_CAP'; end if;
 lim:=case when p_hourly then cap.hourly else cap.daily end;
 if lim is null then return; end if;
 win:=case when p_hourly then interval '1 hour' else interval '1 day' end;
 insert into crims_economy.l238_usage(user_id,epoch,k,window_start,n)
  values(u,e,p_k||case when p_hourly then ':h' else ':d' end,n,0)
  on conflict (user_id,epoch,k) do nothing;
 select * into rec from crims_economy.l238_usage
  where user_id=u and epoch=e and k=p_k||case when p_hourly then ':h' else ':d' end for update;
 if n>=rec.window_start+win then
  update crims_economy.l238_usage set window_start=n,n=1
   where user_id=u and epoch=e and k=rec.k;
  return;
 end if;
 if rec.n>=lim then raise exception 'CD3_L238_CAP'; end if;
 update crims_economy.l238_usage set n=n+1
  where user_id=u and epoch=e and k=rec.k;
end $$;

create or replace function crims_economy.l238_tesouro(delta numeric)
returns void language plpgsql set search_path='' as $$
begin
 if delta is null or delta=0 then return; end if;
 update public.gov set tesouro=coalesce(tesouro,0)+delta, updated_at=now() where id=1;
end $$;

create or replace function crims_economy.l238_upkeep_rate(lv integer)
returns numeric language sql immutable set search_path='' as $$
 select least(0.25, 0.10 + 0.0166666667*greatest(0,coalesce(lv,1)-1))
$$;

revoke execute on function crims_economy.l238_cap(text),crims_economy.l238_take(uuid,timestamptz,text,boolean),
 crims_economy.l238_tesouro(numeric),crims_economy.l238_upkeep_rate(integer)
 from public,anon,authenticated;
