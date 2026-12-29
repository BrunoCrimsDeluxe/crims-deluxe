-- Lote 241: rebalanceamento. Flag desligada até 04. Não mexe em saldo já creditado.
create table if not exists crims_economy.l241_config(
 id integer primary key check (id=1),
 enabled boolean not null default false,
 activated_at timestamptz,
 crime_cap numeric not null default 60000,
 guitar_cap numeric not null default 15000,
 rent_cap numeric not null default 500000,
 ach_cap numeric not null default 50000,
 job_shift_cap integer not null default 48,
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l241_config(id, enabled) values (1, false) on conflict (id) do nothing;

create table if not exists crims_economy.l241_rent(
 k text primary key,
 rent_hour numeric not null,
 payback_h numeric not null
);
insert into crims_economy.l241_rent(k, rent_hour, payback_h) values
 ('kit-per', round(81900/20.0,2), 20),
 ('apt-zn', round(322000/40.0,2), 40),
 ('casa-cen', round(794880/60.0,2), 60),
 ('sala-zs', round(605000/80.0,2), 80),
 ('loja-lit', round(1334000/120.0,2), 120),
 ('galp-zn', round(644000/160.0,2), 160),
 ('cob-jar', round(5103000/260.0,2), 260),
 ('mans-jar', round(13125000/400.0,2), 400)
on conflict (k) do update set rent_hour=excluded.rent_hour, payback_h=excluded.payback_h;

create table if not exists crims_economy.l241_day(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 day date not null,
 k text not null,
 hits numeric not null default 0,
 primary key (user_id, epoch, slot, day, k)
);

create or replace function crims_economy.l241_on()
returns boolean language sql stable set search_path='' as $$
 select coalesce((select enabled from crims_economy.l241_config where id=1), false)
$$;

create or replace function crims_economy.l241_cut()
returns timestamptz language sql stable set search_path='' as $$
 select coalesce((select activated_at from crims_economy.l241_config where id=1), clock_timestamp())
$$;

create or replace function crims_economy.l241_pres_mul(p_user uuid, p_slot smallint)
returns numeric language sql stable set search_path='' as $$
 select 1 + 0.25 * coalesce((select pres from crims_economy.l236_progress where user_id=p_user and slot=p_slot), 0)
$$;

revoke all on crims_economy.l241_config, crims_economy.l241_rent, crims_economy.l241_day from public, anon, authenticated;
revoke execute on function crims_economy.l241_on(), crims_economy.l241_cut(), crims_economy.l241_pres_mul(uuid, smallint) from public, anon, authenticated;
