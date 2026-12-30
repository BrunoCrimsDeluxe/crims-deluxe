-- Compatibility: previous endpoints still return existing receipts, but cannot settle new unverified hands.
CREATE OR REPLACE FUNCTION crims_economy.l238_apply(p_slot smallint, p_request uuid, p_revision timestamp with time zone, p_action text, p_amount numeric, p_item text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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
 v_pac crims_economy.l238_pac%rowtype;
 v_youth crims_economy.l238_youth%rowtype;
 v_lux crims_economy.l238_luxury%rowtype;
 v_cost numeric;
 v_income numeric:=0;
 v_cards int;
 v_pc numeric;
 v_prize numeric;
 v_crime int;
 v_lo numeric;
 v_hi numeric;
 v_chance numeric;
 v_roll int;
 v_pay numeric;
 v_need int;
 v_lv int;
 v_stake numeric;
 v_profit numeric;
 v_day date;
 v_restart_h numeric;
 v_last timestamptz;
 v_seed jsonb;
 v_pres int;
 v_result text;
 v_cd numeric;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>80 then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l238_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||v_user::text,0));
 select * into v_save from public.saves where user_id=v_user and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
 select * into v_receipt from crims_economy.l232_receipts where user_id=v_user and request_id=p_request;
 if found then
  if v_receipt.slot<>p_slot or v_receipt.action<>p_action or v_receipt.args<>v_args then raise exception 'CD3_L232_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',v_save.updated_at,'receipt_revision',v_receipt.revision,'outcome',v_receipt.outcome,'data',v_save.data);
 end if;
 -- Legacy Paciência requests may retrieve their old receipt, never start or settle a fresh old hand.
 if p_action in ('l238_pac_start','l238_pac_recycle','l238_pac_end','l238_pac_abort') then raise exception 'CD3_L244_UPGRADE';end if;
 if p_action='l244_ach' and (not crims_economy.l241_on() or p_item is null or p_item not in ('cr1','cr25','job50')) then raise exception 'CD3_L233_ITEM';end if;
 if v_save.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001'; end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 v_before:=crims_economy.l231_vector(v_save.data);
 v_data:=v_save.data::jsonb-'l224journal';
 if v_before is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;
 v_lv:=coalesce((select p.lv from crims_economy.l236_progress p where p.user_id=v_user and p.slot=p_slot), (v_data->>'lv')::int, 1);

 if p_action='l238_club_match' then
  v_result:=coalesce(p_item,'');
  if v_result not in ('win','draw','loss') then raise exception 'CD3_L233_ITEM'; end if;
  if v_lv<1 then raise exception 'CD3_L238_LEVEL'; end if;
  v_cd:=coalesce((select amount from crims_economy.l238_caps where k='club_cd_sec'),20);
  if exists(select 1 from crims_economy.l238_usage where user_id=v_user and epoch=v_epoch and k='club_match:cd' and window_start+make_interval(secs=>v_cd::int)>v_now) then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  perform crims_economy.l238_take(v_user,v_epoch,'club_match',false);
  insert into crims_economy.l238_usage(user_id,epoch,k,window_start,n) values(v_user,v_epoch,'club_match:cd',v_now,1)
   on conflict(user_id,epoch,k) do update set window_start=v_now, n=1;
  v_prize:=case v_result when 'win' then 1500+crims_economy.l232_random(2001) when 'draw' then 500+crims_economy.l232_random(501) else 0 end;
  if v_prize>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_prize); end if;
  v_out:=jsonb_build_object('prize',v_prize,'result',v_result);

 elsif p_action='l238_crime' then
  v_crime:=coalesce(p_item,'0')::int;
  if v_crime<0 or v_crime>11 then raise exception 'CD3_L233_ITEM'; end if;
  if crims_economy.l241_on() then
   v_crime:=case v_crime when 0 then 0 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 0 when 5 then 1 when 6 then 2 when 7 then 3 when 8 then 4 when 9 then 5 else 6 end;
  end if;
  v_need:=case v_crime when 0 then 1 when 1 then 2 when 2 then 4 when 3 then 8 when 4 then 1 when 5 then 2 when 6 then 3 when 7 then 5 when 8 then 6 when 9 then 7 when 10 then 10 else 14 end;
  if crims_economy.l241_on() then
   v_need:=case v_crime when 0 then 1 when 1 then 2 when 2 then 4 when 3 then 6 when 4 then 9 when 5 then 12 else 15 end;
  end if;
  if v_lv<v_need then raise exception 'CD3_L238_LEVEL'; end if;
  v_pres:=coalesce((select p.pres from crims_economy.l236_progress p where p.user_id=v_user and p.slot=p_slot),0);
  if not crims_economy.l241_on() and v_pres < (case when v_crime=0 or v_crime=1 then 0 when v_crime=2 or v_crime=3 or v_crime=4 then 2 else 3 end) then raise exception 'CD3_L238_PRESTIGE'; end if;
  if exists(select 1 from crims_economy.l238_usage where user_id=v_user and epoch=v_epoch and k='crime:cd:'||v_crime and window_start+interval '20 seconds'>v_now) then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  perform crims_economy.l238_take(v_user,v_epoch,'crime',true);
  perform crims_economy.l238_take(v_user,v_epoch,'crime',false);
  insert into crims_economy.l238_usage(user_id,epoch,k,window_start,n) values(v_user,v_epoch,'crime:cd:'||v_crime,v_now,1)
   on conflict(user_id,epoch,k) do update set window_start=v_now, n=1;
  if crims_economy.l241_on() then
   v_lo:=case v_crime when 0 then 600 when 1 then 1200 when 2 then 2500 when 3 then 4000 when 4 then 6000 when 5 then 9000 else 12000 end;
   v_hi:=case v_crime when 0 then 1000 when 1 then 2000 when 2 then 4000 when 3 then 6500 when 4 then 10000 when 5 then 15000 else 20000 end;
   v_chance:=case v_crime when 0 then 75 when 1 then 65 when 2 then 60 when 3 then 55 when 4 then 50 when 5 then 45 else 40 end;
  else
   if coalesce((select paid from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='crpay' and k=(v_now at time zone 'utc')::date::text),0)>=50000 then
    raise exception 'CD3_L238_CAP';
   end if;
   v_lo:=case v_crime when 0 then 200 when 1 then 800 when 2 then 2000 when 3 then 10000 when 4 then 120 when 5 then 600 when 6 then 1500 when 7 then 2500 when 8 then 4000 when 9 then 7000 when 10 then 15000 else 32000 end;
   v_hi:=case v_crime when 0 then 400 when 1 then 1600 when 2 then 4000 when 3 then 20000 when 4 then 300 when 5 then 1400 when 6 then 3200 when 7 then 5200 when 8 then 8500 when 9 then 15000 when 10 then 32000 else 65000 end;
   v_chance:=case v_crime when 0 then 75 when 1 then 60 when 2 then 50 when 3 then 35 when 4 then 82 when 5 then 65 when 6 then 58 when 7 then 50 when 8 then 55 when 9 then 40 when 10 then 32 else 25 end;
  end if;
  v_roll:=crims_economy.l232_random(100);
  if v_roll<v_chance then
   v_income:=v_lo+crims_economy.l232_random((v_hi-v_lo+1)::int);
   if crims_economy.l241_on() then
    v_income:=least(v_income, greatest(0, coalesce((select crime_cap from crims_economy.l241_config where id=1),60000) - coalesce((select paid from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='crpay' and k=(v_now at time zone 'utc')::date::text),0)));
   elsif coalesce((select sum(paid) from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='crpay' and k=(v_now at time zone 'utc')::date::text),0)+v_income>50000 then
    raise exception 'CD3_L238_CAP';
   end if;
   if v_income>0 then
    insert into crims_economy.l238_once(user_id,epoch,kind,k,paid)
     values(v_user,v_epoch,'crpay',(v_now at time zone 'utc')::date::text,v_income)
     on conflict(user_id,epoch,kind,k) do update set paid=crims_economy.l238_once.paid+excluded.paid;
    v_data:=crims_economy.l232_cash(v_data,'money',v_income);
   end if;
   v_out:=jsonb_build_object('ok',true,'money',v_income,'fine',0,'jail',0,'crime',v_crime,'energy',case v_crime when 0 then 8 when 1 then 15 when 2 then 20 when 3 then 35 when 4 then 6 when 5 then 12 when 6 then 18 else 22 end,'xp',case when crims_economy.l241_on() then case v_crime when 0 then 25 when 1 then 40 when 2 then 55 when 3 then 70 when 4 then 90 when 5 then 110 else 130 end else case v_crime when 0 then 16 when 1 then 30 when 2 then 40 when 3 then 70 when 4 then 12 when 5 then 24 when 6 then 36 when 7 then 44 when 8 then 50 when 9 then 60 when 10 then 80 else 100 end end);
  else
   v_cost:=0;
   if crims_economy.l232_random(100)<45 then
    v_cost:=least(coalesce(crims_economy.safe_num(v_data->>'money'),0),500);
    if v_cost>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_cost); end if;
    v_out:=jsonb_build_object('ok',false,'fine',v_cost,'jail',20,'crime',v_crime,'energy',8,'xp',0);
   else
    v_out:=jsonb_build_object('ok',false,'fine',0,'jail',0,'hurt',1,'crime',v_crime,'energy',8,'xp',0);
   end if;
  end if;

 elsif p_action='l238_tut' then
  v_pay:=case p_item when 'wk' then 200 when 'cr' then 300 when 'biz' then 400 when 'gym' then 300 when 'job' then 300 when 'org' then 400 when 'hero' then 400 when 'tr' then 300 when 'npc' then 400 else 0 end;
  if v_pay<=0 then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='tut' and k=p_item) then raise exception 'CD3_L233_NOT_READY'; end if;
  if coalesce((select sum(paid) from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='tut'),0)+v_pay>3000 then raise exception 'CD3_L238_CAP'; end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(v_user,v_epoch,'tut',p_item,v_pay);
  v_data:=crims_economy.l232_cash(v_data,'money',v_pay);
  v_out:=jsonb_build_object('tut',p_item,'money',v_pay);

 elsif p_action in ('l238_ach','l244_ach') then
  if p_item='casa' then raise exception 'CD3_L233_ITEM'; end if;
  if crims_economy.l241_on() then
   v_pay:=crims_economy.l241_ach_pay(p_item, v_data, v_lv);
  else
   v_pay:=case p_item when 'cr1' then 1000 when 'lv5' then 2000 when 'lv10' then 5000 when 'bj5' then 1500 else 0 end;
  end if;
  if v_pay<=0 or (not crims_economy.l241_on() and v_pay>5000) then raise exception 'CD3_L233_ITEM'; end if;
  if not crims_economy.l241_on() and p_item='lv5' and v_lv<5 then raise exception 'CD3_L238_LEVEL'; end if;
  if not crims_economy.l241_on() and p_item='lv10' and v_lv<10 then raise exception 'CD3_L238_LEVEL'; end if;
  if not crims_economy.l241_on() and p_item='cr1' and coalesce((v_data#>>'{st,cr}')::int,0)<1 then raise exception 'CD3_L238_ACH'; end if;
  if not crims_economy.l241_on() and p_item='bj5' and coalesce((v_data#>>'{st,bj}')::int,0)<5 then raise exception 'CD3_L238_ACH'; end if;
  if crims_economy.l241_on() and coalesce((select hits from crims_economy.l241_day where user_id=v_user and epoch=v_epoch and slot=p_slot and day=(v_now at time zone 'utc')::date and k='ach'),0)+v_pay > coalesce((select ach_cap from crims_economy.l241_config where id=1),50000) then
   raise exception 'CD3_L238_CAP';
  end if;
  if exists(select 1 from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='ach' and k=p_item) then raise exception 'CD3_L233_NOT_READY'; end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(v_user,v_epoch,'ach',p_item,v_pay);
  if crims_economy.l241_on() then
   insert into crims_economy.l241_day(user_id,epoch,slot,day,k,hits) values(v_user,v_epoch,p_slot,(v_now at time zone 'utc')::date,'ach',v_pay)
    on conflict(user_id,epoch,slot,day,k) do update set hits=crims_economy.l241_day.hits+excluded.hits;
  end if;
  v_data:=crims_economy.l232_cash(v_data,'money',v_pay);
  v_out:=jsonb_build_object('ach',p_item,'money',v_pay);

 elsif p_action='l238_pac_start' then
  v_cost:=crims_economy.l232_amount(p_amount,100,10000);
  perform crims_economy.l238_take(v_user,v_epoch,'pac',false);
  select * into v_pac from crims_economy.l238_pac where user_id=v_user and epoch=v_epoch;
  if found and v_pac.done_at is null then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  insert into crims_economy.l238_pac(user_id,epoch,slot,bet,paid,pass,started_at)
   values(v_user,v_epoch,p_slot,v_cost,0,1,v_now)
   on conflict(user_id,epoch) do update set slot=excluded.slot,bet=excluded.bet,paid=0,pass=1,started_at=v_now,done_at=null,cards=null,payout=0;
  v_out:=jsonb_build_object('bet',v_cost,'recycle',round(v_cost*0.10,2),'mode_pc',0.15);

 elsif p_action='l238_pac_recycle' then
  select * into v_pac from crims_economy.l238_pac where user_id=v_user and epoch=v_epoch and slot=p_slot;
  if not found or v_pac.done_at is not null then raise exception 'CD3_L233_NOT_READY'; end if;
  v_cost:=greatest(1,round(v_pac.bet*0.10*v_pac.pass,2));
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  update crims_economy.l238_pac set paid=crims_economy.l238_pac.paid+v_cost, pass=crims_economy.l238_pac.pass+1
   where user_id=v_user and epoch=v_epoch;
  v_out:=jsonb_build_object('cost',v_cost,'pass',v_pac.pass+1,'next',greatest(1,round(v_pac.bet*0.10*(v_pac.pass+1),2)));

 elsif p_action='l238_pac_abort' then
  select * into v_pac from crims_economy.l238_pac where user_id=v_user and epoch=v_epoch and slot=p_slot;
  if not found or v_pac.done_at is not null then raise exception 'CD3_L233_NOT_READY'; end if;
  update crims_economy.l238_pac set done_at=v_now, cards=0, payout=0 where user_id=v_user and epoch=v_epoch;
  v_out:=jsonb_build_object('aborted',true,'money',0);

 elsif p_action='l238_pac_end' then
  select * into v_pac from crims_economy.l238_pac where user_id=v_user and epoch=v_epoch and slot=p_slot;
  if not found or v_pac.done_at is not null then raise exception 'CD3_L233_NOT_READY'; end if;
  if v_pac.started_at+interval '60 seconds'>v_now then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_cards:=greatest(0,least(52,coalesce(p_amount,0)::int));
  v_pc:=case when p_item='3' then 0.20 else 0.15 end;
  v_stake:=v_pac.bet+v_pac.paid;
  -- Sensação original 15/20% por carta, teto de 2× o custo total numa vitória cheia, proporcional abaixo.
  v_income:=least(round(v_pac.bet*v_pc*v_cards,2), round(v_stake*2*(v_cards/52.0),2));
  v_day:=(v_now at time zone 'utc')::date;
  insert into crims_economy.l238_profit(user_id,epoch,day,profit) values(v_user,v_epoch,v_day,0)
   on conflict (user_id,epoch,day) do nothing;
  select profit into v_profit from crims_economy.l238_profit where user_id=v_user and epoch=v_epoch and day=v_day for update;
  if v_income-v_stake>0 and v_profit+(v_income-v_stake)>coalesce((select amount from crims_economy.l238_caps where k='pac_profit'),30000) then
   v_income:=v_stake+greatest(0, coalesce((select amount from crims_economy.l238_caps where k='pac_profit'),30000)-v_profit);
  end if;
  if v_income>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_income); end if;
  update crims_economy.l238_pac set done_at=v_now, cards=v_cards, payout=v_income where user_id=v_user and epoch=v_epoch;
  update crims_economy.l238_profit set profit=crims_economy.l238_profit.profit+greatest(0,v_income-v_stake)
   where user_id=v_user and epoch=v_epoch and day=v_day;
  v_out:=jsonb_build_object('cards',v_cards,'money',v_income,'bet',v_pac.bet,'paid',v_pac.paid,'stake',v_stake);

 elsif p_action='l238_youth_scout' then
  v_cost:=25000;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  insert into crims_economy.l238_youth(id,user_id,epoch,slot,name,cost,bought_at)
   values(gen_random_uuid(),v_user,v_epoch,p_slot,coalesce(nullif(p_item,''),'Jovem'),v_cost,v_now)
   returning * into v_youth;
  v_out:=jsonb_build_object('id',v_youth.id,'cost',v_cost,'sale',round(v_cost*0.70,2),'ready_at',v_now+interval '20 minutes');

 elsif p_action='l238_youth_buy' then
  v_cost:=crims_economy.l232_amount(p_amount,1000,500000);
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  insert into crims_economy.l238_youth(id,user_id,epoch,slot,name,cost,bought_at)
   values(gen_random_uuid(),v_user,v_epoch,p_slot,coalesce(nullif(p_item,''),'Jovem'),v_cost,v_now)
   returning * into v_youth;
  v_out:=jsonb_build_object('id',v_youth.id,'cost',v_cost,'sale',round(v_cost*0.70,2),'ready_at',v_now+interval '20 minutes');

 elsif p_action='l238_youth_sell' then
  select * into v_youth from crims_economy.l238_youth
   where user_id=v_user and epoch=v_epoch and slot=p_slot and sold_at is null
     and (p_item is null or id::text=p_item or name=p_item)
   order by bought_at limit 1 for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_youth.bought_at+interval '20 minutes'>v_now then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_income:=round(v_youth.cost*0.70,2);
  v_data:=crims_economy.l232_cash(v_data,'money',v_income);
  update crims_economy.l238_youth set sold_at=v_now, sale=v_income where id=v_youth.id;
  v_out:=jsonb_build_object('id',v_youth.id,'money',v_income,'cost',v_youth.cost);

 elsif p_action='l238_guitar' then
  if v_lv<1 then raise exception 'CD3_L238_LEVEL'; end if;
  if exists(select 1 from crims_economy.l238_usage where user_id=v_user and epoch=v_epoch and k='guitar:cd' and window_start+interval '10 seconds'>v_now) then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  perform crims_economy.l238_take(v_user,v_epoch,'guitar',true);
  perform crims_economy.l238_take(v_user,v_epoch,'guitar',false);
  insert into crims_economy.l238_usage(user_id,epoch,k,window_start,n) values(v_user,v_epoch,'guitar:cd',v_now,1)
   on conflict(user_id,epoch,k) do update set window_start=v_now, n=1;
  -- Diploma de músico vem do save; o cliente não escolhe o valor.
  v_income:=case when crims_economy.l241_on() then 500 when coalesce(v_data#>'{job,cur}','[]'::jsonb) ? 'mus' then 10000 else 2000 end;
  if coalesce((select sum(o.paid) from crims_economy.l238_once o where o.user_id=v_user and o.epoch=v_epoch and o.kind='guitar' and o.at::date=(v_now at time zone 'utc')::date),0)+v_income>(case when crims_economy.l241_on() then coalesce((select guitar_cap from crims_economy.l241_config where id=1),15000) else 30000 end) then
   raise exception 'CD3_L238_CAP';
  end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(v_user,v_epoch,'guitar',to_char(v_now,'YYYYMMDDHH24MISSMS'),v_income);
  v_data:=crims_economy.l232_cash(v_data,'money',v_income);
  v_out:=jsonb_build_object('money',v_income);

 elsif p_action='l238_luxury' then
  select * into v_lux from crims_economy.l238_luxury where k=p_item;
  if v_lux.k is null then raise exception 'CD3_L233_ITEM'; end if;
  if v_lv<10 then raise exception 'CD3_L238_LEVEL'; end if;
  if exists(select 1 from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='lux' and k=p_item) then raise exception 'CD3_L232_LIMIT'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_lux.price);
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(v_user,v_epoch,'lux',p_item,v_lux.price);
  v_data:=jsonb_set(v_data,'{l238lux}',coalesce(v_data->'l238lux','{}'::jsonb)||jsonb_build_object(p_item,true),true);
  v_out:=jsonb_build_object('item',p_item,'cost',v_lux.price,'label',v_lux.label);

 elsif p_action='l238_restart' then
  v_restart_h:=coalesce((select amount from crims_economy.l238_caps where k='restart_hours'),24);
  select last_at into v_last from crims_economy.l238_restart where user_id=v_user;
  if v_last is not null and v_last+make_interval(hours=>v_restart_h::int)>v_now then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_pres:=coalesce((select p.pres from crims_economy.l236_progress p where p.user_id=v_user and p.slot=p_slot), (v_data->>'pres')::int, 0);
  -- Reinício do slot: R$ 5.000. Preserva l51r/l53a e o prestígio conferido. Nível volta a 1 no dia 1.
  -- Zera CCoin e negócios/fábricas/estoque verificados deste slot. Limites anti-farm da conta permanecem.
  delete from crims_economy.l233_batch where user_id=v_user and slot=p_slot;
  delete from crims_economy.l233_stock where user_id=v_user and slot=p_slot;
  delete from crims_economy.l233_asset where user_id=v_user and slot=p_slot;
  delete from crims_economy.l232_cdb where user_id=v_user and slot=p_slot;
  delete from crims_economy.l232_fii where user_id=v_user and slot=p_slot;
  delete from crims_economy.l232_stock where user_id=v_user and slot=p_slot;
  delete from crims_economy.l232_lot_ticket where user_id=v_user and slot=p_slot;
  delete from public.bolsa_pos where user_id=v_user;
  delete from crims_economy.l238_youth where user_id=v_user and slot=p_slot;
  v_seed:=jsonb_build_object(
   'money',5000,'bank',0,'loan',0,'day',1,'lv',1,'xp',0,'pres',v_pres,'mult',1,
   'hp',100,'en',100,'hu',100,'th',100,'res',0,'heat',0,'jail',0,'hosp',0,
   'cdb','[]'::jsonb,'fii',jsonb_build_object('principal',0,'earned',0,'lastPaidDay',1),
   'l82',jsonb_build_object('cc',0,'ccu','0'),
   'l214ver',238,'last',(extract(epoch from v_now)*1000)::bigint,
   'l238r',to_char(v_now,'YYYYMMDDHH24MISS'),
   'log',jsonb_build_array('Reinício confirmado pelo servidor. Saldo inicial R$ 5.000.')
  );
  v_seed:=jsonb_set(v_seed,'{l215s}',v_seed->'last',true);
  if v_data ? 'l51r' then v_seed:=jsonb_set(v_seed,'{l51r}',v_data->'l51r',true); end if;
  if v_data ? 'l53a' then v_seed:=jsonb_set(v_seed,'{l53a}',v_data->'l53a',true); end if;
  v_data:=v_seed;
  insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
   values(v_user,p_slot,v_pres,1,0,v_pres,1,v_now)
   on conflict(user_id,slot) do update set lv=1, xp=0, seen_at=v_now;
  insert into crims_economy.l238_restart(user_id,last_at,n) values(v_user,v_now,1)
   on conflict(user_id) do update set last_at=v_now, n=crims_economy.l238_restart.n+1;
  v_out:=jsonb_build_object('money',5000,'restart',true,'pres',v_pres,'lv',1);
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 return crims_economy.l238_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $function$;

CREATE OR REPLACE FUNCTION crims_economy.l241_ach_pay(p_item text, p_data jsonb, p_lv integer)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare
 v_cr int:=0; e timestamptz:=crims_economy.l232_reset_at(auth.uid());
 v_jobs numeric:=0;
begin
 select count(*) into v_cr from crims_economy.l232_receipts where user_id=auth.uid() and action='l238_crime' and outcome->>'ok'='true' and at>=e;
 select coalesce(sum(xp),0) into v_jobs from crims_economy.l233_job_xp where user_id=auth.uid() and epoch=e;
 if p_item='cr1' and v_cr>=1 then return 500; end if;
 if p_item='cr25' and v_cr>=25 then return 2000; end if;
 if p_item='lv5' and p_lv>=5 then return 1000; end if;
 if p_item='lv10' and p_lv>=10 then return 2500; end if;
 if p_item='lv20' and p_lv>=20 then return 4000; end if;
 if p_item='lv30' and p_lv>=30 then return 6000; end if;
 if p_item='job50' and v_jobs>=50 then return 1500; end if;
 return 0;
end $function$;

CREATE OR REPLACE FUNCTION public.economy_transact(p_slot smallint, p_request uuid, p_revision timestamp with time zone, p_action text, p_amount numeric DEFAULT NULL::numeric, p_item text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_action='l244_ach' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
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
end $function$;

CREATE OR REPLACE FUNCTION crims_economy.l243_reconcile(p_user uuid, p_slot smallint)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 select jsonb_build_object('slot',s.slot,'revision',s.updated_at,'last_ledger',b.revision,
 'in_sync',coalesce(crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver)=b.after_state,false),
 'official',crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver),
 'status',case when crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver)=b.after_state then 'reconciled'
 when crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver) is null and s.day=1 and s.lv=1 and s.data::jsonb ? 'l51r' and exists(select 1 from public.adm_cmd c where c.alvo=s.user_id and c.path='l51_reset' and c.v#>>'{}'=s.data::jsonb->>'l51r') then 'reset_seed'
 else 'review' end,
 'proven_batches',(select count(*) from crims_economy.l243_proof p join crims_economy.ledger224_batches x on x.id=p.batch_id where x.user_id=s.user_id and x.slot=s.slot and p.coverage in ('server_calculated','admin_verified')),
 'partial_batches',(select count(*) from crims_economy.l243_proof p join crims_economy.ledger224_batches x on x.id=p.batch_id where x.user_id=s.user_id and x.slot=s.slot and p.coverage='bounded_client_input'),
 'unlinked_batches',(select count(*) from crims_economy.ledger224_batches x left join crims_economy.l243_proof p on p.batch_id=x.id where x.user_id=s.user_id and x.slot=s.slot and x.action='update' and p.batch_id is null),
 'rejections',(select count(*) from crims_economy.l231_rejections x where x.user_id=s.user_id and x.slot=s.slot))
 from public.saves s left join lateral(select x.after_state,x.revision from crims_economy.ledger224_batches x where x.user_id=s.user_id and x.slot=s.slot and x.after_state is not null order by x.id desc limit 1)b on true
 where s.user_id=p_user and s.slot=p_slot
$function$;

