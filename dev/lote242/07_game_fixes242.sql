-- Lote 242 revisão 2: prêmio fixo da briga, vitória de habilidade sem sorteio,
-- fichas com devolução, chaves novas e pacotes que não quebram.
-- O gate fica no arquivo 08.

create or replace function crims_economy.l242_prize(p_kind text, p_lv integer, p_tier integer)
returns numeric language sql immutable set search_path='' as $$
 select case
  when p_kind in ('pesca','runa','arco','bau','exp') then least(1200, 500 + 40 * greatest(0, coalesce(p_lv,1) - 1))
  when p_kind = 'bball' then least(1500, 800 + 30 * greatest(1, coalesce(p_lv,1)))
  when p_kind = 'rpg' then least(1500, 300 + 40 * greatest(1, coalesce(p_lv,1)) + 80 * greatest(1, least(5, coalesce(p_tier,1))))
  when p_kind = 'chest' then 300
  when p_kind = 'mission' then 400
  when p_kind = 'story' then least(1500, 500 + 50 * greatest(1, coalesce(p_tier,1)))
  else least(1500, 300 + 40 * greatest(0, coalesce(p_lv,1) - 1))
 end
$$;

create or replace function crims_economy.l242_pick(p_pack text, p_rar text)
returns text language plpgsql set search_path='' as $$
declare
 v_ids text[];
 v_pack text:=p_pack;
 v_rar text:=p_rar;
 v_n integer;
begin
 if not exists(select 1 from crims_economy.l242_cards where pack=v_pack) then v_pack:='bas'; end if;
 select ids into v_ids from crims_economy.l242_cards where pack=v_pack and rar=v_rar;
 if v_ids is null or coalesce(array_length(v_ids,1),0) < 1 then
  select ids into v_ids from crims_economy.l242_cards where pack=v_pack and rar='c';
 end if;
 if v_ids is null or coalesce(array_length(v_ids,1),0) < 1 then
  select ids into v_ids from crims_economy.l242_cards where pack='bas' and rar='c';
 end if;
 v_n:=coalesce(array_length(v_ids,1),0);
 if v_n < 1 then raise exception 'CD3_L233_ITEM'; end if;
 return v_ids[1 + (crims_economy.l232_random(v_n) % v_n)];
end $$;

create or replace function crims_economy.l242_card(p_data jsonb, p_id text)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
 v_l39 jsonb:=coalesce(p_data->'l39', '{}'::jsonb);
 v_ma jsonb;
 v_col jsonb;
 v_n integer;
