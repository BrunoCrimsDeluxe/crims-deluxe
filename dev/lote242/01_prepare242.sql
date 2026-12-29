-- Lote 242: prêmios de minijogo pelo servidor. Flag desligada até 03.
create table if not exists crims_economy.l242_config(
 id integer primary key check (id=1),
 enabled boolean not null default false,
 day_cap_low numeric not null default 40000,
 day_cap_high numeric not null default 80000,
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l242_config(id, enabled) values (1, false) on conflict (id) do nothing;

create table if not exists crims_economy.l242_day(
 user_id uuid not null,
 epoch timestamptz not null,
 day date not null,
 paid numeric not null default 0,
 primary key (user_id, epoch, day)
);

create table if not exists crims_economy.l242_cd(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 k text not null,
 at timestamptz not null default clock_timestamp(),
 primary key (user_id, epoch, slot, k)
);

create or replace function crims_economy.l242_on()
returns boolean language sql stable set search_path='' as $$
 select coalesce((select enabled from crims_economy.l242_config where id=1), false)
$$;

revoke all on crims_economy.l242_config, crims_economy.l242_day, crims_economy.l242_cd from public, anon, authenticated;
revoke execute on function crims_economy.l242_on() from public, anon, authenticated;
