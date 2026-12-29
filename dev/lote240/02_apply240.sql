-- Lote 240: cada crédito passa por permit L232. Empréstimo trava as duas contas na mesma transação.

create or replace function crims_economy.l240_mint(p_user uuid,p_epoch timestamptz,p_slot smallint,p_day date,p_want numeric)
returns numeric language plpgsql set search_path='' as $$
declare
 v_cap numeric:=coalesce((select mint_cap from crims_economy.l240_config where id=1),400000);
 v_paid numeric;
 v_room numeric;
 v_give numeric;
begin
 if p_want is null or p_want<=0 then return 0; end if;
 select paid into v_paid from crims_economy.l240_mint_day where user_id=p_user and epoch=p_epoch and slot=p_slot and day=p_day;
 v_paid:=coalesce(v_paid,0);
 v_room:=greatest(0,v_cap-v_paid);
 v_give:=least(p_want,v_room);
 if v_give>0 then
  insert into crims_economy.l240_mint_day(user_id,epoch,slot,day,paid) values(p_user,p_epoch,p_slot,p_day,v_give)
   on conflict(user_id,epoch,slot,day) do update set paid=crims_economy.l240_mint_day.paid+excluded.paid;
 end if;
 return v_give;
end $$;

create or replace function crims_economy.l240_write(p_user uuid,p_slot smallint,p_save public.saves,p_data jsonb)
returns public.saves language plpgsql set search_path='' as $$
declare
 v_vec jsonb;
 v_saved public.saves%rowtype;
 v_affected int;
 v_caller uuid:=auth.uid();
