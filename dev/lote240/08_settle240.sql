-- Lote 240, quarta revisão.
-- O devedor aceita a oferta de empréstimo sem mexer no save do credor.
-- O credor paga depois, na própria transação (l240_loan_fund).
-- Cada inscrição de copa, liga ou corrida ganha um id. O resultado só fecha essa inscrição.
-- Inscrição aberta há mais de 6 horas é reembolsada pelo servidor.
alter table crims_economy.l240_offer add column if not exists accepted_at timestamptz;
alter table crims_economy.l240_offer add column if not exists accepted_slot smallint;
alter table crims_economy.l240_entry add column if not exists id uuid;
update crims_economy.l240_entry set id=gen_random_uuid() where id is null;
alter table crims_economy.l240_entry alter column id set default gen_random_uuid();
alter table crims_economy.l240_entry alter column id set not null;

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
 v_amt numeric;
 v_due numeric;
 v_n int;
 v_loan crims_economy.l240_loan%rowtype;
 v_offer crims_economy.l240_offer%rowtype;
 v_bank crims_economy.l240_bank%rowtype;
 v_off crims_economy.l240_office%rowtype;
 v_ent crims_economy.l240_entry%rowtype;
 v_cost numeric;
 v_pay numeric;
 v_kind text;
 v_key text;
 v_price numeric;
 v_fee numeric;
 v_prize numeric;
 v_lv int;
 v_sal numeric;
 v_inc numeric;
 v_city text;
 v_owned boolean:=false;
 v_rar text;
 v_inbox numeric;
 v_cap numeric;
 v_peer public.saves%rowtype;
 v_peer_data jsonb;
 v_eid uuid;
 v_res text;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>120 then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l240_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||v_user::text,0));
 select * into v_save from public.saves where user_id=v_user and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
 select * into v_receipt from crims_economy.l232_receipts where user_id=v_user and request_id=p_request;
 if found then
  if v_receipt.slot<>p_slot or v_receipt.action<>p_action or v_receipt.args<>v_args then raise exception 'CD3_L232_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',v_save.updated_at,'receipt_revision',v_receipt.revision,'outcome',v_receipt.outcome,'data',v_save.data);
 end if;
 if v_save.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001'; end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 v_before:=crims_economy.l231_vector(v_save.data);
 v_data:=v_save.data::jsonb-'l224journal';
 if v_before is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;
 v_lv:=coalesce((v_data->>'lv')::int,1);

 update crims_economy.l240_loan set paid_at=v_now, closed_reason='baixa'
  where borrower=v_user and paid_at is null and due_at is not null and due_at+interval '30 days'<v_now;

 if p_action='l240_loan_offer' then
  begin v_to:=split_part(p_item,'|',1)::uuid; exception when others then raise exception 'CD3_L232_REQUEST'; end;
  if v_to=v_user then raise exception 'CD3_L240_SELF'; end if;
  v_amt:=round(coalesce(p_amount,0),2);
  if v_amt<10000 or v_amt>500000 then raise exception 'CD3_L232_AMOUNT'; end if;
  if split_part(p_item,'|',2) not in ('lend','borrow') then raise exception 'CD3_L232_REQUEST'; end if;
  if to_regclass('public.viz_casa') is not null then
   if not exists(select 1 from public.viz_casa a join public.viz_casa b on a.cidade=b.cidade where a.user_id=v_user and b.user_id=v_to) then
    raise exception 'CD3_L233_ITEM';
   end if;
  end if;
  update crims_economy.l240_offer set closed_at=v_now where closed_at is null and created_at<v_now-interval '48 hours' and (from_user=v_user or to_user=v_user);
  insert into crims_economy.l240_offer(from_user,to_user,from_slot,principal,kind)
   values(v_user,v_to,p_slot,v_amt,split_part(p_item,'|',2));
  v_out:=jsonb_build_object('offer',true,'principal',v_amt,'due',round(v_amt*1.02,2));

 elsif p_action='l240_loan_accept' then
  select * into v_offer from crims_economy.l240_offer where id=p_item::uuid and to_user=v_user and closed_at is null for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='loan' and at>v_now-interval '10 minutes') then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  select count(*) into v_n from crims_economy.l240_loan where paid_at is null and (lender=v_user or borrower=v_user or lender=v_offer.from_user or borrower=v_offer.from_user);
  if v_n>=3 then raise exception 'CD3_L238_CAP'; end if;
  v_due:=round(v_offer.principal*1.02,2);
  if v_offer.created_at < v_now-interval '48 hours' then
   update crims_economy.l240_offer set closed_at=v_now where id=v_offer.id and closed_at is null;
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  if v_offer.kind='lend' then
   -- Borrower only accepts. The lender pays later in the lender's own transaction.
   if v_offer.accepted_at is not null then raise exception 'CD3_L233_ITEM'; end if;
   update crims_economy.l240_offer set accepted_at=v_now, accepted_slot=p_slot where id=v_offer.id and closed_at is null and accepted_at is null;
   v_out:=jsonb_build_object('principal',v_offer.principal,'due',v_due,'interest',0.02,'pending_fund',true);
  else
   v_data:=crims_economy.l232_cash(v_data,'money',-v_offer.principal);
   insert into crims_economy.l240_inbox(user_id,amount,reason) values(v_offer.from_user,v_offer.principal,'emprestimo');
   insert into crims_economy.l240_loan(lender,lender_slot,borrower,borrower_slot,epoch,principal,due,due_at)
    values(v_user,p_slot,v_offer.from_user,v_offer.from_slot,v_epoch,v_offer.principal,v_due,v_now+interval '7 days');
   update crims_economy.l240_offer set closed_at=v_now where id=v_offer.id and closed_at is null;
   insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'loan',v_now)
    on conflict(user_id,epoch,slot,k) do update set at=v_now;
   v_out:=jsonb_build_object('principal',v_offer.principal,'due',v_due,'interest',0.02);
  end if;

 elsif p_action='l240_loan_fund' then
  select * into v_offer from crims_economy.l240_offer where id=p_item::uuid and from_user=v_user and kind='lend' and closed_at is null and accepted_at is not null for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_offer.created_at < v_now-interval '48 hours' then
   update crims_economy.l240_offer set closed_at=v_now where id=v_offer.id and closed_at is null;
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='loan' and at>v_now-interval '10 minutes') then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  select count(*) into v_n from crims_economy.l240_loan where paid_at is null and (lender=v_user or borrower=v_user or lender=v_offer.to_user or borrower=v_offer.to_user);
  if v_n>=3 then raise exception 'CD3_L238_CAP'; end if;
  v_due:=round(v_offer.principal*1.02,2);
  v_data:=crims_economy.l232_cash(v_data,'money',-v_offer.principal);
  insert into crims_economy.l240_inbox(user_id,amount,reason) values(v_offer.to_user,v_offer.principal,'emprestimo');
  insert into crims_economy.l240_loan(lender,lender_slot,borrower,borrower_slot,epoch,principal,due,due_at)
   values(v_user,p_slot,v_offer.to_user,coalesce(v_offer.accepted_slot,1),v_epoch,v_offer.principal,v_due,v_now+interval '7 days');
  update crims_economy.l240_offer set closed_at=v_now where id=v_offer.id and closed_at is null;
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'loan',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('principal',v_offer.principal,'due',v_due,'interest',0.02,'funded',true);

 elsif p_action in ('l240_loan_decline','l240_loan_cancel') then
  select * into v_offer from crims_economy.l240_offer where id=p_item::uuid and closed_at is null and (from_user=v_user or to_user=v_user) for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if p_action='l240_loan_cancel' and v_offer.from_user<>v_user then raise exception 'CD3_L233_ITEM'; end if;
  if p_action='l240_loan_decline' and v_offer.to_user<>v_user then raise exception 'CD3_L233_ITEM'; end if;
  update crims_economy.l240_offer set closed_at=v_now where id=v_offer.id and closed_at is null;
  v_out:=jsonb_build_object('closed',true);

 elsif p_action='l240_entry_refund' then
  v_kind:=split_part(coalesce(p_item,'league'),'|',1);
  begin v_eid:=nullif(split_part(coalesce(p_item,''),'|',2),'')::uuid; exception when others then v_eid:=null; end;
  select * into v_ent from crims_economy.l240_entry
   where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open and (v_eid is null or id=v_eid) for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',v_ent.paid-v_ent.returned);
  update crims_economy.l240_entry set open=false where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and id=v_ent.id;
  v_out:=jsonb_build_object('refund',v_ent.paid-v_ent.returned,'id',v_ent.id);

 elsif p_action='l240_inbox' then
  select coalesce(sum(amount),0) into v_inbox from crims_economy.l240_inbox where user_id=v_user and claimed_at is null;
  if v_inbox>0 then
   v_pay:=crims_economy.l240_collect(v_user,v_inbox);
   -- Inbox credit is a transfer, not mint. Collection may reduce it.
   update crims_economy.l240_inbox set claimed_at=v_now, claimed_slot=p_slot where user_id=v_user and claimed_at is null;
   if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  end if;
  v_out:=jsonb_build_object('claimed',coalesce(v_pay,0),'gross',coalesce(v_inbox,0),'slot',p_slot);

 elsif p_action='l240_loan_pay' then
  select * into v_loan from crims_economy.l240_loan where id=p_item::uuid and borrower=v_user and paid_at is null for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_due:=v_loan.due-coalesce(v_loan.collected,0);
  if v_due<0 then v_due:=0; end if;
  if v_due>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_due); end if;
  insert into crims_economy.l240_inbox(user_id,amount,reason) values(v_loan.lender,v_due,'devolucao');
  update crims_economy.l240_loan set paid_at=v_now, collected=due, closed_reason='pago' where id=v_loan.id and paid_at is null;
  v_out:=jsonb_build_object('paid',v_due,'id',v_loan.id);

 elsif p_action='l240_assoc' then
  v_amt:=round(coalesce(p_amount,0),2);
  if v_amt<100000 or v_amt>500000 then raise exception 'CD3_L232_AMOUNT'; end if;
  v_city:=coalesce(nullif(p_item,''),'rio');
  if v_city not in ('rio','sp','bsb','mg','am','cwb','ba','ac','go','rec') then raise exception 'CD3_L232_REQUEST'; end if;
  select donated into v_pay from crims_economy.l240_assoc where user_id=v_user and epoch=v_epoch and slot=p_slot and day=v_day;
  if coalesce(v_pay,0)+v_amt>1000000 then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_amt);
  insert into crims_economy.l240_assoc(user_id,epoch,slot,day,donated) values(v_user,v_epoch,p_slot,v_day,v_amt)
   on conflict(user_id,epoch,slot,day) do update set donated=crims_economy.l240_assoc.donated+excluded.donated;
  insert into public.viz_assoc(cidade,fundo,nivel,updated_at) values(v_city,v_amt,0,v_now)
   on conflict(cidade) do update set fundo=public.viz_assoc.fundo+excluded.fundo, nivel=case when public.viz_assoc.fundo+excluded.fundo>=400000000 then 5 when public.viz_assoc.fundo+excluded.fundo>=150000000 then 4 when public.viz_assoc.fundo+excluded.fundo>=60000000 then 3 when public.viz_assoc.fundo+excluded.fundo>=20000000 then 2 when public.viz_assoc.fundo+excluded.fundo>=5000000 then 1 else 0 end, updated_at=v_now;
  v_out:=jsonb_build_object('donated',v_amt,'cidade',v_city);

 elsif p_action='l240_bank_new' then
  if exists(select 1 from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot) then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-50000000);
  insert into crims_economy.l240_bank(user_id,epoch,slot,cash,agencies) values(v_user,v_epoch,p_slot,50000000,1);
  v_out:=jsonb_build_object('cash',50000000,'cost',50000000,'yield_cap',20000);

 elsif p_action='l240_bank_ag' then
  select * into v_bank from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found or v_bank.agencies>=5 then raise exception 'CD3_L233_ITEM'; end if;
  v_cost:=case v_bank.agencies+1 when 2 then 20000000 when 3 then 60000000 when 4 then 150000000 else 400000000 end;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  update crims_economy.l240_bank set agencies=agencies+1 where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('cost',v_cost,'agencies',v_bank.agencies+1,'yield_cap',20000+(v_bank.agencies)*5000);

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
  if not found or v_amt<1 or v_amt>v_bank.cash then raise exception 'CD3_L232_FUNDS'; end if;
  update crims_economy.l240_bank set cash=cash-v_amt where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_data:=crims_economy.l232_cash(v_data,'money',v_amt);
  v_out:=jsonb_build_object('cash',v_bank.cash-v_amt,'moved',v_amt);

 elsif p_action='l240_bank_yield' then
  select * into v_bank from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_bank.yield_day=v_day then v_out:=jsonb_build_object('yield',0,'skipped',true); return crims_economy.l240_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out); end if;
  v_cap:=20000+(v_bank.agencies-1)*5000;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,least(v_cap,round(v_bank.cash*0.0005,2)));
  v_pay:=crims_economy.l240_collect(v_user,v_pay);
  update crims_economy.l240_bank set yield_day=v_day, cash=cash+v_pay where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('yield',v_pay,'cash',v_bank.cash+v_pay,'yield_cap',v_cap);

 elsif p_action='l240_exam' then
  insert into crims_economy.l240_office(user_id,epoch,slot,lv,exam_ok) values(v_user,v_epoch,p_slot,0,false)
   on conflict(user_id,epoch,slot) do nothing;
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if v_off.exam_ok then raise exception 'CD3_L238_CAP'; end if;
  if v_off.exam_day=v_day then raise exception 'CD3_L232_COOLDOWN'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-5000);
  update crims_economy.l240_office set exam_day=v_day, exam_open=true where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_out:=jsonb_build_object('fee',5000,'start',true);

 elsif p_action='l240_exam_pass' then
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found or not v_off.exam_open then raise exception 'CD3_L233_ITEM'; end if;
  update crims_economy.l240_office set exam_ok=true, exam_open=false where user_id=v_user and epoch=v_epoch and slot=p_slot;
  v_data:=jsonb_set(v_data,'{l240cart}','true'::jsonb,true);
  v_out:=jsonb_build_object('exam',true);

 elsif p_action='l240_office_new' then
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot;
  if not found then
   insert into crims_economy.l240_office(user_id,epoch,slot,lv,exam_ok) values(v_user,v_epoch,p_slot,0,false);
   select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot;
  end if;
  if not v_off.exam_ok and coalesce(v_data#>>'{l40,oab,cart}','')='' and coalesce(v_data->>'l240cart','')<>'true' then raise exception 'CD3_L238_LEVEL'; end if;
  if not v_off.exam_ok then update crims_economy.l240_office set exam_ok=true where user_id=v_user and epoch=v_epoch and slot=p_slot; end if;
  if v_off.lv>=1 then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-3000000);
  update crims_economy.l240_office set lv=1 where user_id=v_user and epoch=v_epoch and slot=p_slot and lv=0;
  v_out:=jsonb_build_object('cost',3000000,'lv',1);

 elsif p_action='l240_office_up' then
  raise exception 'CD3_L232_ACTION';

 elsif p_action='l240_office_day' then
  select * into v_off from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot for update;
  if not found or v_off.lv<1 then raise exception 'CD3_L233_ITEM'; end if;
  if v_off.day_paid=v_day then v_out:=jsonb_build_object('income',0,'salary',0,'net',0,'idle',false,'skipped',true); return crims_economy.l240_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out); end if;
  v_sal:=least(greatest(coalesce(p_amount,0),0), v_off.lv*15000);
  v_inc:=case v_off.lv when 1 then 8000 when 2 then 15000 when 3 then 25000 when 4 then 40000 else 60000 end;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,v_inc);
  if v_sal>v_pay then
   v_sal:=0;
   v_out:=jsonb_build_object('income',v_pay,'salary',0,'net',v_pay,'idle',true);
  else
   v_pay:=v_pay-v_sal;
   v_out:=jsonb_build_object('income',v_inc,'salary',v_sal,'net',v_pay,'idle',false);
  end if;
  v_pay:=crims_economy.l240_collect(v_user,v_pay);
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  update crims_economy.l240_office set day_paid=v_day where user_id=v_user and epoch=v_epoch and slot=p_slot;

 elsif p_action in ('l240_league_enter','l240_cup_enter','l240_race_enter') then
  v_kind:=case p_action when 'l240_league_enter' then 'league' when 'l240_race_enter' then 'race' else coalesce(p_item,'cup') end;
  v_fee:=case v_kind when 'league' then 20000 when 'race' then 75000 when 'rel' then 3000 when 'nac' then 10000 when 'est' then 40000 when 'taca' then 100000 when 'wc' then 250000 else null end;
  if v_fee is null then raise exception 'CD3_L233_ITEM'; end if;
  select * into v_ent from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open for update;
  if found then
   if v_ent.opened_at < v_now-interval '6 hours' then
    v_pay:=greatest(0,v_ent.paid-v_ent.returned);
    if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
    update crims_economy.l240_entry set open=false where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open;
   else
    raise exception 'CD3_L238_CAP';
   end if;
  end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_fee);
  insert into crims_economy.l240_entry(user_id,epoch,slot,kind,paid,returned,open,opened_at,id) values(v_user,v_epoch,p_slot,v_kind,v_fee,0,true,v_now,gen_random_uuid())
   on conflict(user_id,epoch,slot,kind) do update set paid=excluded.paid, returned=0, open=true, opened_at=v_now, id=gen_random_uuid();
  select id into v_eid from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind;
  v_out:=jsonb_build_object('fee',v_fee,'kind',v_kind,'id',v_eid);

 elsif p_action in ('l240_league_prize','l240_cup_prize','l240_race_prize') then
  v_kind:=case p_action when 'l240_league_prize' then 'league' when 'l240_race_prize' then 'race' else coalesce(split_part(p_item,'|',1),'cup') end;
  v_res:=case when p_action='l240_cup_prize' then split_part(p_item,'|',2) else split_part(p_item,'|',1) end;
  begin
   v_eid:=(case when p_action='l240_cup_prize' then split_part(p_item,'|',3) else split_part(p_item,'|',2) end)::uuid;
  exception when others then
   raise exception 'CD3_L233_ITEM';
  end;
  select * into v_ent from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open and id=v_eid for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_prize:=case
   when p_action='l240_league_prize' and v_res='win' then 6000
   when p_action='l240_league_prize' and v_res='draw' then 2000
   when p_action='l240_race_prize' and v_res='win' then 75000
   when p_action='l240_cup_prize' and v_res='win' then v_ent.paid
   else 0 end;
  v_prize:=least(v_prize, greatest(0, v_ent.paid-v_ent.returned));
  v_prize:=crims_economy.l240_collect(v_user,v_prize);
  if v_prize>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_prize); end if;
  update crims_economy.l240_entry set returned=returned+v_prize,
    open=case when p_action='l240_league_prize' then open else false end
   where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and id=v_eid;
  v_out:=jsonb_build_object('prize',v_prize,'kind',v_kind,'id',v_eid);

 elsif p_action='l240_league_close' then
  begin v_eid:=split_part(coalesce(p_item,''),'|',2)::uuid; exception when others then v_eid:=null; end;
  if v_eid is null then
   begin v_eid:=p_item::uuid; exception when others then raise exception 'CD3_L233_ITEM'; end;
  end if;
  update crims_economy.l240_entry set open=false where user_id=v_user and epoch=v_epoch and slot=p_slot and kind='league' and open and id=v_eid;
  get diagnostics v_n=row_count;
  if v_n<1 then raise exception 'CD3_L233_ITEM'; end if;
  v_out:=jsonb_build_object('closed',true,'id',v_eid);

 elsif p_action='l240_entry_stale' then
  v_pay:=0;
  for v_ent in select * from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and open and opened_at<v_now-interval '6 hours'
  loop
   v_pay:=v_pay+greatest(0,v_ent.paid-v_ent.returned);
   update crims_economy.l240_entry set open=false where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_ent.kind and open and id=v_ent.id;
  end loop;
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  v_out:=jsonb_build_object('refund',v_pay);

 elsif p_action='l240_race_wage' then
  select coalesce(sum(n),0) into v_n from (
    select case when at::date=v_day then 1 else 0 end as n from crims_economy.l240_usage
     where user_id=v_user and epoch=v_epoch and slot=p_slot and k='wage'
  ) s;
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='wage' and (at at time zone 'utc')::date=v_day) then
   v_out:=jsonb_build_object('wage',0,'skipped',true); return crims_economy.l240_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
  end if;
  v_amt:=least(greatest(round(coalesce(p_amount,0),2),0),30000);
  if v_amt>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_amt); end if;
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'wage',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('wage',v_amt,'day',v_day);

 elsif p_action='l240_sell' then
  v_kind:=split_part(coalesce(p_item,''),'|',1);
  v_key:=split_part(coalesce(p_item,''),'|',2);
  if v_kind='mov' then
   v_owned:=coalesce(v_data#>'{l12,mov}' ? v_key,false);
   select price into v_price from crims_economy.l240_sell_cat where kind='mov' and k=v_key;
   if v_owned then v_data:=v_data #- array['l12','mov',v_key]; end if;
  elsif v_kind='relic' then
   select x->>'rarity' into v_rar from jsonb_array_elements(coalesce(v_data#>'{relics,owned}','[]'::jsonb)) x where x->>'id'=v_key limit 1;
   v_owned:=v_rar is not null;
   v_rar:=lower(translate(coalesce(v_rar,''),'ÁÀÂÃÉÊÍÓÔÕÚÜáàâãéêíóôõúüç','AAAAEEIOOOUUaaaaeeiooouuc'));
   v_rar:=case when v_rar like 'lend%' then 'lendario' when v_rar like 'epic%' then 'epico' when v_rar like 'rar%' then 'raro' when v_rar like 'incom%' then 'incomum' else 'comum' end;
   select price into v_price from crims_economy.l240_sell_cat where kind='relic' and k=v_rar;
   if v_owned then
    v_data:=jsonb_set(v_data,'{relics,owned}',coalesce((select jsonb_agg(x) from jsonb_array_elements(v_data#>'{relics,owned}') x where x->>'id'<>v_key),'[]'::jsonb),true);
   end if;
  elsif v_kind='club' then
   select true into v_owned from jsonb_array_elements(coalesce(v_data#>'{clubTeam,players}','[]'::jsonb)) x
    where x->>'id'=v_key or x->>'n'=v_key limit 1;
   v_owned:=coalesce(v_owned,false);
   if v_owned and jsonb_array_length(coalesce(v_data#>'{clubTeam,players}','[]'::jsonb))<=11 then raise exception 'CD3_L238_CAP'; end if;
   v_price:=20000;
   if v_owned then
    v_data:=jsonb_set(v_data,'{clubTeam,players}',coalesce((select jsonb_agg(x) from jsonb_array_elements(v_data#>'{clubTeam,players}') x where coalesce(x->>'id',x->>'n')<>v_key),'[]'::jsonb),true);
   end if;
  elsif v_kind='contract' then
   v_owned:=v_data#>'{clubTeam,l156}' ? v_key and jsonb_typeof(v_data#>'{clubTeam,l156}'->v_key)='object';
   select price into v_price from crims_economy.l240_sell_cat where kind='contract' and k=v_key;
   if v_owned then v_data:=jsonb_set(v_data,array['clubTeam','l156',v_key],'null'::jsonb,true); end if;
  end if;
  if not v_owned or v_price is null then raise exception 'CD3_L233_ITEM'; end if;
  v_pay:=round(v_price*0.50,2);
  if v_pay > greatest(0, coalesce((select mint_cap from crims_economy.l240_config where id=1),400000) - coalesce((select paid from crims_economy.l240_mint_day where user_id=v_user and epoch=v_epoch and slot=p_slot and day=v_day),0)) then
   raise exception 'CD3_L238_CAP';
  end if;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,v_pay);
  v_pay:=crims_economy.l240_collect(v_user,v_pay);
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  v_out:=jsonb_build_object('sale',v_pay,'catalog',v_price,'pct',50);

 elsif p_action='l240_record' then
  raise exception 'CD3_L232_ACTION';

 elsif p_action='l240_org_day' then
  if v_data->'org' is null or v_data->'org'='null'::jsonb then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='org' and (at at time zone 'utc')::date=v_day) then
   v_out:=jsonb_build_object('income',0,'skipped',true); return crims_economy.l240_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
  end if;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,5000);
  v_pay:=crims_economy.l240_collect(v_user,v_pay);
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'org',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('income',v_pay);

 elsif p_action='l240_police' then
  if exists(select 1 from crims_economy.l240_usage where user_id=v_user and epoch=v_epoch and slot=p_slot and k='police' and at>v_now-interval '60 seconds') then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  v_pay:=crims_economy.l240_mint(v_user,v_epoch,p_slot,v_day,500);
  v_pay:=crims_economy.l240_collect(v_user,v_pay);
  if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
  insert into crims_economy.l240_usage(user_id,epoch,slot,k,at) values(v_user,v_epoch,p_slot,'police',v_now)
   on conflict(user_id,epoch,slot,k) do update set at=v_now;
  v_out:=jsonb_build_object('prize',v_pay);

 elsif p_action='l240_imv_fixall' then
  update crims_economy.l239_prop set cond=100
   where user_id=v_user and epoch=v_epoch and slot=p_slot and sold_at is null and cond<98;
  get diagnostics v_n=row_count;
  v_cost:=v_n*2000;
  if v_cost>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_cost); end if;
  v_out:=jsonb_build_object('fixed',v_n,'cost',v_cost);

 else
  raise exception 'CD3_L232_ACTION';
 end if;
 return crims_economy.l240_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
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
 update crims_economy.l240_offer set closed_at=v_now where closed_at is null and created_at<v_now-interval '48 hours' and (from_user=v_user or to_user=v_user);
 return jsonb_build_object(
  'enabled',true,
  'server_time',v_now,
  'mint_day',coalesce((select paid from crims_economy.l240_mint_day where user_id=v_user and epoch=v_epoch and slot=p_slot and day=(v_now at time zone 'utc')::date),0),
  'mint_cap',coalesce((select mint_cap from crims_economy.l240_config where id=1),400000),
  'bank',(select jsonb_build_object('cash',cash,'agencies',agencies,'yield_cap',20000+(agencies-1)*5000) from crims_economy.l240_bank where user_id=v_user and epoch=v_epoch and slot=p_slot),
  'office',(select jsonb_build_object('lv',lv,'exam_ok',exam_ok,'exam_open',exam_open) from crims_economy.l240_office where user_id=v_user and epoch=v_epoch and slot=p_slot),
  'loans',coalesce((select jsonb_agg(jsonb_build_object('id',id,'principal',principal,'due',due,'collected',collected,'due_at',due_at,'lender',lender,'borrower',borrower) order by opened_at)
    from crims_economy.l240_loan where paid_at is null and (lender=v_user or borrower=v_user)),'[]'::jsonb),
  'offers',coalesce((select jsonb_agg(jsonb_build_object('id',id,'from_user',from_user,'to_user',to_user,'principal',principal,'kind',kind,'accepted_at',accepted_at) order by created_at)
    from crims_economy.l240_offer where closed_at is null and (from_user=v_user or to_user=v_user)),'[]'::jsonb),
  'inbox',coalesce((select sum(amount) from crims_economy.l240_inbox where user_id=v_user and claimed_at is null),0),
  'entries',coalesce((select jsonb_agg(jsonb_build_object('id',id,'kind',kind,'paid',paid,'opened_at',opened_at,'stale',opened_at<v_now-interval '6 hours'))
    from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and open),'[]'::jsonb),
  'sell',(select jsonb_agg(jsonb_build_object('kind',kind,'k',k,'price',price,'sale',round(price*0.50,2))) from crims_economy.l240_sell_cat)
 );
end $$;


revoke execute on function crims_economy.l240_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
revoke execute on function public.l240_status(smallint) from public,anon;
grant execute on function public.l240_status(smallint) to authenticated;