begin
 if p_id is null or p_id = '' then return p_data; end if;
 if jsonb_typeof(v_l39) <> 'object' then v_l39:='{}'::jsonb; end if;
 v_ma:=coalesce(v_l39->'ma', '{}'::jsonb);
 if jsonb_typeof(v_ma) <> 'object' then v_ma:='{}'::jsonb; end if;
 v_col:=coalesce(v_ma->'col', '{}'::jsonb);
 if jsonb_typeof(v_col) <> 'object' then v_col:='{}'::jsonb; end if;
 v_n:=coalesce(crims_economy.l236_int(v_col->>p_id, 0), 0)+1;
 v_col:=v_col || jsonb_build_object(p_id, v_n);
 v_ma:=jsonb_set(v_ma, '{col}', v_col, true);
 v_l39:=jsonb_set(v_l39, '{ma}', v_ma, true);
 return jsonb_set(p_data, '{l39}', v_l39, true);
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
 v_need numeric:=0;
 v_day date;
 v_card text;
 v_cards jsonb:='[]'::jsonb;
 v_i integer;
 v_n integer:=1;
 v_roll integer;
 v_stake numeric:=0;
 v_tier integer;
 v_xp integer:=0;
 v_play crims_economy.l242_play%rowtype;
 v_key text;
 v_win boolean:=false;
 v_pack text;
 v_rar text;
 v_profit numeric:=0;
 v_kind text;
 v_bet text;
 v_num integer;
 v_col text;
 v_wait interval;
 v_cool integer;
 v_refund boolean:=false;
 v_item jsonb;
 v_inv jsonb;
 v_idx integer;
 v_price numeric;
 v_arr jsonb;
 v_pc jsonb:='[]'::jsonb;
 v_dc jsonb:='[]'::jsonb;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>80 then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l242_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||v_user::text,0));
 select * into v_save from public.saves where user_id=v_user and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
 select * into v_receipt from crims_economy.l232_receipts where user_id=v_user and request_id=p_request;
 if found then
  if v_receipt.slot<>p_slot or v_receipt.action<>p_action or v_receipt.args<>v_args then raise exception 'CD3_L232_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',v_save.updated_at,'outcome',v_receipt.outcome,'patch','{}'::jsonb,'removed','[]'::jsonb,'data',v_save.data);
 end if;
 if v_save.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001'; end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 v_before:=crims_economy.l231_vector(v_save.data);
 v_data:=v_save.data::jsonb - 'l224journal';
 if v_before is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;
 v_lv:=greatest(1, coalesce(crims_economy.l236_int(v_data->>'lv', 1), 1));
 v_day:=(v_now at time zone 'utc')::date;

 if p_action='l242_start' then
  v_kind:=split_part(coalesce(p_item,''),'|',1);
  v_bet:=nullif(split_part(coalesce(p_item,''),'|',2),'');
  if v_kind not in ('rpg','pesca','runa','arco','bau','exp','bball','fight','map','pool','bj','rol','xray','hex','police','army','deliver','dungeon','temple','button','bank','gates','alien') then raise exception 'CD3_L233_ITEM'; end if;
  select * into v_play from crims_economy.l242_play where user_id=v_user and epoch=v_epoch and k=v_kind for update;
  if found then
   v_out:=jsonb_build_object('started',v_kind,'stake',v_play.stake,'resumed',true,'token',v_play.token);
   return crims_economy.l242_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
  end if;
  v_cool:=case
   when v_kind in ('pool','bj','rol') then 8
   when v_kind='bball' then 45
   when v_kind='fight' then 30
   when v_kind='rpg' then 20
   when v_kind in ('pesca','runa','arco','bau','exp') then 30
   else 12 end;
  perform crims_economy.l242_cool(v_user, v_epoch, 0::smallint, 'start:'||v_kind, v_cool);
  v_stake:=0;
  if v_kind in ('pool','bj','rol') then
   v_stake:=crims_economy.l232_amount(p_amount, 100, 1000);
   if v_kind='rol' then
    if coalesce(v_bet,'r') not in ('r','b','z') then raise exception 'CD3_L233_ITEM'; end if;
    v_need:=case when v_bet='z' then v_stake*35 else v_stake end;
   else
    v_need:=round(v_stake*0.9,2);
   end if;
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_need then raise exception 'CD3_L238_CAP'; end if;
   v_data:=crims_economy.l232_cash(v_data,'money',-v_stake);
  elsif crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < 1 then
   raise exception 'CD3_L238_CAP';
  end if;
  insert into crims_economy.l242_play(user_id,epoch,k,token,started_at,stake,outcome)
   values(v_user,v_epoch,v_kind,gen_random_uuid(),v_now,v_stake,jsonb_build_object('bet',coalesce(v_bet,'r')));
  v_out:=jsonb_build_object('started',v_kind,'stake',v_stake,'resumed',false);
  return crims_economy.l242_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
 end if;

 if p_action in ('l242_rpg','l242_mini','l242_bball','l242_fight','l242_play','l242_casino') then
  v_key:=case p_action when 'l242_rpg' then 'rpg' when 'l242_bball' then 'bball' when 'l242_fight' then 'fight' else split_part(coalesce(p_item,''),'|',1) end;
  select * into v_play from crims_economy.l242_play where user_id=v_user and epoch=v_epoch and k=v_key for update;
  v_wait:=case
   when v_key='bball' then interval '20 seconds'
   when v_key='pool' then interval '8 seconds'
   when v_key='rpg' then interval '5 seconds'
   else interval '3 seconds' end;
  if not found or v_play.started_at > v_now - v_wait then raise exception 'CD3_L233_NOT_READY'; end if;
  delete from crims_economy.l242_play where user_id=v_user and epoch=v_epoch and k=v_key;
 end if;

 if p_action='l242_rpg' then
  v_tier:=least(5, greatest(1, coalesce(crims_economy.l236_int(split_part(coalesce(p_item,''),'|',1), 1), 1)));
  if coalesce(p_amount,1) <> 0 then
   v_pay:=crims_economy.l242_prize('rpg', v_lv, v_tier); v_xp:=20+10*v_tier; v_win:=true;
  end if;
 elsif p_action='l242_mini' then
  if coalesce(p_item,'') not in ('pesca','runa','arco','bau','exp') then raise exception 'CD3_L233_ITEM'; end if;
  if coalesce(p_amount,1) <> 0 then
   v_pay:=crims_economy.l242_prize(p_item, v_lv, 1); v_xp:=15; v_win:=true;
  end if;
 elsif p_action='l242_bball' then
  if coalesce(p_amount,1) <> 0 then
   v_pay:=crims_economy.l242_prize('bball', v_lv, 1); v_win:=true;
  end if;
 elsif p_action='l242_fight' then
  if coalesce(p_amount,1) <> 0 then
   v_pay:=crims_economy.l242_prize('fight', v_lv, 1); v_xp:=10; v_win:=true;
   v_data:=jsonb_set(v_data,'{res}',to_jsonb(crims_economy.l236_n(v_data->>'res',0)+5),true);
  end if;
  v_profit:=v_pay;
 elsif p_action='l242_play' then
  v_kind:=split_part(coalesce(p_item,''),'|',1);
  if v_kind not in ('map','xray','hex','police','army','deliver','dungeon','temple','button','bank','gates','alien') then raise exception 'CD3_L233_ITEM'; end if;
  if coalesce(p_amount,1) <> 0 then
   v_pay:=crims_economy.l242_prize(v_kind, v_lv, 1); v_xp:=12; v_win:=true;
  end if;
 elsif p_action='l242_casino' then
  v_kind:=split_part(coalesce(p_item,''),'|',1);
  if v_kind not in ('pool','bj','rol') then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=v_play.stake;
  if v_kind='pool' then
   v_win:=coalesce(p_amount,0) <> 0;
   if v_win then v_pay:=round(v_stake*1.9,2); end if;
  elsif v_kind='rol' then
   v_bet:=coalesce(v_play.outcome->>'bet','r');
   v_num:=crims_economy.l232_random(37);
   v_col:=case when v_num=0 then 'z' when v_num in (1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36) then 'r' else 'b' end;
   v_win:=v_col=v_bet;
   if v_win then v_pay:=case when v_bet='z' then v_stake*36 else v_stake*2 end; end if;
  else
   v_roll:=crims_economy.l232_random(100);
   v_win:=v_roll < 45;
   if v_win then v_pay:=round(v_stake*1.9,2); end if;
   v_pc:=jsonb_build_array(1+crims_economy.l232_random(13), 1+crims_economy.l232_random(13));
   v_dc:=jsonb_build_array(1+crims_economy.l232_random(13), 1+crims_economy.l232_random(13));
  end if;
  v_profit:=v_pay-v_stake;
 elsif p_action='l242_chest' then
  v_key:='chest:'||v_day::text;
  if exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=0 and k=v_key) then raise exception 'CD3_L242_CLAIMED'; end if;
  insert into crims_economy.l242_cd(user_id,epoch,slot,k,at) values (v_user,v_epoch,0,v_key,v_now);
  v_card:=crims_economy.l242_pick('bas', case when crims_economy.l232_random(100)<30 then 'u' else 'c' end);
  v_data:=crims_economy.l242_card(v_data,v_card);
  v_cards:=jsonb_build_array(v_card);
  v_pay:=300; v_win:=true;
 elsif p_action='l242_pack' then
  v_pack:=split_part(coalesce(p_item,''),'|',1);
  v_n:=greatest(1, least(100, coalesce(crims_economy.l236_int(nullif(split_part(coalesce(p_item,''),'|',2),''),1),1)));
  if v_pack is null or v_pack !~ '^[a-z0-9_]{1,20}$' then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=(case v_pack when 'bas' then 50000 when 'epi' then 500000 when 'len' then 5000000 else 800000 end)*v_n;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_stake);
  for v_i in 1..v_n loop
   if v_pack='bas' then
    for v_tier in 1..5 loop
     v_roll:=crims_economy.l232_random(1000);
     v_rar:=case when v_roll<6 then 'l' when v_roll<100 then 'r' when v_roll<400 then 'u' else 'c' end;
     v_card:=crims_economy.l242_pick('bas',v_rar); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    end loop;
   elsif v_pack='len' then
    v_card:=crims_economy.l242_pick('bas','l'); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    v_card:=crims_economy.l242_pick('bas','r'); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    v_card:=crims_economy.l242_pick('bas','r'); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    for v_tier in 1..2 loop
     v_rar:=case when crims_economy.l232_random(2)=0 then 'u' else 'r' end;
     v_card:=crims_economy.l242_pick('bas',v_rar); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    end loop;
   else
    v_rar:=case when crims_economy.l232_random(100)<case when v_pack='epi' then 8 else 10 end then 'l' else 'r' end;
    v_card:=crims_economy.l242_pick(case when v_pack='epi' then 'bas' else v_pack end, v_rar);
    v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    for v_tier in 1..4 loop
     v_roll:=crims_economy.l232_random(100);
     v_rar:=case when v_roll<3 then 'l' when v_roll<15 then 'r' when v_roll<55 then 'u' else 'c' end;
     v_card:=crims_economy.l242_pick(case when v_pack='epi' then 'bas' else v_pack end, v_rar);
     v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    end loop;
   end if;
  end loop;
 elsif p_action='l242_mission' then
  if coalesce(p_item,'') not in ('0','1','2') then raise exception 'CD3_L233_ITEM'; end if;
  v_key:='mission:'||v_day::text||':'||p_item;
  if exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=0 and k=v_key) then raise exception 'CD3_L242_CLAIMED'; end if;
  insert into crims_economy.l242_cd(user_id,epoch,slot,k,at) values (v_user,v_epoch,0,v_key,v_now);
  v_pay:=400; v_win:=true;
  v_data:=jsonb_set(v_data,'{l39,ma,rp}', to_jsonb(coalesce(crims_economy.l236_n(v_data#>>'{l39,ma,rp}',0),0)+8), true);
 elsif p_action='l242_story' then
  v_tier:=coalesce(crims_economy.l236_int(p_item,-1),-1);
  if v_tier<1 or v_tier>20 then raise exception 'CD3_L233_ITEM'; end if;
  if coalesce(crims_economy.l236_int(v_data->>'ch',0),0)<>v_tier then raise exception 'CD3_L233_NOT_READY'; end if;
  v_key:='story:'||v_tier::text;
  if exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=0 and k=v_key) then
   v_data:=jsonb_set(v_data,'{ch}',to_jsonb(v_tier+1),true); v_pay:=0;
  else
   insert into crims_economy.l242_cd(user_id,epoch,slot,k,at) values (v_user,v_epoch,0,v_key,v_now);
   v_pay:=crims_economy.l242_prize('story', v_lv, v_tier); v_xp:=20; v_win:=true;
   v_data:=jsonb_set(v_data,'{ch}',to_jsonb(v_tier+1),true);
   v_data:=jsonb_set(v_data,'{res}',to_jsonb(crims_economy.l236_n(v_data->>'res',0)+5),true);
   if v_tier=4 then
    v_arr:=coalesce(v_data->'v','[]'::jsonb);
    if jsonb_typeof(v_arr)='array' and not v_arr @> '"c2"'::jsonb then v_data:=jsonb_set(v_data,'{v}',v_arr||'"c2"'::jsonb,true); end if;
   elsif v_tier=9 then
    v_arr:=coalesce(v_data->'w','[]'::jsonb);
    if jsonb_typeof(v_arr)='array' and not v_arr @> '"fuz"'::jsonb then v_data:=jsonb_set(v_data,'{w}',v_arr||'"fuz"'::jsonb,true); end if;
   elsif v_tier=14 then
    v_arr:=coalesce(v_data->'v','[]'::jsonb);
    if jsonb_typeof(v_arr)='array' and not v_arr @> '"c5"'::jsonb then v_data:=jsonb_set(v_data,'{v}',v_arr||'"c5"'::jsonb,true); end if;
   elsif v_tier=19 then
    v_arr:=coalesce(v_data->'w','[]'::jsonb);
    if jsonb_typeof(v_arr)='array' and not v_arr @> '"rpg"'::jsonb then v_data:=jsonb_set(v_data,'{w}',v_arr||'"rpg"'::jsonb,true); end if;
    v_arr:=coalesce(v_data->'v','[]'::jsonb);
    if jsonb_typeof(v_arr)='array' and not v_arr @> '"c6"'::jsonb then v_data:=jsonb_set(v_data,'{v}',v_arr||'"c6"'::jsonb,true); end if;
   end if;
  end if;
 elsif p_action='l242_sell' then
  v_inv:=coalesce(v_data#>'{rpg,inventory}','[]'::jsonb);
  if jsonb_typeof(v_inv)<>'array' then raise exception 'CD3_L233_ITEM'; end if;
  v_idx:=-1;
  for v_i in 0..greatest(jsonb_array_length(v_inv)-1,-1) loop
   if v_inv->v_i->>'id' = p_item then v_idx:=v_i; v_item:=v_inv->v_i; exit; end if;
  end loop;
  if v_idx<0 then raise exception 'CD3_L233_ITEM'; end if;
  v_price:=least(400, greatest(20, round(coalesce(crims_economy.l236_n(v_item->>'price',0),0)*0.4, 2)));
  if v_price<=0 then v_price:=40; end if;
  v_inv:=v_inv - v_idx;
  v_data:=jsonb_set(v_data,'{rpg,inventory}',v_inv,true);
  v_pay:=v_price; v_win:=true;
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 if p_action='l242_casino' then
  if v_profit>0 and crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_profit then
   v_refund:=true;
   v_pay:=v_stake;
   v_profit:=0;
   v_win:=false;
  elsif v_profit>0 then
   v_profit:=crims_economy.l242_take(v_user,v_epoch,v_day,v_lv,v_profit);
   v_pay:=v_stake+v_profit;
  end if;
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  v_pay:=case when v_refund then 0 else greatest(0, v_pay-v_stake) end;
 elsif p_action='l242_fight' then
  if v_pay>0 then
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_pay then raise exception 'CD3_L238_CAP'; end if;
   v_pay:=crims_economy.l242_take(v_user,v_epoch,v_day,v_lv,v_pay);
   if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  end if;
 else
  if v_pay>0 then
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_pay then
    if p_action in ('l242_rpg','l242_mini','l242_bball','l242_play') and coalesce(v_play.stake,0)>0 then
     v_data:=crims_economy.l232_cash(v_data,'money',v_play.stake);
     v_refund:=true; v_pay:=0; v_win:=false;
    else
     raise exception 'CD3_L238_CAP';
    end if;
   else
    v_pay:=crims_economy.l242_take(v_user,v_epoch,v_day,v_lv,v_pay);
    if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
   end if;
  end if;
 end if;
 if v_xp>0 and not v_refund then v_data:=crims_economy.l242_xp(v_data,v_xp); end if;
 v_out:=jsonb_build_object(
  'money',v_pay,'xp',case when v_refund then 0 else v_xp end,'cards',v_cards,'win',v_win,
  'lost',not v_win and not v_refund and p_action in ('l242_rpg','l242_bball','l242_fight','l242_casino','l242_mini','l242_play'),
  'refund',v_refund,'stake',coalesce(v_stake,0),
  'wheel',v_num,'color',v_col,'cards_p',v_pc,'cards_d',v_dc
 );
 return crims_economy.l242_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $$;

create or replace function public.l242_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
 v_lv integer:=1;
 v_day date:=(clock_timestamp() at time zone 'utc')::date;
begin
 if v_user is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if not crims_economy.l242_on() then return jsonb_build_object('enabled', false); end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 select greatest(1, coalesce(lv,1)) into v_lv from public.saves where user_id=v_user and slot=p_slot;
 return jsonb_build_object(
  'enabled', true,
  'paid', coalesce((select paid from crims_economy.l242_day where user_id=v_user and epoch=v_epoch and day=v_day), 0),
  'cap', crims_economy.l242_cap(v_lv),
  'chest', exists(select 1 from crims_economy.l242_cd where user_id=v_user and epoch=v_epoch and slot=0 and k='chest:'||v_day::text),
  'day', v_day,
  'fight', crims_economy.l242_prize('fight', v_lv, 1),
  'mini', crims_economy.l242_prize('pesca', v_lv, 1),
  'play', crims_economy.l242_prize('map', v_lv, 1),
  'bball', crims_economy.l242_prize('bball', v_lv, 1)
 );
end $$;

revoke execute on function crims_economy.l242_prize(text,integer,integer),
 crims_economy.l242_pick(text,text),
 crims_economy.l242_card(jsonb,text),
 crims_economy.l242_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public, anon, authenticated;
revoke execute on function public.l242_status(smallint) from public, anon;
grant execute on function public.l242_status(smallint) to authenticated;
