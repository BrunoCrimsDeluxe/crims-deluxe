-- Lote 239: aluguéis no servidor. Variáveis plpgsql com prefixo v_/p_.
-- Não sobe o mínimo de versão. L231 continua em enforce.

create table if not exists crims_economy.l239_config(
 id integer primary key check(id=1),
 enabled boolean not null default false,
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l239_config(id,enabled) values(1,false)
 on conflict (id) do nothing;

create table if not exists crims_economy.l239_catalog(
 k text primary key,
 t text not null,
 b text not null,
 area integer not null,
 price numeric not null,
 need_lv integer not null,
 rent_hour numeric not null
);
insert into crims_economy.l239_catalog(k,t,b,area,price,need_lv,rent_hour) values
 ('kit-per','kit','per',30,81900,1,20475),
 ('apt-zn','apt','zn',70,322000,2,40250),
 ('casa-cen','casa','cen',120,794880,3,49680),
 ('sala-zs','sala','zs',50,605000,3,50416.67),
 ('loja-lit','loja','lit',80,1334000,4,74111.11),
 ('galp-zn','galp','zn',400,644000,5,26833.33),
 ('cob-jar','cob','jar',180,5103000,6,141750),
 ('mans-jar','mans','jar',500,13125000,8,273437.50)
on conflict (k) do nothing;

create table if not exists crims_economy.l239_prop(
 user_id uuid not null,
 epoch timestamptz not null,
 slot smallint not null,
 id text not null,
 k text not null,
 paid numeric not null,
 cond integer not null default 100,
 lv integer not null default 0,
 bought_at timestamptz not null default clock_timestamp(),
 claimed_at timestamptz not null default clock_timestamp(),
 sold_at timestamptz,
 primary key(user_id,epoch,slot,id)
);
alter table crims_economy.l239_prop enable row level security;
revoke all on crims_economy.l239_prop from public,anon,authenticated;
revoke all on crims_economy.l239_catalog from public,anon,authenticated;
revoke all on crims_economy.l239_config from public,anon,authenticated;

create table if not exists crims_economy.l239_rent_day(
 user_id uuid not null,
 epoch timestamptz not null,
 day date not null,
 paid numeric not null default 0,
 primary key(user_id,epoch,day)
);
alter table crims_economy.l239_rent_day enable row level security;
revoke all on crims_economy.l239_rent_day from public,anon,authenticated;

create or replace function crims_economy.l239_on()
returns boolean language sql stable set search_path='' as $$
 select coalesce((select enabled from crims_economy.l239_config where id=1),false)
$$;
