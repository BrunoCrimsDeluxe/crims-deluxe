-- Lote 242: o servidor decide o prêmio. O cliente não manda o valor.

create or replace function crims_economy.l242_cap(p_lv integer)
returns numeric language sql stable set search_path='' as $$
 select case when coalesce(p_lv,1) >= 10
  then coalesce((select day_cap_high from crims_economy.l242_config where id=1), 80000)
  else coalesce((select day_cap_low from crims_economy.l242_config where id=1), 40000)
 end
$$;

create or replace function crims_economy.l242_take(p_user uuid, p_epoch timestamptz, p_day date, p_lv integer, p_pay numeric)
returns numeric language plpgsql set search_path='' as $$
declare
 v_paid numeric;
 v_cap numeric:=crims_economy.l242_cap(p_lv);
 v_room numeric;
begin
 insert into crims_economy.l242_day(user_id, epoch, day, paid) values (p_user, p_epoch, p_day, 0)
  on conflict (user_id, epoch, day) do nothing;
 select paid into v_paid from crims_economy.l242_day where user_id=p_user and epoch=p_epoch and day=p_day for update;
 v_room:=greatest(0, v_cap - coalesce(v_paid,0));
 if p_pay > v_room then p_pay:=v_room; end if;
 if p_pay > 0 then
  update crims_economy.l242_day set paid=paid+p_pay where user_id=p_user and epoch=p_epoch and day=p_day;
 end if;
 return p_pay;
end $$;

create or replace function crims_economy.l242_cool(p_user uuid, p_epoch timestamptz, p_slot smallint, p_k text, p_sec integer)
returns void language plpgsql set search_path='' as $$
declare v_at timestamptz;
begin
 select at into v_at from crims_economy.l242_cd where user_id=p_user and epoch=p_epoch and slot=p_slot and k=p_k;
 if v_at is not null and v_at + make_interval(secs=>p_sec) > clock_timestamp() then
  raise exception 'CD3_L232_COOLDOWN';
 end if;
 insert into crims_economy.l242_cd(user_id, epoch, slot, k, at) values (p_user, p_epoch, p_slot, p_k, clock_timestamp())
  on conflict (user_id, epoch, slot, k) do update set at=excluded.at;
end $$;

create or replace function crims_economy.l242_card(p_data jsonb, p_id text)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
 v_l39 jsonb:=coalesce(p_data->'l39', '{}'::jsonb);
 v_ma jsonb:=coalesce(v_l39->'ma', '{}'::jsonb);
 v_col jsonb:=coalesce(v_ma->'col', '{}'::jsonb);
 v_n integer:=coalesce((v_col->>p_id)::int, 0)+1;
begin
 if jsonb_typeof(v_l39) <> 'object' then v_l39:='{}'::jsonb; end if;
 if jsonb_typeof(v_ma) <> 'object' then v_ma:='{}'::jsonb; end if;
 if jsonb_typeof(v_col) <> 'object' then v_col:='{}'::jsonb; end if;
 v_col:=v_col || jsonb_build_object(p_id, v_n);
 v_ma:=jsonb_set(v_ma, '{col}', v_col, true);
 v_l39:=jsonb_set(v_l39, '{ma}', v_ma, true);
 return jsonb_set(p_data, '{l39}', v_l39, true);
end $$;

create or replace function crims_economy.l242_commit(p_slot smallint, p_request uuid, p_save public.saves, p_data jsonb, p_before jsonb, p_action text, p_args jsonb, p_out jsonb)
returns jsonb language plpgsql set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_vec jsonb;
 v_saved public.saves%rowtype;
 v_affected int;
begin
 v_vec:=crims_economy.l231_vector(p_data::text);
 if v_vec is null then raise exception 'CD3_L232_INVALID_RESULT'; end if;
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data)
  values(v_user,p_slot,txid_current(),p_save.updated_at,p_data);
 update public.saves set data=p_data::text, money=(v_vec->>'money')::double precision,
   day=coalesce((p_data->>'day')::int, day), lv=coalesce((p_data->>'lv')::int, lv),
   client_ver=coalesce(p_save.client_ver, 'v242')
  where user_id=v_user and slot=p_slot and updated_at=p_save.updated_at returning * into v_saved;
 get diagnostics v_affected=row_count;
 if v_affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=v_user and slot=p_slot and xid=txid_current()) then
  raise exception 'CD3_L232_GUARD';
 end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
  values(v_user,p_slot,p_request,p_action,p_args,p_before,crims_economy.l231_vector(v_saved.data),p_out,v_saved.updated_at);
 return jsonb_build_object('duplicate',false,'revision',v_saved.updated_at,'outcome',p_out,'data',v_saved.data);