begin
 perform set_config('request.jwt.claim.sub', p_user::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',p_user,'role','authenticated')::text, true);
 v_vec:=crims_economy.l231_vector(p_data::text);
 if v_vec is null then raise exception 'CD3_L232_INVALID_RESULT'; end if;
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data)
  values(p_user,p_slot,txid_current(),p_save.updated_at,p_data);
 update public.saves set data=p_data::text,money=(v_vec->>'money')::double precision,
   day=coalesce((p_data->>'day')::int,day),lv=coalesce((p_data->>'lv')::int,lv),client_ver='v240'
  where user_id=p_user and slot=p_slot and updated_at=p_save.updated_at returning * into v_saved;
 get diagnostics v_affected=row_count;
 if v_affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=p_user and slot=p_slot and xid=txid_current()) then
  raise exception 'CD3_L232_GUARD';
 end if;
 if v_caller is not null then
  perform set_config('request.jwt.claim.sub', v_caller::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub',v_caller,'role','authenticated')::text, true);
 end if;
 return v_saved;
end $$;

create or replace function crims_economy.l240_commit(p_slot smallint,p_request uuid,p_save public.saves,p_data jsonb,p_before jsonb,p_action text,p_args jsonb,p_out jsonb)
returns jsonb language plpgsql set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_saved public.saves%rowtype;
 v_changed jsonb;
 v_removed jsonb;
begin
 v_saved:=crims_economy.l240_write(v_user,p_slot,p_save,p_data);
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
 values(v_user,p_slot,p_request,p_action,p_args,p_before,crims_economy.l231_vector(v_saved.data),p_out,v_saved.updated_at);
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into v_changed
  from jsonb_each(v_saved.data::jsonb) x(k,value)
  where value is distinct from p_save.data::jsonb->k and k not in('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into v_removed
  from jsonb_object_keys(p_save.data::jsonb) x(k)
  where not(v_saved.data::jsonb ? k) and k not in('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',v_saved.updated_at,'outcome',p_out,'patch',v_changed,'removed',v_removed,'data',v_saved.data);
end $$;

create or replace function crims_economy.l240_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_now timestamptz:=clock_timestamp();
 v_day date:=(v_now at time zone 'utc')::date;
 v_epoch timestamptz;
 v_save public.saves%rowtype;
 v_before jsonb;
 v_data jsonb;
 v_out jsonb:='{}';
 v_args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);
 v_receipt crims_economy.l232_receipts%rowtype;
 v_to uuid;
 v_peer public.saves%rowtype;
 v_peer_slot smallint;
 v_peer_data jsonb;
 v_amt numeric;
 v_due numeric;
 v_n int;
 v_loan crims_economy.l240_loan%rowtype;
 v_bank crims_economy.l240_bank%rowtype;
 v_off crims_economy.l240_office%rowtype;
 v_ent crims_economy.l240_entry%rowtype;
 v_cost numeric;
 v_pay numeric;
 v_kind text;
 v_key text;
 v_paid numeric;
 v_fee numeric;
 v_prize numeric;
 v_lv int;
 v_sal numeric;
 v_inc numeric;
 v_first uuid;
 v_second uuid;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>80 then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l240_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED'; end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);

 if p_action in ('l240_loan_lend','l240_loan_pay') then
  if p_action='l240_loan_lend' then
   begin v_to:=p_item::uuid; exception when others then raise exception 'CD3_L232_REQUEST'; end;
   if v_to=v_user then raise exception 'CD3_L240_SELF'; end if;
  else
   select * into v_loan from crims_economy.l240_loan where id=p_item::uuid and borrower=v_user and paid_at is null;
   if not found then raise exception 'CD3_L233_ITEM'; end if;
   v_to:=v_loan.lender;
  end if;
  v_first:=least(v_user,v_to); v_second:=greatest(v_user,v_to);
  perform pg_advisory_xact_lock(hashtextextended('l232:'||v_first::text,0));
  perform pg_advisory_xact_lock(hashtextextended('l232:'||v_second::text,0));
 else
  perform pg_advisory_xact_lock(hashtextextended('l232:'||v_user::text,0));
 end if;

 select * into v_save from public.saves where user_id=v_user and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
 select * into v_receipt from crims_economy.l232_receipts where user_id=v_user and request_id=p_request;
 if found then
  if v_receipt.slot<>p_slot or v_receipt.action<>p_action or v_receipt.args<>v_args then raise exception 'CD3_L232_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',v_save.updated_at,'receipt_revision',v_receipt.revision,'outcome',v_receipt.outcome,'data',v_save.data);
 end if;
 if v_save.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001'; end if;
 v_before:=crims_economy.l231_vector(v_save.data);
 v_data:=v_save.data::jsonb-'l224journal';
 if v_before is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;
 v_lv:=coalesce((v_data->>'lv')::int,1);

 if p_action='l240_loan_lend' then
  v_amt:=round(coalesce(p_amount,0),2);
  if v_amt<10000 or v_amt>500000 then raise exception 'CD3_L232_AMOUNT'; end if;
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='loan' and at>v_now-interval '10 minutes') then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  select count(*) into v_n from crims_economy.l240_loan where paid_at is null and (lender=v_user or borrower=v_user);
  if v_n>=3 then raise exception 'CD3_L238_CAP'; end if;
  select slot into v_peer_slot from public.saves where user_id=v_to order by slot limit 1;
  if v_peer_slot is null then raise exception 'CD3_L232_NO_SAVE'; end if;
  select * into v_peer from public.saves where user_id=v_to and slot=v_peer_slot for update;
  v_peer_data:=v_peer.data::jsonb-'l224journal';
  v_due:=round(v_amt*1.02,2);
  v_data:=crims_economy.l232_cash(v_data,'money',-v_amt);
  v_peer_data:=crims_economy.l232_cash(v_peer_data,'money',v_amt);
  perform crims_economy.l240_write(v_to,v_peer_slot,v_peer,v_peer_data);
  insert into crims_economy.l240_loan(lender,lender_slot,borrower,borrower_slot,epoch,principal,due)
   values(v_user,p_slot,v_to,v_peer_slot,v_epoch,v_amt,v_due);
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'loan',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('principal',v_amt,'due',v_due,'interest',0.02);

 elsif p_action='l240_loan_pay' then
  select * into v_loan from crims_economy.l240_loan where id=p_item::uuid and borrower=v_user and paid_at is null for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  select * into v_peer from public.saves where user_id=v_loan.lender and slot=v_loan.lender_slot for update;
  if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
  v_peer_data:=v_peer.data::jsonb-'l224journal';
  v_data:=crims_economy.l232_cash(v_data,'money',-v_loan.due);
  v_peer_data:=crims_economy.l232_cash(v_peer_data,'money',v_loan.due);
  perform crims_economy.l240_write(v_loan.lender,v_loan.lender_slot,v_peer,v_peer_data);
  update crims_economy.l240_loan set paid_at=v_now where id=v_loan.id and paid_at is null;
  v_out:=jsonb_build_object('paid',v_loan.due,'interest',v_loan.due-v_loan.principal);

 elsif p_action='l240_assoc' then
  v_amt:=round(coalesce(p_amount,0),2);
  if v_amt<100000 or v_amt>500000 then raise exception 'CD3_L232_AMOUNT'; end if;
  select donated into v_paid from crims_economy.l240_assoc where user_id=v_user and epoch=v_epoch and slot=p_slot and day=v_day;
  if coalesce(v_paid,0)+v_amt>1000000 then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_amt);
  insert into crims_economy.l240_assoc(user_id,epoch,slot,day,donated) values(v_user,v_epoch,p_slot,v_day,v_amt)
   on conflict(user_id,epoch,slot,day) do update set donated=crims_economy.l240_assoc.donated+excluded.donated;
  v_out:=jsonb_build_object('donated',v_amt);

 elsif p_action='l240_bank_new' then
  if exists(select 1 from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot) then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-50000000);
  insert into crims_economy.l240_bank(user_id,epoch,slot,cash,agencies) values(v_user,v_epoch,p_slot,50000000,1);
  v_out:=jsonb_build_object('cash',50000000,'cost',50000000);

 elsif p_action='l240_bank_ag' then
  select * into v_bank from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found or v_bank.agencies>=5 then raise exception 'CD3_L233_ITEM'; end if;
  v_cost:=case v_bank.agencies+1 when 2 then 20000000 when 3 then 60000000 when 4 then 150000000 else 400000000 end;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  update crims_economy.l240_bank set agencies=agencies+1 where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('cost',v_cost,'agencies',v_bank.agencies+1);

 elsif p_action='l240_bank_put' then
  v_amt:=round(coalesce(p_amount,0),2);
  if v_amt<1 or v_amt>10000000 then raise exception 'CD3_L232_AMOUNT'; end if;
  select * into v_bank from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_amt);
  update crims_economy.l240_bank set cash=cash+v_amt where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('cash',v_bank.cash+v_amt,'moved',v_amt);

 elsif p_action='l240_bank_take' then
  v_amt:=round(coalesce(p_amount,0),2);
  select * into v_bank from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_amt<1 or v_amt>v_bank.cash then raise exception 'CD3_L232_FUNDS'; end if;
  update crims_economy.l240_bank set cash=cash-v_amt where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_data:=crims_economy.l232_cash(v_data,'money',v_amt);
  v_out:=jsonb_build_object('cash',v_bank.cash-v_amt,'moved',v_amt);

 elsif p_action='l240_bank_yield' then
  select * into v_bank from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_bank.yield_day=v_day then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,least(20000,round(v_bank.cash*0.0005,2)));
  update crims_economy.l240_bank set yield_day=v_day, cash=cash+v_pay where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('yield',v_pay,'cash',v_bank.cash+v_pay);

 elsif p_action='l240_exam' then
  insert into crims_economy.l240_office(user_id,epoch,slot,lv,exam_ok) values(v_user,v_epoch,p_slot,0,false)
   on conflict(user_id,epoch,slot) do nothing;
  v_data:=crims_economy.l232_cash(v_data,'money',-5000);
  update crims_economy.l240_office set exam_ok=true where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('fee',5000);

 elsif p_action='l240_exam_pass' then
  update crims_economy.l240_office set exam_ok=true where user_id=v_user and epoch=v_epoch and slot=p_slot;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_out:=jsonb_build_object('exam',true);

 elsif p_action='l240_office_new' then
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot;
  if not found or not v_off.exam_ok then raise exception 'CD3_L238_LEVEL'; end if;
  if v_off.lv>=1 then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-3000000);
  update crims_economy.l240_office set lv=1 where user_id=v_user and epoch=v_epoch and slot=p_slot and lv=0;
  v_out:=jsonb_build_object('cost',3000000,'lv',1);

 elsif p_action='l240_office_up' then
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found or v_off.lv>=5 then raise exception 'CD3_L233_ITEM'; end if;
  v_cost:=case v_off.lv+1 when 2 then 8000000 when 3 then 25000000 when 4 then 80000000 else 250000000 end;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  update crims_economy.l240_office set lv=lv+1 where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('cost',v_cost,'lv',v_off.lv+1);

 elsif p_action='l240_office_day' then
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found or v_off.lv<1 then raise exception 'CD3_L233_ITEM'; end if;
  if v_off.day_paid=v_day then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_sal:=least(greatest(coalesce(p_amount,0),0), v_off.lv*15000);
  v_inc:=case v_off.lv when 1 then 8000 when 2 then 15000 when 3 then 25000 when 4 then 40000 else 60000 end;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,v_inc);
  if v_sal>v_pay then
   v_data:=crims_economy.l232_cash(v_data,'money',-(v_sal-v_pay));
   v_pay:=0;
  else
   v_pay:=v_pay-v_sal;
  end if;
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  update crims_economy.l240_office set day_paid=v_day where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('income',v_inc,'salary',v_sal,'net',v_pay);

 elsif p_action in ('l240_league_enter','l240_cup_enter','l240_race_enter') then
  v_kind:=case p_action when 'l240_league_enter' then 'league' when 'l240_race_enter' then 'race' else coalesce(p_item,'cup') end;
  v_fee:=case v_kind when 'league' then 20000 when 'race' then 75000 when 'rel' then 3000 when 'nac' then 10000 when 'est' then 40000 when 'taca' then 100000 when 'wc' then 250000 else null end;
  if v_fee is null then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open) then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_fee);
  insert into crims_economy.l240_entry(user_id,epoch,slot,kind,paid,returned,open) values(v_user,v_epoch,p_slot,v_kind,v_fee,0,true)
   on conflict(user_id,epoch,slot,kind) do update set paid=excluded.paid, returned=0, open=true;
  v_out:=jsonb_build_object('fee',v_fee,'kind',v_kind);

 elsif p_action in ('l240_league_prize','l240_cup_prize','l240_race_prize') then
  v_kind:=case p_action when 'l240_league_prize' then 'league' when 'l240_race_prize' then 'race' else coalesce(split_part(p_item,'|',1),'cup') end;
  select * into v_ent from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_prize:=case
   when p_action='l240_league_prize' and p_item='win' then 6000
   when p_action='l240_league_prize' and p_item='draw' then 2000
   when p_action='l240_race_prize' and p_item='win' then 75000
   when p_action='l240_cup_prize' and split_part(p_item,'|',2)='win' then least(v_ent.paid, case v_kind when 'rel' then 9000 when 'nac' then 15000 when 'est' then 50000 when 'taca' then 80000 else 60000 end)
   else 0 end;
  v_prize:=least(v_prize, greatest(0, v_ent.paid-v_ent.returned));
  if v_prize>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_prize); end if;
  update crims_economy.l240_entry set returned=returned+v_prize,
    open=case when p_action='l240_league_prize' then open else false end
   where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind;
  v_out:=jsonb_build_object('prize',v_prize,'kind',v_kind);

 elsif p_action='l240_league_close' then
  update crims_economy.l240_entry set open=false where user_id=v_user and epoch=v_epoch and slot=p_slot and kind='league' and open;
  v_out:=jsonb_build_object('closed',true);

 elsif p_action='l240_race_wage' then
  v_amt:=least(greatest(round(coalesce(p_amount,0),2),0),30000);
  if v_amt>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_amt); end if;
  v_out:=jsonb_build_object('wage',v_amt);

 elsif p_action='l240_sell' then
  v_kind:=split_part(coalesce(p_item,''),'|',1);
  v_key:=split_part(coalesce(p_item,''),'|',2);
  if v_kind not in ('mov','relic','club','contract') or v_key='' then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l240_item where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and k=v_key and sold_at is not null) then
   raise exception 'CD3_L233_ITEM';
  end if;
  select paid into v_paid from crims_economy.l240_item where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and k=v_key and sold_at is null;
  if v_paid is null then
   v_paid:=case v_kind when 'mov' then 8000 when 'relic' then 2000 when 'club' then 15000 else 10000 end;
  end if;
  v_pay:=round(v_paid*0.50,2);
  insert into crims_economy.l240_item(user_id,epoch,slot,kind,k,paid,sold_at) values(v_user,v_epoch,p_slot,v_kind,v_key,v_paid,v_now)
   on conflict(user_id,epoch,slot,kind,k) do update set sold_at=v_now where crims_economy.l240_item.sold_at is null;
  v_data:=crims_economy.l232_cash(v_data,'money',v_pay);
  v_out:=jsonb_build_object('sale',v_pay,'paid',v_paid);

 elsif p_action='l240_record' then
  v_kind:=split_part(coalesce(p_item,''),'|',1);
  v_key:=split_part(coalesce(p_item,''),'|',2);
  v_amt:=round(coalesce(p_amount,0),2);
  if v_kind not in ('mov','relic','club','contract') or v_key='' or v_amt<1 then raise exception 'CD3_L233_ITEM'; end if;
  insert into crims_economy.l240_item(user_id,epoch,slot,kind,k,paid) values(v_user,v_epoch,p_slot,v_kind,v_key,v_amt)
   on conflict(user_id,epoch,slot,kind,k) do update set paid=excluded.paid, sold_at=null;
  v_out:=jsonb_build_object('recorded',v_amt);

 elsif p_action='l240_org_day' then
  if v_data->'org' is null or v_data->'org'='null'::jsonb then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='org' and (at at time zone 'utc')::date=v_day) then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,5000);
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'org',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('income',v_pay);

 elsif p_action='l240_police' then
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='police' and at>v_now-interval '60 seconds') then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  select n into v_n from (select coalesce((select paid from crims_economy.l240_mint_day where user_id=v_user and epoch=v_epoch and slot=p_slot and day=v_day),0) as n) s;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,500);
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'police',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('prize',v_pay);

 elsif p_action='l240_imv_fixall' then
  v_cost:=0;
  update crims_economy.l239_prop set cond=100
   where user_id=v_user and epoch=crims_economy.l232_reset_at(v_user) and slot=p_slot and sold_at is null and cond<98;
  get diagnostics v_n=row_count;
  v_cost:=v_n*2000;
  if v_cost>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_cost); end if;
  v_out:=jsonb_build_object('fixed',v_n,'cost',v_cost);

 else
  raise exception 'CD3_L232_ACTION';
 end if;
 return crims_economy.l240_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $$;

