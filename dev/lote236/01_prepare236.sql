-- Lote 236: prestígio, nível e ranking verificados. Não altera saves existentes.
-- Aplicar só depois da revisão do dono. Não reaplicar se já estiver em produção.
-- Ordem: 01 prepare (este arquivo, enabled=false), 02 gate+ranking, publicar v236, 03 activate.

create table if not exists crims_economy.l236_config(
 id integer primary key check(id=1),
 enabled boolean not null default false,
 changed_at timestamptz not null default clock_timestamp()
);
insert into crims_economy.l236_config(id,enabled) values(1,false) on conflict do nothing;

create table if not exists crims_economy.l236_progress(
 user_id uuid not null,
 slot smallint not null check(slot between 1 and 3),
 pres integer not null check(pres>=0),
 lv integer not null check(lv>=1),
 xp numeric not null default 0 check(xp>=0),
 grandfather_pres integer not null check(grandfather_pres>=0),
 grandfather_lv integer not null check(grandfather_lv>=1),
 seen_at timestamptz not null default clock_timestamp(),
 primary key(user_id,slot)
);

create table if not exists crims_economy.l236_permits(
 user_id uuid not null,
 slot smallint not null,
 request_id uuid not null,
 revision timestamptz not null,
 pres_from integer not null,
 pres_to integer not null,
 nw numeric not null,
 created_at timestamptz not null default clock_timestamp(),
 consumed_at timestamptz,
 primary key(user_id,request_id)
);
create index if not exists l236_permits_open on crims_economy.l236_permits(user_id,slot,created_at desc) where consumed_at is null;

create table if not exists crims_economy.l236_receipts(
 id bigint generated always as identity primary key,
 user_id uuid not null,
 slot smallint not null,
 request_id uuid not null,
 action text not null,
 outcome jsonb not null,
 revision timestamptz,
 at timestamptz not null default clock_timestamp(),
 unique(user_id,request_id)
);

create table if not exists crims_economy.l236_rejections(
 id bigint generated always as identity primary key,
 at timestamptz not null default clock_timestamp(),
 user_id uuid not null,
 slot smallint not null,
 reason text not null,
 before_state jsonb,
 attempted_state jsonb,
 client_version text
);
create index if not exists l236_rejections_user_at on crims_economy.l236_rejections(user_id,at desc);

do $$declare t text; begin
 foreach t in array array['l236_config','l236_progress','l236_permits','l236_receipts','l236_rejections'] loop
  execute format('alter table crims_economy.%I enable row level security',t);
  execute format('revoke all on crims_economy.%I from public,anon,authenticated',t);
 end loop;
end $$;

create or replace function crims_economy.l236_n(v text, fallback numeric default 0)
returns numeric language plpgsql immutable set search_path='' as $$
declare n numeric;
begin
 n:=crims_economy.safe_num(v);
 if n is null then return fallback; end if;
 return n;
end $$;

create or replace function crims_economy.l236_int(v text, fallback integer default 0)
returns integer language plpgsql immutable set search_path='' as $$
declare n numeric;
begin
 n:=crims_economy.safe_num(v);
 if n is null then return fallback; end if;
 if n<>trunc(n) then return null; end if;
 if n>2147483647 or n<-2147483648 then return null; end if;
 return n::integer;
end $$;

-- Patrimônio no mesmo critério do cliente: dinheiro, banco, dívida, negócios até 20 níveis,
-- armas, veículos, ações, CDB, FII, boates, matéria-prima e imóveis.
create or replace function crims_economy.l236_nw(d jsonb)
returns numeric language plpgsql immutable set search_path='' as $$
declare a numeric:=0; k text; i integer; n integer; lv integer; price numeric; item text; rec jsonb; bairro text; tipo text;
 biz text[]:=array['bar','club','cas','lav','pad','res','pos','hot'];
 biz_price numeric[]:=array[15000,40000,90000,150000,8000,30000,70000,120000];