end $$;

create or replace function crims_economy.l242_apply(p_slot smallint, p_request uuid, p_revision timestamptz, p_action text, p_amount numeric, p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_now timestamptz:=clock_timestamp();
 v_epoch timestamptz;
 v_save public.saves%rowtype;
 v_before jsonb;
 v_data jsonb;
 v_out jsonb:='{}';
 v_args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);
 v_receipt crims_economy.l232_receipts%rowtype;
 v_lv integer;
 v_pay numeric:=0;
 v_day date;
 v_card text;
 v_cards jsonb:='[]'::jsonb;
 v_i integer;
 v_roll integer;
 v_stake numeric;
 v_tier integer;
 v_xp integer:=0;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>40 then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l242_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||v_user::text,0));
 select * into v_save from public.saves where user_id=v_user and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
 select * into v_receipt from crims_economy.l232_receipts where user_id=v_user and request_id=p_request;
 if found then
  if v_receipt.slot<>p_slot or v_receipt.action<>p_action or v_receipt.args<>v_args then raise exception 'CD3_L232_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',v_save.updated_at,'outcome',v_receipt.outcome,'data',v_save.data);
 end if;
 if v_save.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001'; end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 v_before:=crims_economy.l231_vector(v_save.data);
 v_data:=v_save.data::jsonb - 'l224journal';
 if v_before is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;
 v_lv:=greatest(1, coalesce(crims_economy.l236_int(v_data->>'lv', 1), 1));
 v_day:=(v_now at time zone 'utc')::date;

 if p_action='l242_rpg' then
  perform crims_economy.l242_cool(v_user, v_epoch, p_slot, 'rpg', 20);
  v_tier:=least(5, greatest(1, coalesce(crims_economy.l236_int(p_item, 1), 1)));
  v_roll:=crims_economy.l232_random(100);
  if v_roll < 70 then
   v_pay:=least(1500, 300 + 40*v_lv + 80*v_tier);
   v_xp:=20 + 10*v_tier;
  end if;
 elsif p_action='l242_mini' then
  if coalesce(p_item,'') not in ('pesca','runa','arco','bau','exp') then raise exception 'CD3_L233_ITEM'; end if;
  perform crims_economy.l242_cool(v_user, v_epoch, p_slot, 'mini:'||p_item, 30);
  v_pay:=least(1200, 300 + 35*v_lv + crims_economy.l232_random(201));
  v_xp:=15;
 elsif p_action='l242_chest' then
  if exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=p_slot and k='chest-day:'||v_day::text) then
   raise exception 'CD3_L238_CAP';
  end if;
  perform crims_economy.l242_cool(v_user, v_epoch, p_slot, 'chest', 20);
  insert into crims_economy.l242_cd(user_id, epoch, slot, k, at) values (v_user, v_epoch, p_slot, 'chest-day:'||v_day::text, v_now);
  v_card:=case crims_economy.l232_random(4) when 0 then 'f1' when 1 then 'f2' when 2 then 'f3' else 'f4' end;
  v_data:=crims_economy.l242_card(v_data, v_card);
  v_cards:=jsonb_build_array(v_card);
  v_pay:=300;
 elsif p_action='l242_pack' then
  if coalesce(p_item,'') not in ('bas','epi','len') then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=case p_item when 'bas' then 50000 when 'epi' then 500000 else 5000000 end;
  v_data:=crims_economy.l232_cash(v_data, 'money', -v_stake);
  for v_i in 1..5 loop
   v_card:=case crims_economy.l232_random(4) when 0 then 'f1' when 1 then 'f2' when 2 then 'f3' else 'f4' end;
   v_data:=crims_economy.l242_card(v_data, v_card);
   v_cards:=v_cards || jsonb_build_array(v_card);
  end loop;
  v_pay:=0;
 elsif p_action='l242_bball' then
  perform crims_economy.l242_cool(v_user, v_epoch, p_slot, 'bball', 45);
  if crims_economy.l232_random(100) < 55 then
   v_pay:=least(1500, 800 + 30*v_lv);
  end if;
 elsif p_action='l242_fight' then
  perform crims_economy.l242_cool(v_user, v_epoch, p_slot, 'fight', 30);
  v_data:=crims_economy.l232_cash(v_data, 'money', -200);
  if crims_economy.l232_random(100) < 60 then v_pay:=700; end if;
 elsif p_action='l242_casino' then
  if coalesce(p_item,'') not in ('bj','sin','rol') then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=crims_economy.l232_amount(p_amount, 100, 1000);
  perform crims_economy.l242_cool(v_user, v_epoch, p_slot, 'casino', 8);
  v_data:=crims_economy.l232_cash(v_data, 'money', -v_stake);
  if crims_economy.l232_random(100) < 45 then v_pay:=round(v_stake*1.8, 2); end if;
 elsif p_action='l242_mission' then
  if coalesce(p_item,'') not in ('0','1','2') then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=p_slot and k='mission:'||v_day::text||':'||p_item) then
   raise exception 'CD3_L238_CAP';
  end if;
  insert into crims_economy.l242_cd(user_id, epoch, slot, k, at) values (v_user, v_epoch, p_slot, 'mission:'||v_day::text||':'||p_item, v_now);
  v_pay:=400;
 elsif p_action='l242_story' then
  v_tier:=coalesce(crims_economy.l236_int(p_item, -1), -1);
  if v_tier < 1 or v_tier > 20 then raise exception 'CD3_L233_ITEM'; end if;
  if coalesce(crims_economy.l236_int(v_data->>'ch', 0), 0) <> v_tier then raise exception 'CD3_L233_NOT_READY'; end if;
  if exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=p_slot and k='story:'||v_tier::text) then
   v_data:=jsonb_set(v_data, '{ch}', to_jsonb(v_tier+1), true);
   v_pay:=0;
  else
   insert into crims_economy.l242_cd(user_id, epoch, slot, k, at) values (v_user, v_epoch, p_slot, 'story:'||v_tier::text, v_now);
   v_pay:=least(1500, 500 + 50*v_tier);
   v_data:=jsonb_set(v_data, '{ch}', to_jsonb(v_tier+1), true);
  end if;
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 if v_pay > 0 then
  v_pay:=crims_economy.l242_take(v_user, v_epoch, v_day, v_lv, v_pay);
  if v_pay > 0 then v_data:=crims_economy.l232_cash(v_data, 'money', v_pay); end if;
 end if;
 if v_xp > 0 then
  v_data:=jsonb_set(v_data, '{xp}', to_jsonb(crims_economy.l236_n(v_data->>'xp', 0) + v_xp), true);
 end if;
 v_out:=jsonb_build_object('money', v_pay, 'xp', v_xp, 'cards', v_cards, 'cap', v_pay=0 and p_action<>'l242_pack');
 return crims_economy.l242_commit(p_slot, p_request, v_save, v_data, v_before, p_action, v_args, v_out);
