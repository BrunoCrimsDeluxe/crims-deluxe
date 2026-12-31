-- Lote 246: transações híbridas limitadas. Instalação não altera saves.
create table crims_economy.l246_day(user_id uuid not null, day_utc date not null, gross numeric(18,2) not null default 0 check(gross>=0), primary key(user_id,day_utc));
create table crims_economy.l246_rate(user_id uuid not null, day_utc date not null, kind text not null, last_at timestamptz not null, count0 int not null default 0, primary key(user_id,day_utc,kind));
create table crims_economy.l246_pool(user_id uuid not null, slot smallint not null, epoch timestamptz not null, id uuid not null unique, bet numeric(12,2) not null, opened_at timestamptz not null, done boolean not null default false, primary key(user_id,slot));
alter table crims_economy.l246_day enable row level security;
alter table crims_economy.l246_rate enable row level security;
alter table crims_economy.l246_pool enable row level security;
revoke all on crims_economy.l246_day,crims_economy.l246_rate,crims_economy.l246_pool from public,anon,authenticated;
create function crims_economy.l246_cap(lv integer) returns numeric language sql immutable set search_path='' as $$
 select case when lv<=10 then 100000 when lv<=20 then 500000 when lv<=30 then 1000000 when lv<=50 then 5000000 when lv<=75 then 15000000 when lv<=100 then 50000000 else 100000000 end::numeric
$$;
create function crims_economy.l246_rate_take(u uuid,dy date,k text,n timestamptz,seconds int,maxcount int) returns boolean language plpgsql set search_path='' as $$
declare c int;
begin
 insert into crims_economy.l246_rate values(u,dy,k,n,1)
 on conflict(user_id,day_utc,kind) do update set last_at=excluded.last_at,count0=crims_economy.l246_rate.count0+1
 where crims_economy.l246_rate.last_at<=n-make_interval(secs=>seconds) and crims_economy.l246_rate.count0<maxcount
 returning count0 into c;
 return c is not null;
end $$;
create function crims_economy.l246_credit(u uuid,dy date,cap numeric,requested numeric) returns numeric language plpgsql set search_path='' as $$
declare already numeric;v numeric;
begin
 insert into crims_economy.l246_day(user_id,day_utc) values(u,dy) on conflict do nothing;
 select gross into already from crims_economy.l246_day where user_id=u and day_utc=dy for update;
 v:=greatest(0,least(requested,cap-already));
 update crims_economy.l246_day set gross=gross+v where user_id=u and day_utc=dy;
 return v;
