-- Lote 242 revisão: o commit devolve patch e removed, e o prêmio segue as regras da revisão.
-- O gate fica no arquivo 06.

create table if not exists crims_economy.l242_play(
 user_id uuid not null,
 epoch timestamptz not null,
 k text not null,
 token uuid not null,
 started_at timestamptz not null default clock_timestamp(),
 stake numeric not null default 0,
 outcome jsonb,
 primary key (user_id, epoch, k)
);

create table if not exists crims_economy.l242_cards(
 pack text not null,
 rar text not null,
 ids text[] not null,
 primary key (pack, rar)
);
insert into crims_economy.l242_cards(pack, rar, ids) values
 ('bas','c',array['f1','f2','f6','a1','a2','n1','n2','s2','l1','l4','sf1','sa1','sn1','sn2','sn3','sl1','sl3']), ('bas','u',array['f3','f5','a4','n3','n4','n5','s1','s3','s5','l3','sf2','sa2','sa3','ss2','sl2']), ('bas','r',array['f4','a3','s4','s6','l2','sf3','ss1']), ('bas','l',array['f7','a5','n6','s7','l5']), ('epi','c',array['f1','f2','f6','a1','a2','n1','n2','s2','l1','l4','sf1','sa1','sn1','sn2','sn3','sl1','sl3']), ('epi','u',array['f3','f5','a4','n3','n4','n5','s1','s3','s5','l3','sf2','sa2','sa3','ss2','sl2']), ('epi','r',array['f4','a3','s4','s6','l2','sf3','ss1']), ('epi','l',array['f7','a5','n6','s7','l5']), ('len','c',array['f1','f2','f6','a1','a2','n1','n2','s2','l1','l4','sf1','sa1','sn1','sn2','sn3','sl1','sl3']), ('len','u',array['f3','f5','a4','n3','n4','n5','s1','s3','s5','l3','sf2','sa2','sa3','ss2','sl2']), ('len','r',array['f4','a3','s4','s6','l2','sf3','ss1']), ('len','l',array['f7','a5','n6','s7','l5']), ('zum','c',array['z1','z2','z3','z4','z5','z6','z7','z8','z9','z10','z11','z12','z13','z14','z15','z16','z17','z18','z19','z20','z21','z22','z23','z24','z25','z49','z50','z51']), ('zum','u',array['z26','z27','z28','z29','z30','z31','z32','z33','z34','z35','z36','z37','z38','z52','z53','z54','z58','z59']), ('zum','r',array['z40','z41','z42','z43','z44','z46','z55','z56','z57']), ('zum','l',array['z39','z45','z47','z48','z60']), ('sam','c',array['sm1','sm2','sm3','sm4','sm5','sm6','sm7','sm8','sm9','sm10','sm11','sm12','sm13','sm14','sm15','sm16','sm17','sm18','sm19','sm20','sm21','sm22','sm23','sm24','sm49','sm50','sm51','sm52']), ('sam','u',array['sm25','sm26','sm27','sm28','sm29','sm30','sm31','sm32','sm33','sm34','sm35','sm36','sm37','sm38','sm53','sm54','sm55','sm58']), ('sam','r',array['sm39','sm40','sm41','sm42','sm43','sm44','sm56','sm57','sm59']), ('sam','l',array['sm45','sm46','sm47','sm48','sm60']), ('rob','c',array['rb1','rb2','rb3','rb4','rb5','rb6','rb7','rb8','rb9','rb10','rb11','rb12','rb13','rb14','rb15','rb16','rb17','rb18','rb19','rb20','rb21','rb22','rb23','rb24','rb49','rb50','rb51','rb52']), ('rob','u',array['rb25','rb26','rb27','rb28','rb29','rb30','rb31','rb32','rb33','rb34','rb35','rb36','rb37','rb38','rb53','rb54','rb55','rb57']), ('rob','r',array['rb39','rb40','rb41','rb42','rb43','rb44','rb56','rb58','rb59']), ('rob','l',array['rb45','rb46','rb47','rb48','rb60'])
on conflict (pack, rar) do update set ids=excluded.ids;

create or replace function crims_economy.l242_pick(p_pack text, p_rar text)
returns text language plpgsql set search_path='' as $$
declare v_ids text[];
begin
 select ids into v_ids from crims_economy.l242_cards where pack=p_pack and rar=p_rar;
 if v_ids is null or array_length(v_ids,1) is null then raise exception 'CD3_L233_ITEM'; end if;
 return v_ids[1+crims_economy.l232_random(array_length(v_ids,1))];
end $$;

create or replace function crims_economy.l242_room(p_user uuid, p_epoch timestamptz, p_day date, p_lv integer)
returns numeric language plpgsql set search_path='' as $$
declare v_paid numeric;
begin
 insert into crims_economy.l242_day(user_id, epoch, day, paid) values (p_user, p_epoch, p_day, 0)
  on conflict (user_id, epoch, day) do nothing;
 select paid into v_paid from crims_economy.l242_day where user_id=p_user and epoch=p_epoch and day=p_day;
 return greatest(0, crims_economy.l242_cap(p_lv)-coalesce(v_paid,0));