end $$;

create or replace function public.l242_transact(p_slot smallint, p_request uuid, p_revision timestamptz, p_action text, p_amount numeric default null, p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 return crims_economy.l242_apply(p_slot, p_request, p_revision, p_action, p_amount, p_item);
end $$;

create or replace function public.l242_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
 v_lv integer:=1;
begin
 if v_user is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if not crims_economy.l242_on() then return jsonb_build_object('enabled', false); end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 select greatest(1, coalesce(lv,1)) into v_lv from public.saves where user_id=v_user and slot=p_slot;
 return jsonb_build_object(
  'enabled', true,
  'paid', coalesce((select paid from crims_economy.l242_day where user_id=v_user and epoch=v_epoch and day=(clock_timestamp() at time zone 'utc')::date), 0),
  'cap', crims_economy.l242_cap(v_lv)
 );
end $$;

revoke execute on function crims_economy.l242_cap(integer),
 crims_economy.l242_take(uuid, timestamptz, date, integer, numeric),
 crims_economy.l242_cool(uuid, timestamptz, smallint, text, integer),
 crims_economy.l242_card(jsonb, text),
 crims_economy.l242_commit(smallint, uuid, public.saves, jsonb, jsonb, text, jsonb, jsonb),
 crims_economy.l242_apply(smallint, uuid, timestamptz, text, numeric, text)
 from public, anon, authenticated;
revoke execute on function public.l242_transact(smallint, uuid, timestamptz, text, numeric, text),
 public.l242_status(smallint) from public, anon;
grant execute on function public.l242_transact(smallint, uuid, timestamptz, text, numeric, text),
 public.l242_status(smallint) to authenticated;