end $$;
create function crims_economy.l246_service(d jsonb,k text) returns jsonb language plpgsql set search_path='' as $$
declare cat jsonb:='{"fridge:san":[60,{"hu":30}],"fridge:mar":[150,{"hu":60}],"fridge:piz":[320,{"hu":100}],"fridge:agu":[25,{"th":30}],"fridge:suc":[80,{"th":60}],"fridge:ref":[120,{"th":40,"en":5}],"fridge:caf":[150,{"en":12}],"fridge:ene":[400,{"en":30,"th":10}],"kiosk:0":[35,{"hp":30}],"kiosk:1":[18,{"hp":18}],"kiosk:2":[20,{"hp":20}],"kiosk:3":[15,{"hp":12}],"kiosk:4":[9,{"hp":8}],"kiosk:5":[10,{"hp":10}],"kiosk:6":[12,{"hp":6}],"kiosk:7":[20,{"hp":10}],"kiosk:8":[15,{"hp":-3,"res":1}],"rest:cant:comida:0":[120,{"hu":55,"en":8}],"rest:cant:comida:1":[95,{"hu":45,"en":6}],"rest:cant:comida:2":[45,{"hu":18,"fun":3}],"rest:chur:comida:0":[180,{"hu":65,"en":12}],"rest:chur:comida:1":[150,{"hu":60,"en":10}],"rest:chur:comida:2":[40,{"hu":15}],"rest:sushi:comida:0":[160,{"hu":50,"en":8}],"rest:sushi:comida:1":[70,{"hu":28,"en":4}],"rest:sushi:comida:2":[35,{"hu":12,"th":10}],"rest:pizz:comida:0":[110,{"hu":55,"fun":4}],"rest:pizz:comida:1":[90,{"hu":45}],"rest:pizz:comida:2":[70,{"hu":25,"fun":8}],"rest:bist:comida:0":[230,{"hu":60,"en":10,"fun":5}],"rest:bist:comida:1":[170,{"hu":50,"en":6}],"rest:bist:comida:2":[80,{"hu":15,"fun":10}],"rest:bot:comida:0":[60,{"hu":30,"fun":4}],"rest:bot:comida:1":[75,{"hu":28,"fun":5}],"rest:bot:comida:2":[110,{"hu":65,"en":8}],"rest:burg:comida:0":[85,{"hu":50,"en":6}],"rest:burg:comida:1":[40,{"hu":22}],"rest:burg:comida:2":[45,{"th":15,"fun":8}],"rest:all:bebida:0":[15,{"th":30}],"rest:all:bebida:1":[22,{"th":28,"en":3}],"rest:all:bebida:2":[30,{"th":32,"hp":2}],"rest:all:bebida:3":[28,{"th":22,"fun":8}],"rest:all:bebida:4":[45,{"th":20,"fun":14,"hp":-1}],"rest:all:bebida:5":[65,{"th":18,"fun":14}],"rest:all:bebida:6":[18,{"en":12}],"rest:all:cigarro:0":[15,{"en":6,"fun":4,"hp":-2}],"rest:all:cigarro:1":[60,{"en":12,"fun":8,"hp":-3}],"rest:all:cigarro:2":[320,{"en":15,"fun":24,"hp":-4}],"rest:entry":[75,{}]}'::jsonb; it jsonb; a text; v jsonb; cost numeric; lv int; c jsonb; l jsonb; prices numeric[]:=array[80000,400000,1200000,3500000,9000000,25000000,60000000];own0 int;
begin
 if k in ('plan','stamina','box','bag','bail') then raise exception 'CD3_L245_UNPROVEN';end if;
 if k like 'house:buy:%' or k='house:ref' then
  l:=coalesce(d->'l16','{}');c:=coalesce(l->'casa','{}');
  own0:=coalesce(crims_economy.safe_num(c->>'own'),-1)::int;
  if own0 not between -1 and 6 then raise exception 'CD3_L232_INVALID_SAVE';end if;
  if k='house:ref' then
   lv:=coalesce(crims_economy.safe_num(c->>'ref'),0)::int;
   if own0<0 or lv not between 0 and 4 then raise exception 'CD3_L246_UNAVAILABLE';end if;
   cost:=round(prices[own0+1]*.15*power(1.6::numeric,lv));c:=c||jsonb_build_object('ref',lv+1);
  else
   if k !~ '^house:buy:[0-3]$' then raise exception 'CD3_L233_ITEM';end if;
   lv:=right(k,1)::int;if lv<=own0 then raise exception 'CD3_L246_UNAVAILABLE';end if;
   -- No trade-in credit from a client-controlled legacy house.
   cost:=prices[lv+1];c:=c||jsonb_build_object('own',lv,'ref',0,'inn',false,'tab','gestao');
  end if;
  d:=d||jsonb_build_object('l16',l||jsonb_build_object('casa',c));
 else
  it:=cat->k;if it is null then raise exception 'CD3_L233_ITEM';end if;
  cost:=(it->>0)::numeric;
  if k like 'fridge:%' and coalesce(crims_economy.safe_num(d#>>'{l16,casa,own}'),-1)<0 then raise exception 'CD3_L246_UNAVAILABLE';end if;
  if coalesce(crims_economy.safe_num(d->>'jail'),0)>0 or coalesce(crims_economy.safe_num(d->>'hosp'),0)>0 then raise exception 'CD3_L246_UNAVAILABLE';end if;
  for a,v in select key,value from jsonb_each(it->1) loop
   if a='res' then d:=jsonb_set(d,array[a],to_jsonb(greatest(0,coalesce(crims_economy.safe_num(d->>a),0)+(v#>>'{}')::numeric)),true);
   else d:=jsonb_set(d,array[a],to_jsonb(greatest(case when a='hp' then 1 else 0 end,least(100,coalesce(crims_economy.safe_num(d->>a),0)+(v#>>'{}')::numeric))),true);end if;
  end loop;
 end if;
 d:=crims_economy.l243_cash(d,'money',-cost);
 return jsonb_build_object('data',d,'cost',cost,'service',k);
end $$;
create or replace function crims_economy.l245_allowed(a text) returns boolean language sql immutable set search_path='' as $$
 select coalesce(a in (
 'cdb_open','cdb_close','cdb_claim','fii_open','fii_close','fii_claim','roulette','lot_buy','lot_claim','league_claim','stock_buy','stock_sell',
 'l233_biz_buy','l233_factory_buy','l233_biz_claim','l233_factory_start','l233_factory_collect','l233_factory_sell','l233_job_start','l233_job_claim','l233_dart_start','l233_dart_throw',
 'l238_crime','l238_youth_scout','l238_youth_buy','l238_youth_sell','l238_luxury','l238_restart','l244_ach',
 'l239_imv_buy','l239_imv_claim','l239_imv_sell','l239_imv_fix','l239_imv_refresh',
 'l240_loan_offer','l240_loan_accept','l240_loan_fund','l240_loan_decline','l240_loan_cancel','l240_entry_refund','l240_inbox','l240_loan_pay','l240_assoc',
 'l240_bank_new','l240_bank_ag','l240_bank_put','l240_bank_take','l240_bank_yield','l240_entry_stale','l240_league_close','l240_imv_fixall',
 'l241_story','l241_prestige',
 'l243_bank_deposit','l243_bank_withdraw','l243_bank_loan','l243_bank_repay','l243_bank_interest','l243_bj_start','l243_bj_hit','l243_bj_stand','l243_bj_double','l243_day_trade',
 'l244_pac_start','l244_pac_recycle','l244_pac_end','l244_pac_abort','l244_pac_legacy_refund',
 'l245_match','l245_tour_enter','l245_tour_play','l245_tour_close','l245_patrol_start','l245_patrol_decide','l245_service','l245_tut','l245_stage_start','l245_stage_claim',
 'l245_exam_start','l245_exam_answer','l245_office_new','l245_office_day','l246_service','l246_hybrid','l246_pool_start','l246_pool_end'
 ),false)
$$;

create or replace function crims_economy.l243_coverage(a text) returns text language sql immutable set search_path='' as $$
 select case when a in ('l246_hybrid','l246_pool_end') then 'bounded_client_input' when crims_economy.l245_allowed(a) then 'server_calculated' else 'bounded_client_input' end
$$;
create function crims_economy.l246_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid();s public.saves%rowtype;rec crims_economy.l232_receipts%rowtype;d jsonb;before_v jsonb;args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);outc jsonb;items jsonb;x jsonb;results jsonb:='[]';k text;group0 text;n timestamptz:=clock_timestamp();dy date:=(n at time zone 'utc')::date;e timestamptz;cap numeric;lv int;v numeric;requested numeric;maxv numeric;total numeric:=0;cd int;mc int;z crims_economy.l246_pool%rowtype;won boolean;id0 uuid;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>2500 then raise exception 'CD3_L232_REQUEST';end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') or not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into rec from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if rec.slot<>p_slot or rec.action<>p_action or rec.args<>args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',rec.revision,'outcome',rec.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 before_v:=crims_economy.l231_vector(s.data);if before_v is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 d:=s.data::jsonb-'l224journal';e:=crims_economy.l232_reset_at(u);
 lv:=greatest(1,least(coalesce(s.lv,1),coalesce((select p.lv from crims_economy.l236_progress p where p.user_id=u and p.slot=p_slot),s.lv,1)));
 cap:=crims_economy.l246_cap(lv);
 if p_action='l246_service' then
  if p_amount is not null or p_item is null then raise exception 'CD3_L232_REQUEST';end if;
  if not crims_economy.l246_rate_take(u,dy,'service',n,1,1000) then raise exception 'CD3_L246_COOLDOWN';end if;
  outc:=crims_economy.l246_service(d,p_item);d:=outc->'data';outc:=outc-'data';
 elsif p_action='l246_hybrid' then
  if p_amount is not null or p_item is null then raise exception 'CD3_L232_REQUEST';end if;
  items:=p_item::jsonb;if jsonb_typeof(items)<>'array' or jsonb_array_length(items) not between 1 and 16 then raise exception 'CD3_L232_REQUEST';end if;
  if not crims_economy.l246_rate_take(u,dy,'batch',n,3,600) then raise exception 'CD3_L246_COOLDOWN';end if;
  for x in select value from jsonb_array_elements(items) loop
   if jsonb_typeof(x)<>'array' or jsonb_array_length(x)<>2 or jsonb_typeof(x->0)<>'string' or jsonb_typeof(x->1)<>'number' then raise exception 'CD3_L232_REQUEST';end if;
   k:=x->>0;requested:=crims_economy.safe_num(x->>1);
   if requested is null or requested=0 or requested<>round(requested,2) or abs(requested)>100000000 then raise exception 'CD3_L232_AMOUNT';end if;
   case k
    when 'mapa__l200Delivery' then group0:='police';maxv:=50000;cd:=20;mc:=60;
    when 'mapa__l195BlitzAction' then group0:='blitz';maxv:=1500;cd:=5;mc:=200;
    when 'mapa__l200Capture' then group0:='police_fine';maxv:=2500;cd:=2;mc:=300;
    when 'mapa__l142Faint' then group0:='map_fine';maxv:=100000;cd:=3;mc:=200;
    when 'mapa__l144Busted' then group0:='map_fine';maxv:=100000;cd:=3;mc:=200;
    when 'mapa__l142Win' then group0:='map_combat';maxv:=5000;cd:=10;mc:=200;
    when 'mapa__l144MWin' then group0:='map_mission';maxv:=15000;cd:=20;mc:=100;
    when 'mapa__l145CopDown' then group0:='map_combat';maxv:=5000;cd:=10;mc:=200;
    when 'mapa__l147RetStep' then group0:='map_mission';maxv:=15000;cd:=20;mc:=100;
    when 'rpg__rpgVictory' then group0:='rpg';maxv:=30000;cd:=5;mc:=300;
    when 'rpg__l22Reward' then group0:='rpg';maxv:=10000;cd:=5;mc:=300;
    when 'rpg__dunDoor' then group0:='rpg';maxv:=10000;cd:=5;mc:=300;
    when 'basquete__l190BbEnd' then group0:='basket';maxv:=30000;cd:=30;mc:=60;
    else raise exception 'CD3_L246_ACTION';
   end case;
   if (group0 in ('police_fine','map_fine') and requested>0) or (group0 not in ('police_fine','map_fine','blitz') and requested<0) then raise exception 'CD3_L246_ACTION';end if;
   v:=0;
   if crims_economy.l246_rate_take(u,dy,group0,n,cd,mc) then
    if requested>0 then v:=crims_economy.l246_credit(u,dy,cap,least(requested,maxv));
    else v:=-least(-requested,maxv,coalesce(crims_economy.safe_num(d->>'money'),0));end if;
    d:=crims_economy.l243_cash(d,'money',v);total:=total+v;
   end if;
   results:=results||jsonb_build_array(jsonb_build_object('tag',k,'requested',requested,'paid',v));
  end loop;
  outc:=jsonb_build_object('entries',results,'money',total,'daily_cap',cap,'daily_used',coalesce((select gross from crims_economy.l246_day where user_id=u and day_utc=dy),0),'partial',true);
 elsif p_action='l246_pool_start' then
  if p_item is not null or p_amount is null then raise exception 'CD3_L232_REQUEST';end if;
  perform crims_economy.l232_amount(p_amount,100,10000);
  if exists(select 1 from crims_economy.l246_pool where user_id=u and slot=p_slot and epoch=e and not done) then raise exception 'CD3_L246_POOL_OPEN';end if;
  if not crims_economy.l246_rate_take(u,dy,'pool_start',n,5,60) then raise exception 'CD3_L246_COOLDOWN';end if;
  d:=crims_economy.l243_cash(d,'money',-p_amount);id0:=gen_random_uuid();
  insert into crims_economy.l246_pool values(u,p_slot,e,id0,p_amount,n,false) on conflict(user_id,slot) do update set epoch=excluded.epoch,id=excluded.id,bet=excluded.bet,opened_at=excluded.opened_at,done=false;
  outc:=jsonb_build_object('id',id0,'bet',p_amount,'cost',p_amount);
 elsif p_action='l246_pool_end' then
  if p_amount is not null or p_item is null then raise exception 'CD3_L232_REQUEST';end if;
  select * into z from crims_economy.l246_pool where user_id=u and slot=p_slot and epoch=e for update;
  if not found or z.done then raise exception 'CD3_L246_POOL_CLOSED';end if;
  if p_item='abandon' then won:=false;
  else
   if p_item not in (z.id::text||'|win',z.id::text||'|lose') then raise exception 'CD3_L246_ACTION';end if;
   won:=p_item=z.id::text||'|win';
  end if;
  v:=0;
  if won then
   if n<z.opened_at+interval '15 seconds' then raise exception 'CD3_L246_COOLDOWN';end if;
   v:=crims_economy.l246_credit(u,dy,cap,round(z.bet*1.9,2));d:=crims_economy.l243_cash(d,'money',v);
  end if;
  update crims_economy.l246_pool set done=true where user_id=u and slot=p_slot;
  outc:=jsonb_build_object('id',z.id,'win',won,'money',v,'partial',true);
 else raise exception 'CD3_L232_ACTION';end if;
 return crims_economy.l238_commit(p_slot,p_request,s,d,before_v,p_action,args,outc);
end $$;
revoke all on function crims_economy.l246_cap(integer),crims_economy.l246_rate_take(uuid,date,text,timestamptz,integer,integer),crims_economy.l246_credit(uuid,date,numeric,numeric),crims_economy.l246_service(jsonb,text),crims_economy.l246_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION public.economy_transact(p_slot smallint, p_request uuid, p_revision timestamp with time zone, p_action text, p_amount numeric DEFAULT NULL::numeric, p_item text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if not crims_economy.l245_allowed(p_action) then raise exception 'CD3_L245_UNPROVEN: ação financeira sem comprovação' using errcode='42501';end if;
 if p_action in ('l246_service','l246_hybrid','l246_pool_start','l246_pool_end') then result:=crims_economy.l246_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l245\_%' escape '\' then result:=crims_economy.l245_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action='l244_ach' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l244\_pac\_%' escape '\' then result:=crims_economy.l244_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l243\_%' escape '\' then result:=crims_economy.l243_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l241\_%' escape '\' then result:=crims_economy.l241_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l240\_%' escape '\' then result:=crims_economy.l240_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l239\_%' escape '\' then result:=crims_economy.l239_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l238\_%' escape '\' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l233\_%' escape '\' then result:=crims_economy.l233_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action in ('cdb_open','cdb_close','cdb_claim','fii_open','fii_close','fii_claim','roulette','lot_buy','lot_claim','league_claim','stock_buy','stock_sell') then result:=crims_economy.l232_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 else raise exception 'CD3_L232_ACTION';end if;
 return result||jsonb_build_object('request',p_request,'coverage',crims_economy.l243_coverage(p_action));
end $function$
;
create function public.economy_hybrid_status(p_slot smallint) returns jsonb language plpgsql security definer stable set search_path='' as $$
declare u uuid:=auth.uid();s public.saves%rowtype;z crims_economy.l246_pool%rowtype;dy date:=(now() at time zone 'utc')::date;lv int;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_REQUEST';end if;
 select * into s from public.saves where user_id=u and slot=p_slot;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 lv:=greatest(1,least(coalesce(s.lv,1),coalesce((select p.lv from crims_economy.l236_progress p where p.user_id=u and p.slot=p_slot),s.lv,1)));
 select * into z from crims_economy.l246_pool where user_id=u and slot=p_slot and epoch=crims_economy.l232_reset_at(u) and not done;
 return jsonb_build_object('cap',crims_economy.l246_cap(lv),'used',coalesce((select gross from crims_economy.l246_day where user_id=u and day_utc=dy),0),'day_utc',dy,'pool',case when z.id is null then null else jsonb_build_object('id',z.id,'bet',z.bet,'opened_at',z.opened_at) end);
end $$;
revoke all on function public.economy_hybrid_status(smallint) from public,anon;
grant execute on function public.economy_hybrid_status(smallint) to authenticated;
