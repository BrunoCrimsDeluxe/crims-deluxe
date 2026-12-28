-- Additive preparation only: no save trigger or changes to existing access.
create table if not exists crims_economy.l231_config (
 id integer primary key check(id=1), mode text not null check(mode in ('observe','enforce')),
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l231_config(id,mode) values(1,'observe') on conflict do nothing;
create table if not exists crims_economy.l231_rejections (
 id bigint generated always as identity primary key, at timestamptz not null default clock_timestamp(),
 user_id uuid not null, slot smallint not null, reason text not null,
 before_state jsonb, attempted_state jsonb, client_version text
);
create index if not exists l231_rejections_user_at on crims_economy.l231_rejections(user_id,at desc);

alter table crims_economy.l231_config enable row level security;
alter table crims_economy.l231_rejections enable row level security;
revoke all on crims_economy.l231_config,crims_economy.l231_rejections from public,anon,authenticated;
-- Keep canonical CCoin as twelve decimal fixed-point units. Legacy saves without ccu
-- remain readable. Strict parsing rejects malformed/negative accounts, never substitutes zero
-- for an explicitly invalid monetary value.
create or replace function crims_economy.l231_vector(p_data text)
returns jsonb language plpgsql immutable set search_path='' as $$
declare d jsonb; a jsonb:='{}'; k text; n numeric; c numeric:=0; j jsonb; u text; raw text;
begin
 d:=p_data::jsonb;
 if jsonb_typeof(d) is distinct from 'object' then return null; end if;
 foreach k in array array['money','bank','loan','l214BankCarry'] loop
  raw:=d->>k;
  if k in ('money','bank') and raw is null then return null; end if;
  n:=crims_economy.safe_num(coalesce(raw,'0'));
  if n is null or n<0 then return null; end if;
  a:=a||jsonb_build_object(k,n);
 end loop;
 if d ? 'fii' and jsonb_typeof(d->'fii') not in ('object','null') then return null; end if;
 n:=crims_economy.safe_num(coalesce(d#>>'{fii,principal}','0'));
 if n is null or n<0 then return null; end if;
 a:=a||jsonb_build_object('fii',n);
 if d ? 'cdb' and jsonb_typeof(d->'cdb') is distinct from 'array' then return null; end if;
 for j in select value from jsonb_array_elements(coalesce(d->'cdb','[]'::jsonb)) loop
  if jsonb_typeof(j) is distinct from 'object' then return null; end if;
  n:=crims_economy.safe_num(j->>'principal');
  if n is null or n<0 then return null; end if;
  c:=c+n;
 end loop;
 if d ? 'l82' and jsonb_typeof(d->'l82') not in ('object','null') then return null; end if;
 u:=d#>>'{l82,ccu}';
 raw:=coalesce(d#>>'{l82,cc}','0');
 n:=crims_economy.safe_num(raw);
 if n is null or n<0 then return null; end if;
 if u is not null then
  if u !~ '^[0-9]{1,160}$' or jsonb_typeof(d#>'{l82,ccu}') is distinct from 'string' then return null; end if;
  if (u::numeric*0.000000000001)::double precision is distinct from n::double precision then return null; end if;
  n:=u::numeric;
 else
  n:=n*1000000000000;
  if n<>trunc(n) then return null; end if;
 end if;
 return a||jsonb_build_object('cdb',c,'ccu',n);
exception when others then return null;
end $$;

create or replace function crims_economy.l231_reason(b jsonb,a jsonb,is_new boolean)
returns text language plpgsql immutable set search_path='' as $$
declare k text; av numeric; bv numeric; neta numeric:=0; netb numeric:=0;
begin
 if a is null then return 'INVALID_ACCOUNT'; end if;
 if is_new then
  if (a->>'money')::numeric<=2000 and
    (a->>'bank')::numeric=0 and (a->>'fii')::numeric=0 and (a->>'cdb')::numeric=0 and
    (a->>'loan')::numeric=0 and (a->>'l214BankCarry')::numeric=0 and (a->>'ccu')::numeric=0 then return null; end if;
  return 'UNVERIFIED_INITIAL_BALANCE';
 end if;
 if b is null then return 'LEGACY_REVIEW_REQUIRED'; end if;
 if (a->>'ccu')::numeric>(b->>'ccu')::numeric then return 'UNVERIFIED_CCOIN'; end if;
 if (a->>'loan')::numeric>(b->>'loan')::numeric then return 'UNVERIFIED_LOAN'; end if;
 if (a->>'l214BankCarry')::numeric>(b->>'l214BankCarry')::numeric then return 'UNVERIFIED_INTEREST'; end if;
 foreach k in array array['money','bank','fii','cdb'] loop
  av:=(a->>k)::numeric; bv:=(b->>k)::numeric;
  -- Grandfather historical precision; any *changed* balance must be within the exact
  -- JS cent range and cannot create sub-cent money. A legacy balance is never rounded in place.
  if av<>bv and (av>90071992547409.91 or av<>trunc(av,2)) then return 'UNSAFE_BRL_PRECISION'; end if;
  neta:=neta+av; netb:=netb+bv;
 end loop;
 neta:=neta+(a->>'l214BankCarry')::numeric*0.01; netb:=netb+(b->>'l214BankCarry')::numeric*0.01;
 if neta>netb then return 'UNVERIFIED_BRL'; end if;
 return null;
end $$;

create or replace function public.l231_status()
returns jsonb language sql stable security definer set search_path='' as $$
 select case when auth.uid() is null then null else jsonb_build_object('mode',mode,'changed_at',changed_at) end from crims_economy.l231_config where id=1
$$;


revoke execute on function crims_economy.l231_vector(text),crims_economy.l231_reason(jsonb,jsonb,boolean) from public,anon,authenticated;
revoke execute on function public.l231_status() from public,anon;
grant execute on function public.l231_status() to authenticated;
