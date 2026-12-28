-- Additive, private ledger. No existing balance or payment changes on install.
create table crims_economy.l232_config (
 id integer primary key check(id=1), enabled boolean not null default false,
 league_since timestamptz not null, created_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l232_config(id,league_since)
select 1,changed_at from crims_economy.l231_config where id=1;
create table crims_economy.l232_permits(
 user_id uuid not null, slot smallint not null, xid bigint not null, revision timestamptz not null,
 expected_data jsonb not null, primary key(user_id,slot,xid)
);
create table crims_economy.l232_receipts(
 user_id uuid not null, slot smallint not null, request_id uuid not null, action text not null,
 at timestamptz not null default clock_timestamp(), args jsonb not null,
 before_state jsonb not null, after_state jsonb not null,
 outcome jsonb not null, revision timestamptz not null,
 primary key(user_id,request_id)
);
create index l232_receipts_user_at on crims_economy.l232_receipts(user_id,slot,at desc);
create table crims_economy.l232_cdb(
 id uuid primary key, user_id uuid not null, slot smallint not null,
 principal numeric not null check(principal>=100), term integer not null check(term in(3,7,14,30,60)),
 rate numeric not null check(rate>0), started_at timestamptz not null, due_at timestamptz not null,
 redeemed_at timestamptz, payout numeric
);
create index l232_cdb_owner on crims_economy.l232_cdb(user_id,slot,due_at) where redeemed_at is null;
create table crims_economy.l232_fii(
 id uuid primary key, user_id uuid not null, slot smallint not null, principal numeric not null check(principal>=0),
 started_at timestamptz not null, paid_periods integer not null default 0 check(paid_periods>=0)
);
create index l232_fii_owner on crims_economy.l232_fii(user_id,slot,started_at) where principal>0;
create table crims_economy.l232_lot_round(
 round_id bigint primary key, prize_cc bigint not null check(prize_cc between 200000 and 1000000),
 result integer check(result between 1 and 2000), drawn_at timestamptz
);
create table crims_economy.l232_lot_ticket(
 user_id uuid not null, slot smallint not null, round_id bigint not null references crims_economy.l232_lot_round,
 number integer not null check(number between 1 and 2000), bought_at timestamptz not null,
 claimed_at timestamptz, primary key(user_id,round_id,number)
);
create index l232_lot_pending on crims_economy.l232_lot_ticket(user_id,slot,round_id) where claimed_at is null;
create table crims_economy.l232_league_claim(
 prize_id bigint primary key, user_id uuid not null,slot smallint not null,
 amount bigint not null check(amount between 0 and 500000), claimed_at timestamptz not null default clock_timestamp()
);
create table crims_economy.l232_stock(
 user_id uuid not null, slot smallint not null, k text not null, qty integer not null check(qty>=0),
 primary key(user_id,slot,k)
);
do $$
declare t text;
begin
 foreach t in array array['l232_config','l232_permits','l232_receipts','l232_cdb','l232_fii','l232_lot_round','l232_lot_ticket','l232_league_claim','l232_stock'] loop
 execute format('alter table crims_economy.%I enable row level security',t);
 execute format('revoke all on crims_economy.%I from public,anon,authenticated',t);
 end loop;
end $$;
-- Fixed point, cents on changed cash accounts; do not mutate historical values without an action.
create function crims_economy.l232_amount(v numeric,minval numeric,maxval numeric)
returns numeric language plpgsql immutable set search_path='' as $$
begin
 if v is null or v::text in('NaN','Infinity','-Infinity') or v<minval or v>maxval or v<>trunc(v,2) then
  raise exception 'CD3_L232_AMOUNT' using errcode='22023'; end if;
 return v;
end $$;
create function crims_economy.l232_cash(d jsonb,k text,delta numeric)
returns jsonb language plpgsql immutable set search_path='' as $$
declare v numeric; n numeric;
begin
 if k not in ('money','bank') then raise exception 'CD3_L232_ACCOUNT'; end if;
 if delta=0 then return d; end if;
 v:=crims_economy.safe_num(d->>k);
 if v is null or v<0 then raise exception 'CD3_L232_INVALID_SAVE'; end if;
 n:=trunc(v,2)+delta;
 if n<0 then raise exception 'CD3_L232_FUNDS' using errcode='22023'; end if;
 perform crims_economy.l232_amount(n,0,90071992547409.91);
 if round(n::double precision::numeric,2)<>n then raise exception 'CD3_L232_PRECISION'; end if;
 return jsonb_set(d,array[k],to_jsonb(n),true);
end $$;
create function crims_economy.l232_cc(d jsonb,units_delta numeric)
returns jsonb language plpgsql immutable set search_path='' as $$
declare n numeric; g jsonb;
begin
 if units_delta=0 then return d;end if;
 n:=(crims_economy.l231_vector(d::text)->>'ccu')::numeric+units_delta;
 if n is null or n<0 or n<>trunc(n) or length(trunc(n)::text)>160 then raise exception 'CD3_L232_CCOIN';end if;
 g:=coalesce(d->'l82','{}'::jsonb);
 if jsonb_typeof(g)<>'object' then g:='{}';end if;
 g:=g||jsonb_build_object('ccu',trunc(n)::text,'cc',n*0.000000000001);
 return jsonb_set(d,'{l82}',g,true);
end $$;
create function crims_economy.l232_random(n integer)
returns integer language plpgsql volatile set search_path='' as $$
declare x bigint; lim bigint;
begin
 if n<1 or n>1000000 then raise exception 'CD3_L232_RANDOM';end if;
 lim:=4294967296-(4294967296%n);
 loop
  x:=('x'||substr(replace(gen_random_uuid()::text,'-',''),1,8))::bit(32)::bigint;
  if x<lim then return (x%n)::int;end if;
 end loop;
end $$;
create function crims_economy.l232_rate(t integer)
returns numeric language sql immutable set search_path='' as $$
 select case t when 3 then 0.0008 when 7 then 0.0010 when 14 then 0.0012 when 30 then 0.0015 when 60 then 0.0018 else null end
$$;
create function crims_economy.l232_periods(t timestamptz,n timestamptz)
returns integer language sql immutable set search_path='' as $$
 select greatest(0,floor(extract(epoch from(n-t))/1200))::integer
$$;
create function crims_economy.l232_round_id(t timestamptz)
returns bigint language sql immutable set search_path='' as $$select floor(extract(epoch from t)/12000)::bigint$$;
create function crims_economy.l232_reset_at(u uuid)
returns timestamptz language sql stable set search_path='' as $$
 select coalesce(max(at),'-infinity'::timestamptz) from public.adm_cmd where alvo=u and path='l51_reset'
$$;
revoke execute on function crims_economy.l232_amount(numeric,numeric,numeric),crims_economy.l232_cash(jsonb,text,numeric),crims_economy.l232_cc(jsonb,numeric),crims_economy.l232_random(integer),crims_economy.l232_rate(integer),crims_economy.l232_periods(timestamptz,timestamptz),crims_economy.l232_round_id(timestamptz),crims_economy.l232_reset_at(uuid) from public,anon,authenticated;