begin
 if d is null or jsonb_typeof(d) is distinct from 'object' then return null; end if;
 a:=crims_economy.l236_n(d->>'money')+crims_economy.l236_n(d->>'bank')-crims_economy.l236_n(d->>'loan');
 a:=a+crims_economy.l236_n(d->>'l214BankCarry')/100;
 for i in 1..8 loop
  lv:=greatest(0,least(20,coalesce(crims_economy.l236_int(d#>>array['biz',biz[i]],0),0)));
  for n in 0..lv-1 loop
   a:=a+biz_price[i]*power(1.7,n)*0.65;
  end loop;
 end loop;
 if jsonb_typeof(d->'w')='array' then
  for item in select jsonb_array_elements_text(d->'w') loop
   price:=case item when 'bat' then 1500 when 'fac' then 4500 when 'pis' then 12000 when 'rif' then 35000 else 0 end;
   a:=a+price;
  end loop;
 end if;
 if jsonb_typeof(d->'v')='array' then
  for item in select jsonb_array_elements_text(d->'v') loop
   price:=case item when 'mot' then 8000 when 'sed' then 22000 when 'suv' then 65000 when 'esp' then 110000 else 0 end;
   a:=a+price;
  end loop;
 end if;
 if jsonb_typeof(d->'stk')='object' then
  for k,rec in select * from jsonb_each(d->'stk') loop
   a:=a+crims_economy.l236_n(rec->>'sh')*crims_economy.l236_n(rec->>'p');
  end loop;
 end if;
 if jsonb_typeof(d->'cdb')='array' then
  for rec in select value from jsonb_array_elements(d->'cdb') loop
   a:=a+crims_economy.l236_n(rec->>'principal');
  end loop;
 end if;
 a:=a+crims_economy.l236_n(d#>>'{fii,principal}');
 if jsonb_typeof(d->'oc')='array' then
  for rec in select value from jsonb_array_elements(d->'oc') loop
   a:=a+crims_economy.l236_n(rec->>'p');
  end loop;
 end if;
 a:=a+crims_economy.l236_n(d->>'raw')*50;
 if jsonb_typeof(d#>'{imv,owned}')='array' then
  for rec in select value from jsonb_array_elements(d#>'{imv,owned}') loop
   bairro:=rec->>'b'; tipo:=rec->>'t';
   price:=case bairro when 'per' then 2600 when 'zn' then 4600 when 'cen' then 7200 when 'zs' then 11000 when 'lit' then 14500 when 'jar' then 21000 else 2600 end;
   a:=a+round(crims_economy.l236_n(rec->>'area')*price*
    case tipo when 'kit' then 1.05 when 'apt' then 1 when 'casa' then 0.92 when 'sala' then 1.1 when 'loja' then 1.15 when 'galp' then 0.35 when 'cob' then 1.35 when 'mans' then 1.25 else 1 end
    *coalesce(crims_economy.safe_num(d#>>array['imv','idx',bairro]),1)
    *crims_economy.l236_n(rec->>'q',1)
    *(0.7+0.3*crims_economy.l236_n(rec->>'cond',100)/100));
  end loop;
 end if;
 return a;
exception when others then return null;
end $$;

create or replace function crims_economy.l236_total_xp(lv integer, xp numeric)
returns numeric language sql immutable set search_path='' as $$
 select case when lv is null or lv<1 or xp is null or xp<0 then null
  else 50::numeric*(lv-1)*lv + xp end
$$;

create or replace function crims_economy.l236_xp_budget(elapsed interval)
returns numeric language sql immutable set search_path='' as $$
 -- Folga inicial + 40.000 XP por hora real, teto de 48 h para quem volta depois de jogar offline.
 select 15000 + 40000 * least(48, greatest(0, extract(epoch from coalesce(elapsed, interval '0'))/3600.0))
$$;

create or replace function crims_economy.l236_state(d jsonb)
returns jsonb language plpgsql immutable set search_path='' as $$
declare pres integer; lv integer; xp numeric; day integer;
begin
 if d is null or jsonb_typeof(d) is distinct from 'object' then return null; end if;
 pres:=coalesce(crims_economy.l236_int(d->>'pres',0),-1);
 lv:=coalesce(crims_economy.l236_int(d->>'lv',1),-1);
 xp:=crims_economy.l236_n(d->>'xp',0);
 day:=coalesce(crims_economy.l236_int(d->>'day',1),-1);
 if pres<0 or lv<1 or xp<0 or day<1 then return null; end if;
 return jsonb_build_object('pres',pres,'lv',lv,'xp',xp,'day',day,'total_xp',crims_economy.l236_total_xp(lv,xp));
end $$;

-- Foto dos valores atuais. Não reescreve public.saves nem public.ranking.
insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
select s.user_id,s.slot,
 coalesce(crims_economy.l236_int(s.data::jsonb->>'pres',0),0),
 greatest(1,coalesce(crims_economy.l236_int(s.data::jsonb->>'lv',s.lv),s.lv,1)),
 greatest(0,crims_economy.l236_n(s.data::jsonb->>'xp',0)),
 coalesce(crims_economy.l236_int(s.data::jsonb->>'pres',0),0),
 greatest(1,coalesce(crims_economy.l236_int(s.data::jsonb->>'lv',s.lv),s.lv,1)),
 clock_timestamp()
from public.saves s
on conflict(user_id,slot) do nothing;

create or replace function crims_economy.l236_apply_prestige(p_slot smallint, p_request uuid, p_revision timestamptz)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); s public.saves%rowtype; d jsonb; st jsonb; nw numeric; rec crims_economy.l236_receipts%rowtype; permit crims_economy.l236_permits%rowtype;
begin
 if u is null then raise exception 'CD3_L236_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null then raise exception 'CD3_L236_REQUEST' using errcode='22023'; end if;
 if not exists(select 1 from crims_economy.l236_config where id=1 and enabled) then raise exception 'CD3_L236_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where id=1 and mode='enforce') then raise exception 'CD3_L236_STRICT_REQUIRED'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l236:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L236_NO_SAVE'; end if;
 select * into rec from crims_economy.l236_receipts where user_id=u and request_id=p_request;
 if found then
  if rec.slot<>p_slot or rec.action<>'prestige' then raise exception 'CD3_L236_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'outcome',rec.outcome);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L236_REVISION' using errcode='40001'; end if;
 d:=s.data::jsonb;
 st:=crims_economy.l236_state(d);
 if st is null then raise exception 'CD3_L236_INVALID_SAVE'; end if;
 nw:=crims_economy.l236_nw(d);
 if nw is null or nw<1000000 then raise exception 'CD3_L236_PRESTIGE_NW'; end if;
 insert into crims_economy.l236_permits(user_id,slot,request_id,revision,pres_from,pres_to,nw)
 values(u,p_slot,p_request,s.updated_at,(st->>'pres')::integer,(st->>'pres')::integer+1,nw)
 returning * into permit;
 insert into crims_economy.l236_receipts(user_id,slot,request_id,action,outcome,revision)
 values(u,p_slot,p_request,'prestige',jsonb_build_object('pres_from',permit.pres_from,'pres_to',permit.pres_to,'nw',permit.nw,'need',1000000),s.updated_at);
 return jsonb_build_object('duplicate',false,'revision',s.updated_at,'outcome',jsonb_build_object('pres_from',permit.pres_from,'pres_to',permit.pres_to,'nw',permit.nw,'need',1000000,'expires_in',180));
end $$;

create function public.l236_prestige(p_slot smallint, p_request uuid, p_revision timestamptz)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L236_LOGIN' using errcode='42501'; end if;
 return crims_economy.l236_apply_prestige(p_slot,p_request,p_revision);
end $$;

create function public.l236_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); en boolean; s public.saves%rowtype; p crims_economy.l236_progress%rowtype; st jsonb;
begin
 if u is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L236_LOGIN' using errcode='42501'; end if;
 select enabled into en from crims_economy.l236_config where id=1;
 if not coalesce(en,false) then return jsonb_build_object('enabled',false); end if;
 select * into s from public.saves where user_id=u and slot=p_slot;
 if not found then return jsonb_build_object('enabled',true,'no_save',true); end if;
 select * into p from crims_economy.l236_progress where user_id=u and slot=p_slot;
 st:=crims_economy.l236_state(s.data::jsonb);
 return jsonb_build_object('enabled',true,'server_time',clock_timestamp(),'revision',s.updated_at,
  'pres',coalesce(p.pres,(st->>'pres')::integer),'lv',coalesce(p.lv,(st->>'lv')::integer),
  'nw',crims_economy.l236_nw(s.data::jsonb),'need',1000000);
end $$;

revoke execute on function crims_economy.l236_n(text,numeric),crims_economy.l236_int(text,integer),
 crims_economy.l236_nw(jsonb),crims_economy.l236_total_xp(integer,numeric),crims_economy.l236_xp_budget(interval),
 crims_economy.l236_state(jsonb),crims_economy.l236_apply_prestige(smallint,uuid,timestamptz)
 from public,anon,authenticated;
revoke execute on function public.l236_prestige(smallint,uuid,timestamptz),public.l236_status(smallint) from public,anon;
grant execute on function public.l236_prestige(smallint,uuid,timestamptz),public.l236_status(smallint) to authenticated;