end $$;

create or replace function crims_economy.l242_xp(p_data jsonb, p_gain integer)
returns jsonb language plpgsql stable set search_path='' as $$
declare
 v_xp numeric:=crims_economy.l236_n(p_data->>'xp',0)+greatest(0,p_gain);
 v_lv integer:=greatest(1, coalesce(crims_economy.l236_int(p_data->>'lv',1),1));
 v_res numeric:=crims_economy.l236_n(p_data->>'res',0);
 v_budget numeric:=crims_economy.l236_xp_budget(interval '1 hour');
begin
 if p_gain<=0 then return p_data; end if;
 if (crims_economy.l236_total_xp(v_lv, v_xp) - crims_economy.l236_total_xp(greatest(1, coalesce(crims_economy.l236_int(p_data->>'lv',1),1)), crims_economy.l236_n(p_data->>'xp',0))) > v_budget then
  return p_data;
 end if;
 while v_xp >= v_lv*100 loop
  v_xp:=v_xp-v_lv*100; v_lv:=v_lv+1; v_res:=v_res+10;
 end loop;
 return jsonb_set(jsonb_set(jsonb_set(p_data,'{xp}',to_jsonb(v_xp),true),'{lv}',to_jsonb(v_lv),true),'{res}',to_jsonb(v_res),true);
end $$;

