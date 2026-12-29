-- Lote 240: volta pelo servidor o que o L238/L239 pausou. Flag desligada até 03.
-- Tetos: empréstimo R$ 500.000, juros 2%, 3 empréstimos abertos, espera de 10 min.
-- Renda nova do L240: R$ 400.000 por dia, por usuário, slot e época. Aluguel L239 continua no teto próprio de R$ 1.000.000.

create table if not exists crims_economy.l240_config(
 id integer primary key check(id=1),
 enabled boolean not null default false,
 mint_cap numeric not null default 400000,
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l240_config(id,enabled) values(1,false) on conflict (id) do nothing;

create table if not exists crims_economy.l240_loan(
 id uuid primary key default gen_random_uuid(),
 lender uuid not null,
 lender_slot smallint not null,
 borrower uuid not null,
 borrower_slot smallint not null,
 epoch timestamptz not null,
 principal numeric not null,
 due numeric not null,
 opened_at timestamptz not null default clock_timestamp(),
 paid_at timestamptz
);
create index if not exists l240_loan_open on crims_economy.l240_loan(lender,borrower) where paid_at is null;

create table if not exists crims_economy.l240_assoc(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 day date not null,
 donated numeric not null default 0,
 primary key(user_id,epoch,slot,day)
);

create table if not exists crims_economy.l240_bank(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 cash numeric not null default 0,
 agencies integer not null default 1,
 founded_at timestamptz not null default clock_timestamp(),
 yield_day date,
 primary key(user_id,epoch,slot)
);

create table if not exists crims_economy.l240_office(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 lv integer not null default 1,
 exam_ok boolean not null default false,
 day_paid date,
 primary key(user_id,epoch,slot)
);

create table if not exists crims_economy.l240_entry(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 kind text not null,
 paid numeric not null,
 returned numeric not null default 0,
 open boolean not null default true,
 primary key(user_id,epoch,slot,kind)
);

create table if not exists crims_economy.l240_item(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 kind text not null,
 k text not null,
 paid numeric not null,
 sold_at timestamptz,
 primary key(user_id,epoch,slot,kind,k)
);

create table if not exists crims_economy.l240_mint_day(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 day date not null,
 paid numeric not null default 0,
 primary key(user_id,epoch,slot,day)
);

create table if not exists crims_economy.l240_usage(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 k text not null,
 at timestamptz not null default clock_timestamp(),
 primary key(user_id,epoch,slot,k)
);

alter table crims_economy.l240_loan enable row level security;
alter table crims_economy.l240_assoc enable row level security;
alter table crims_economy.l240_bank enable row level security;
alter table crims_economy.l240_office enable row level security;
alter table crims_economy.l240_entry enable row level security;
alter table crims_economy.l240_item enable row level security;
alter table crims_economy.l240_mint_day enable row level security;
alter table crims_economy.l240_usage enable row level security;
revoke all on crims_economy.l240_config, crims_economy.l240_loan, crims_economy.l240_assoc,
 crims_economy.l240_bank, crims_economy.l240_office, crims_economy.l240_entry,
 crims_economy.l240_item, crims_economy.l240_mint_day, crims_economy.l240_usage
 from public,anon,authenticated;

create or replace function crims_economy.l240_on()
returns boolean language sql stable set search_path='' as $$
 select coalesce((select enabled from crims_economy.l240_config where id=1),false)
$$;

-- Conservação abaixo de 70% paga aluguel proporcional. Não zera em silêncio.
create or replace function crims_economy.l239_accrue(p_user uuid,p_epoch timestamptz,p_slot smallint,p_now timestamptz)
returns numeric language plpgsql set search_path='' as $$
declare
 v_row crims_economy.l239_prop%rowtype;
 v_cat crims_economy.l239_catalog%rowtype;
 v_hours numeric;
 v_rent numeric;
 v_vac numeric;
 v_net numeric:=0;
 v_day date:=(p_now at time zone 'utc')::date;
 v_paid numeric;
 v_room numeric;
 v_cond int;
 v_cap numeric:=crims_economy.l239_cap();
begin
 for v_row in select * from crims_economy.l239_prop where user_id=p_user and epoch=p_epoch and slot=p_slot and sold_at is null for update
 loop
  select * into v_cat from crims_economy.l239_catalog where k=v_row.k;
  v_hours:=least(24, greatest(0, extract(epoch from (p_now-v_row.claimed_at))/3600));
  v_cond:=greatest(20, v_row.cond - floor(v_hours)::int);
  v_rent:=round(v_cat.rent_hour * v_hours * v_cond / 100.0, 2);
  if v_cond<70 then
   v_vac:=round(v_row.paid * 0.0002 * (v_hours/24), 2);
  else
   v_vac:=0;
  end if;
  v_net:=v_net + greatest(0, v_rent - v_vac);
  update crims_economy.l239_prop set claimed_at=p_now, cond=v_cond
   where user_id=p_user and epoch=p_epoch and slot=p_slot and id=v_row.id;
 end loop;
 select paid into v_paid from crims_economy.l239_rent_day where user_id=p_user and epoch=p_epoch and slot=p_slot and day=v_day;
 v_paid:=coalesce(v_paid,0);
 v_room:=greatest(0, v_cap-v_paid);
 if v_net>v_room then v_net:=v_room; end if;
 if v_net>0 then
  insert into crims_economy.l239_rent_day(user_id,epoch,slot,day,paid) values(p_user,p_epoch,p_slot,v_day,v_net)
   on conflict(user_id,epoch,slot,day) do update set paid=crims_economy.l239_rent_day.paid+excluded.paid;
 end if;
 return v_net;
end $$;

revoke execute on function crims_economy.l240_on(), crims_economy.l239_accrue(uuid,timestamptz,smallint,timestamptz) from public,anon,authenticated;