create or replace function public.l240_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 return crims_economy.l240_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
end $$;

create or replace function public.l240_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
 v_now timestamptz:=clock_timestamp();
begin
 if v_user is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if not crims_economy.l240_on() then return jsonb_build_object('enabled',false); end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 return jsonb_build_object(
  'enabled',true,
  'server_time',v_now,
  'mint_day',coalesce((select paid from crims_economy.l240_mint_day where user_id=v_user and epoch=v_epoch and slot=p_slot and day=(v_now at time zone 'utc')::date),0),
  'mint_cap',coalesce((select mint_cap from crims_economy.l240_config where id=1),400000),
  'bank',(select jsonb_build_object('cash',cash,'agencies',agencies) from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot),
  'office',(select jsonb_build_object('lv',lv,'exam_ok',exam_ok) from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot),
  'loans',coalesce((select jsonb_agg(jsonb_build_object('id',id,'principal',principal,'due',due,'lender',lender,'borrower',borrower,'paid',paid_at is not null) order by opened_at)
    from crims_economy.l240_loan where paid_at is null and (lender=v_user or borrower=v_user)),'[]'::jsonb)
 );
end $$;

revoke execute on function crims_economy.l240_mint(uuid,timestamptz,smallint,date,numeric),
 crims_economy.l240_write(uuid,smallint,public.saves,jsonb),
 crims_economy.l240_commit(smallint,uuid,public.saves,jsonb,jsonb,text,jsonb,jsonb),
 crims_economy.l240_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public,anon,authenticated;
revoke execute on function public.l240_transact(smallint,uuid,timestamptz,text,numeric,text), public.l240_status(smallint) from public,anon;
grant execute on function public.l240_transact(smallint,uuid,timestamptz,text,numeric,text), public.l240_status(smallint) to authenticated;