create or replace function crims_economy.l242_commit(p_slot smallint, p_request uuid, p_save public.saves, p_data jsonb, p_before jsonb, p_action text, p_args jsonb, p_out jsonb)
returns jsonb language plpgsql set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_vec jsonb;
 v_saved public.saves%rowtype;
 v_affected int;
 v_changed jsonb;
 v_removed jsonb;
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
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into v_changed
  from jsonb_each(v_saved.data::jsonb) x(k,value)
  where value is distinct from p_save.data::jsonb->k and k not in ('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into v_removed
  from jsonb_object_keys(p_save.data::jsonb) x(k)
  where not (v_saved.data::jsonb ? k) and k not in ('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',v_saved.updated_at,'outcome',p_out,'patch',v_changed,'removed',v_removed,'data',v_saved.data);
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
  if coalesce(p_item,'') not in ('rpg','pesca','runa','arco','bau','exp','bball','fight','map','pool','bj','rol','xray','hex','police','army','deliver','dungeon','temple','button') then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=0;
  if p_item in ('pool','bj','rol') then
   v_stake:=crims_economy.l232_amount(p_amount, 100, 1000);
   v_need:=case p_item when 'rol' then v_stake*35 else round(v_stake*0.9,2) end;
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_need then raise exception 'CD3_L238_CAP'; end if;
   v_data:=crims_economy.l232_cash(v_data,'money',-v_stake);
  elsif p_item='fight' then
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < 500 then raise exception 'CD3_L238_CAP'; end if;
   v_data:=crims_economy.l232_cash(v_data,'money',-200);
   v_stake:=200;
  end if;
  insert into crims_economy.l242_play(user_id,epoch,k,token,started_at,stake,outcome)
   values(v_user,v_epoch,p_item,gen_random_uuid(),v_now,v_stake,null)
   on conflict (user_id,epoch,k) do update set token=excluded.token, started_at=excluded.started_at, stake=excluded.stake, outcome=null;
  v_out:=jsonb_build_object('started',p_item,'stake',v_stake);
  return crims_economy.l242_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
 end if;

 if p_action in ('l242_rpg','l242_mini','l242_bball','l242_fight','l242_play','l242_casino') then
  v_key:=case p_action when 'l242_rpg' then 'rpg' when 'l242_bball' then 'bball' when 'l242_fight' then 'fight' when 'l242_mini' then coalesce(p_item,'') else coalesce(p_item,'') end;
  select * into v_play from crims_economy.l242_play where user_id=v_user and epoch=v_epoch and k=v_key for update;
  if not found or v_play.started_at > v_now - interval '3 seconds' then raise exception 'CD3_L233_NOT_READY'; end if;
  delete from crims_economy.l242_play where user_id=v_user and epoch=v_epoch and k=v_key;
 end if;

 if p_action='l242_rpg' then
  v_tier:=least(5, greatest(1, coalesce(crims_economy.l236_int(p_item, 1), 1)));
  if crims_economy.l232_random(100) < 70 then
   v_pay:=least(1500, 300 + 40*v_lv + 80*v_tier); v_xp:=20+10*v_tier; v_win:=true;
  end if;
 elsif p_action='l242_mini' then
  if coalesce(p_item,'') not in ('pesca','runa','arco','bau','exp') then raise exception 'CD3_L233_ITEM'; end if;
  v_pay:=least(1200, 300 + 35*v_lv + crims_economy.l232_random(201)); v_xp:=15; v_win:=true;
 elsif p_action='l242_bball' then
  if crims_economy.l232_random(100) < 55 then v_pay:=least(1500, 800+30*v_lv); v_win:=true; end if;
 elsif p_action='l242_fight' then
  if crims_economy.l232_random(100) < 60 then v_pay:=700; v_win:=true; end if;
  v_profit:=v_pay-200;
 elsif p_action='l242_play' then
  if coalesce(p_item,'') not in ('map','xray','hex','police','army','deliver','dungeon','temple','button') then raise exception 'CD3_L233_ITEM'; end if;
  v_pay:=least(1500, 300+40*v_lv+crims_economy.l232_random(201)); v_xp:=12; v_win:=true;
 elsif p_action='l242_casino' then
  if coalesce(p_item,'') not in ('pool','bj','rol') then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=v_play.stake;
  v_roll:=crims_economy.l232_random(100);
  if p_item='rol' then
   v_win:=v_roll < 47;
   if v_win then v_pay:=v_stake*2; end if;
  else
   v_win:=v_roll < 45;
   if v_win then v_pay:=round(v_stake*1.9,2); end if;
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
  if v_pack not in ('bas','epi','len','zum','sam','rob') then raise exception 'CD3_L233_ITEM'; end if;
  v_stake:=(case v_pack when 'bas' then 50000 when 'epi' then 500000 when 'len' then 5000000 else 800000 end)*v_n;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_stake);
  for v_i in 1..v_n loop
   if v_pack='bas' then
    for v_tier in 1..5 loop
     v_roll:=crims_economy.l232_random(1000);
     v_rar:=case when v_roll<6 then 'l' when v_roll<100 then 'r' when v_roll<400 then 'u' else 'c' end;
     v_card:=crims_economy.l242_pick('bas',v_rar); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    end loop;
   elsif v_pack in ('epi','zum','sam','rob') then
    v_rar:=case when crims_economy.l232_random(100)<case when v_pack='epi' then 8 else 10 end then 'l' else 'r' end;
    v_card:=crims_economy.l242_pick(case when v_pack='epi' then 'bas' else v_pack end, v_rar);
    v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    for v_tier in 1..4 loop
     v_roll:=crims_economy.l232_random(100);
     v_rar:=case when v_roll<3 then 'l' when v_roll<15 then 'r' when v_roll<55 then 'u' else 'c' end;
     v_card:=crims_economy.l242_pick(case when v_pack='epi' then 'bas' else v_pack end, v_rar);
     v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    end loop;
   else
    v_card:=crims_economy.l242_pick('bas','l'); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    v_card:=crims_economy.l242_pick('bas','r'); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    v_card:=crims_economy.l242_pick('bas','r'); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
    for v_tier in 1..2 loop
     v_rar:=case when crims_economy.l232_random(2)=0 then 'u' else 'r' end;
     v_card:=crims_economy.l242_pick('bas',v_rar); v_data:=crims_economy.l242_card(v_data,v_card); v_cards:=v_cards||jsonb_build_array(v_card);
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
   v_pay:=least(1500,500+50*v_tier); v_xp:=20; v_win:=true;
   v_data:=jsonb_set(v_data,'{ch}',to_jsonb(v_tier+1),true);
   v_data:=jsonb_set(v_data,'{res}',to_jsonb(crims_economy.l236_n(v_data->>'res',0)+5),true);
  end if;
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 if p_action in ('l242_fight','l242_casino') then
  if v_profit>0 then
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_profit then raise exception 'CD3_L238_CAP'; end if;
   v_profit:=crims_economy.l242_take(v_user,v_epoch,v_day,v_lv,v_profit);
  end if;
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  v_pay:=greatest(0,v_profit);
 else
  if v_pay>0 then
   if crims_economy.l242_room(v_user,v_epoch,v_day,v_lv) < v_pay then raise exception 'CD3_L238_CAP'; end if;
   v_pay:=crims_economy.l242_take(v_user,v_epoch,v_day,v_lv,v_pay);
   if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  end if;
 end if;
 if v_xp>0 then v_data:=crims_economy.l242_xp(v_data,v_xp); end if;
 v_out:=jsonb_build_object('money',v_pay,'xp',v_xp,'cards',v_cards,'win',v_win,'lost',not v_win and p_action in ('l242_rpg','l242_bball','l242_fight','l242_casino'));
 return crims_economy.l242_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $$;

revoke execute on function crims_economy.l242_pick(text,text),
 crims_economy.l242_room(uuid,timestamptz,date,integer),
 crims_economy.l242_xp(jsonb,integer),
 crims_economy.l242_commit(smallint,uuid,public.saves,jsonb,jsonb,text,jsonb,jsonb),
 crims_economy.l242_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public, anon, authenticated;
revoke all on crims_economy.l242_play, crims_economy.l242_cards from public, anon, authenticated;
