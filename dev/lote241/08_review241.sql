-- Lote 241: segunda revisão. O gate de versão fica no arquivo 09.

create or replace function crims_economy.l231_reason(b jsonb,a jsonb,is_new boolean)
returns text language plpgsql immutable set search_path='' as $$
declare k text; av numeric; bv numeric; neta numeric:=0; netb numeric:=0;
begin
 if a is null then return 'INVALID_ACCOUNT'; end if;
 if is_new then
  if (a->>'money')::numeric<=5010 and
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

create or replace function crims_economy.l233_rank(xp integer)
returns numeric language sql stable set search_path='' as $$
 select case
  when crims_economy.l241_on() then case when xp>=360 then 2 when xp>=180 then 1.75 when xp>=90 then 1.5 when xp>=30 then 1.25 else 1 end
  else case when xp>=360 then 3 when xp>=180 then 2.2 when xp>=90 then 1.7 when xp>=30 then 1.3 else 1 end
 end::numeric
$$;

create or replace function crims_economy.l241_job_wage(p_k text, p_base numeric, p_xp integer, p_part boolean)
returns numeric language plpgsql stable set search_path='' as $$
declare
 v_rank numeric:=crims_economy.l233_rank(p_xp);
 v_full numeric;
begin
 if not crims_economy.l241_on() then
  v_full:=round(p_base*20*v_rank,2);
  if p_part then return round(v_full/4,2); end if;
  return v_full;
 end if;
 if p_k='pes' then return round(1500*v_rank,2); end if;
 return round(p_base*5*v_rank,2);
end $$;

create or replace function crims_economy.l233_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); e timestamptz; s public.saves%rowtype; saved public.saves%rowtype;
 b jsonb; d jsonb; v jsonb; outc jsonb:='{}'; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item); receipt crims_economy.l232_receipts%rowtype;
 c crims_economy.l233_catalog%rowtype; a crims_economy.l233_asset%rowtype; sh crims_economy.l233_shift%rowtype; dr crims_economy.l233_dart%rowtype; bt crims_economy.l233_batch%rowtype;
 cost numeric; income numeric:=0; lv int; qty int; available int; xp int; points int; mult numeric; changed jsonb; removed jsonb; affected int;
 v_parts int; v_win timestamptz; v_next timestamptz; v_l238 boolean;
 v_cxp numeric; v_clv int; v_cres numeric; v_unit numeric; v_oldp numeric;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>60 then raise exception 'CD3_L232_REQUEST';end if;
 if not exists(select 1 from crims_economy.l233_config where enabled) or not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE';end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into receipt from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if receipt.slot<>p_slot or receipt.action<>p_action or receipt.args<>args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',receipt.revision,'outcome',receipt.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 e:=crims_economy.l232_reset_at(u); b:=crims_economy.l231_vector(s.data);d:=s.data::jsonb-'l224journal';
 if b is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 select * into c from crims_economy.l233_catalog where k=p_item;
 if p_action in ('l233_biz_buy','l233_factory_buy') then
  if c.k is null or c.kind<>(case when p_action='l233_biz_buy' then 'biz' else 'factory' end) then raise exception 'CD3_L233_ITEM';end if;
  select * into a from crims_economy.l233_asset where user_id=u and slot=p_slot and epoch=e and k=c.k;
  lv:=coalesce(a.level,0);if lv>=10 then raise exception 'CD3_L232_LIMIT';end if;
  if c.kind='biz' and lv>0 and crims_economy.l232_periods(a.paid_at,n)>72 then raise exception 'CD3_L233_COLLECT_FIRST';end if;
  if c.kind='factory' and exists(select 1 from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=c.k) then raise exception 'CD3_L233_BATCH_WAIT';end if;
  cost:=crims_economy.l233_asset_cost(c.kind,c.base_price,lv);
  d:=crims_economy.l232_cash(d,'money',-cost);
  if c.kind='biz' then income:=crims_economy.l233_biz_pay(u,p_slot,e,n);d:=crims_economy.l232_cash(d,'money',income);end if;
  insert into crims_economy.l233_asset(user_id,slot,epoch,k,level,invested,paid_at) values(u,p_slot,e,c.k,1,cost,n)
    on conflict(user_id,slot,epoch,k) do update set level=crims_economy.l233_asset.level+1,invested=crims_economy.l233_asset.invested+excluded.invested, paid_at=excluded.paid_at;
  outc:=jsonb_build_object('asset',c.k,'level',lv+1,'cost',cost,'income',income);
 elsif p_action='l233_biz_claim' then
  income:=crims_economy.l233_biz_pay(u,p_slot,e,n);
  if income<=0 then raise exception 'CD3_L233_NOT_READY';end if;
  d:=crims_economy.l232_cash(d,'money',income);outc:=jsonb_build_object('income',income);
 elsif p_action='l233_factory_start' then
  if c.k is null or c.kind<>'product' then raise exception 'CD3_L233_ITEM';end if;
  select * into a from crims_economy.l233_asset where user_id=u and slot=p_slot and epoch=e and k=c.parent;
  if a.k is null then raise exception 'CD3_L233_FACTORY_REQUIRED';end if;
  if exists(select 1 from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=c.parent) then raise exception 'CD3_L233_BATCH_WAIT';end if;
  qty:=a.level*10;
  select coalesce(sum(st.qty),0) into available from crims_economy.l233_stock st where user_id=u and slot=p_slot and epoch=e;
  select available+coalesce(sum(ba.qty),0) into available from crims_economy.l233_batch ba where user_id=u and slot=p_slot and epoch=e;
  if available+qty>500 then raise exception 'CD3_L232_LIMIT';end if;
  perform crims_economy.l233_quota_take(u,e,n);
  cost:=crims_economy.l233_batch_cost(c.base_price,a.level);d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l233_batch(user_id,slot,epoch,factory,product,qty,cost,ready_at)
    values(u,p_slot,e,c.parent,c.k,qty,cost,n+make_interval(secs=>crims_economy.l233_batch_secs(c.duration,a.level)))
    returning * into bt;
  outc:=jsonb_build_object('product',c.k,'quantity',qty,'cost',cost,'ready_at',bt.ready_at);
 elsif p_action='l233_factory_collect' then
  select * into bt from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=p_item;
  if not found or bt.ready_at>n then raise exception 'CD3_L233_NOT_READY';end if;
  insert into crims_economy.l233_stock(user_id,slot,epoch,k,qty) values(u,p_slot,e,bt.product,bt.qty)
    on conflict(user_id,slot,epoch,k) do update set qty=crims_economy.l233_stock.qty+excluded.qty;
  delete from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=p_item;
  outc:=jsonb_build_object('product',bt.product,'quantity',bt.qty);
 elsif p_action='l233_factory_sell' then
  if c.k is null or c.kind<>'product' then raise exception 'CD3_L233_ITEM';end if;
  select st.qty into available from crims_economy.l233_stock st where user_id=u and slot=p_slot and epoch=e and k=c.k;
  qty:=coalesce(available,0);if qty<=0 then raise exception 'CD3_L233_NO_STOCK';end if;
  if crims_economy.l241_on() then
   v_unit:=round((c.base_price+50)/10.0,2);
   v_oldp:=greatest(0, round(c.base_income*0.85,2)-v_unit);
   income:=round((v_unit+round(v_oldp*0.60,2))*qty,2);
  else
   income:=round(c.base_income*0.85)*qty;
  end if;
  d:=crims_economy.l232_cash(d,'money',income);
  update crims_economy.l233_stock set qty=0 where user_id=u and slot=p_slot and epoch=e and k=c.k;
  outc:=jsonb_build_object('product',c.k,'quantity',qty,'money',income);
 elsif p_action='l233_job_start' then
  if c.k is null or c.kind<>'job' then raise exception 'CD3_L233_ITEM';end if;
  if crims_economy.l241_on() and coalesce((select sum(hits) from crims_economy.l241_day where user_id=u and epoch=e and day=(n at time zone 'utc')::date and k='claim'),0) >= coalesce((select job_shift_cap from crims_economy.l241_config where id=1),48) then
   raise exception 'CD3_L238_CAP';
  end if;
  v_l238:=crims_economy.l238_on();
  select * into sh from crims_economy.l233_shift where user_id=u and epoch=e;
  if not v_l238 then
   if sh.user_id is not null and (sh.claimed_at is null or sh.started_at+interval '20 minutes'>n) then raise exception 'CD3_L232_COOLDOWN'; end if;
   select j.xp into xp from crims_economy.l233_job_xp j where user_id=u and epoch=e and k=c.k;
   income:=crims_economy.l241_job_wage(c.k,c.base_income,coalesce(xp,0),false);
   insert into crims_economy.l233_shift(user_id,epoch,slot,k,started_at,ready_at,wage,window_start,parts,claimed_at)
     values(u,e,p_slot,c.k,n,n+interval '5 seconds',income,n,0,null)
     on conflict(user_id,epoch) do update set slot=excluded.slot,k=excluded.k,started_at=n,ready_at=excluded.ready_at,wage=excluded.wage,claimed_at=null,window_start=excluded.window_start,parts=0;
   outc:=jsonb_build_object('job',c.k,'ready_at',n+interval '5 seconds','wage',income);
  else
   if sh.user_id is not null then
    if sh.claimed_at is null then raise exception 'CD3_L232_COOLDOWN'; end if;
    v_win:=coalesce(sh.window_start,sh.started_at);
    v_parts:=coalesce(sh.parts,0);
    if n < v_win+interval '20 minutes' then
     if v_parts>=4 then raise exception 'CD3_L232_COOLDOWN'; end if;
     if sh.claimed_at+interval '5 minutes'>n then raise exception 'CD3_L232_COOLDOWN'; end if;
    else
     v_parts:=0; v_win:=n;
    end if;
   else
    v_parts:=0; v_win:=n;
   end if;
   select j.xp into xp from crims_economy.l233_job_xp j where user_id=u and epoch=e and k=c.k;
   income:=crims_economy.l241_job_wage(c.k,c.base_income,coalesce(xp,0),true);
   insert into crims_economy.l233_shift(user_id,epoch,slot,k,started_at,ready_at,wage,window_start,parts,claimed_at)
     values(u,e,p_slot,c.k,n,n+interval '5 seconds',income,v_win,v_parts,null)
     on conflict(user_id,epoch) do update set slot=excluded.slot,k=excluded.k,started_at=n,ready_at=excluded.ready_at,wage=excluded.wage,claimed_at=null,window_start=excluded.window_start,parts=excluded.parts;
   v_next:=n+interval '5 seconds';
   outc:=jsonb_build_object('job',c.k,'ready_at',v_next,'wage',income,'parts',v_parts,'window_start',v_win);
  end if;
 elsif p_action='l233_job_claim' then
  select * into sh from crims_economy.l233_shift where user_id=u and epoch=e and slot=p_slot;
  if not found or sh.claimed_at is not null or sh.ready_at>n then raise exception 'CD3_L233_NOT_READY';end if;
  if crims_economy.l241_on() then sh.wage:=round(sh.wage*crims_economy.l241_pres_mul(u,p_slot),2); end if;
  d:=crims_economy.l232_cash(d,'money',sh.wage);
  if crims_economy.l238_on() then
   update crims_economy.l233_shift set claimed_at=n, parts=coalesce(crims_economy.l233_shift.parts,0)+1 where user_id=u and epoch=e;
   if crims_economy.l241_on() then
    insert into crims_economy.l241_day(user_id,epoch,slot,day,k,hits) values(u,e,p_slot,(n at time zone 'utc')::date,'claim',1)
     on conflict(user_id,epoch,slot,day,k) do update set hits=crims_economy.l241_day.hits+1;
    insert into crims_economy.l233_job_xp(user_id,epoch,k,xp) values(u,e,sh.k,25)
     on conflict(user_id,epoch,k) do update set xp=crims_economy.l233_job_xp.xp+25;
    v_cxp:=crims_economy.l236_n(d->>'xp',0)+25;
    v_clv:=greatest(1,coalesce(crims_economy.l236_int(d->>'lv',1),1));
    v_cres:=crims_economy.l236_n(d->>'res',0);
    while v_cxp>=v_clv*100 loop
     v_cxp:=v_cxp-v_clv*100; v_clv:=v_clv+1;
     v_cres:=v_cres+10;
    end loop;
    d:=jsonb_set(jsonb_set(jsonb_set(d,'{xp}',to_jsonb(v_cxp),true),'{lv}',to_jsonb(v_clv),true),'{res}',to_jsonb(v_cres),true);
    outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',25,'lv',v_clv);
   else
    insert into crims_economy.l233_job_xp(user_id,epoch,k,xp) values(u,e,sh.k,5)
     on conflict(user_id,epoch,k) do update set xp=crims_economy.l233_job_xp.xp+5;
    outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',5);
   end if;
  else
   update crims_economy.l233_shift set claimed_at=n where user_id=u and epoch=e;
   insert into crims_economy.l233_job_xp(user_id,epoch,k,xp) values(u,e,sh.k,20)
     on conflict(user_id,epoch,k) do update set xp=crims_economy.l233_job_xp.xp+20;
   outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',20);
  end if;
 elsif p_action='l233_dart_start' then
  cost:=crims_economy.l232_amount(p_amount,100,1000000000);
  select * into dr from crims_economy.l233_dart where user_id=u and epoch=e;
  if found and (dr.done_at is null or dr.done_at+interval '3 seconds'>n) then raise exception 'CD3_L232_COOLDOWN';end if;
  d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l233_dart(user_id,epoch,slot,bet,started_at) values(u,e,p_slot,cost,n)
    on conflict(user_id,epoch) do update set slot=excluded.slot,bet=excluded.bet,started_at=n,done_at=null,shots=0,score=0,history='[]'::jsonb,payout=0;
  outc:=jsonb_build_object('bet',cost);
 elsif p_action='l233_dart_throw' then
  if p_item not in('center','triple','double','outer') or p_item is null then raise exception 'CD3_L233_ITEM';end if;
  select * into dr from crims_economy.l233_dart where user_id=u and epoch=e and slot=p_slot;
  if not found or dr.done_at is not null or dr.shots>=3 then raise exception 'CD3_L233_NOT_READY';end if;
  points:=case when crims_economy.l232_random(100)<68 then case p_item when 'center' then 50 when 'triple' then 30 when 'double' then 20 else 10 end+crims_economy.l232_random(11)-5 else crims_economy.l232_random(6) end;
  dr.score:=dr.score+points;dr.shots:=dr.shots+1;dr.history:=dr.history||jsonb_build_array(jsonb_build_object('zone',p_item,'points',points));
  if dr.shots=3 then
   mult:=case when dr.score>=120 then 1.05 when dr.score>=85 then .8 when dr.score>=50 then .35 else 0 end;
   income:=round(dr.bet*mult,2);d:=crims_economy.l232_cash(d,'money',income);dr.done_at:=n;dr.payout:=income;
  end if;
  update crims_economy.l233_dart set score=dr.score,shots=dr.shots,history=dr.history,done_at=dr.done_at,payout=dr.payout where user_id=u and epoch=e;
  outc:=jsonb_build_object('points',points,'score',dr.score,'shots',dr.shots,'payout',dr.payout,'done',dr.done_at is not null);
 else raise exception 'CD3_L232_ACTION';end if;
 v:=crims_economy.l231_vector(d::text);if v is null then raise exception 'CD3_L232_INVALID_RESULT';end if;
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data) values(u,p_slot,txid_current(),s.updated_at,d);
 update public.saves set data=d::text,money=(v->>'money')::double precision,client_ver='v238'
  where user_id=u and slot=p_slot and updated_at=s.updated_at returning * into saved;
 get diagnostics affected=row_count;
 if affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=u and slot=p_slot and xid=txid_current()) then raise exception 'CD3_L232_GUARD';end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
 values(u,p_slot,p_request,p_action,args,b,crims_economy.l231_vector(saved.data),outc,saved.updated_at);
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into changed from jsonb_each(saved.data::jsonb) x(k,value) where value is distinct from s.data::jsonb->k and k not in('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into removed from jsonb_object_keys(s.data::jsonb) x(k) where not(saved.data::jsonb ? k) and k not in('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',saved.updated_at,'outcome',outc,'patch',changed,'removed',removed,'data',saved.data);
end $$;

create or replace function crims_economy.l238_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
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

 elsif p_action='l238_ach' then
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
end $$;

create or replace function crims_economy.l241_club_strength(p_user uuid)
returns integer language plpgsql stable set search_path='' as $$
declare v_data jsonb; v_sum numeric:=0; v_n int:=0; v_player jsonb; v_ovr numeric; v_best int:=40; v_players jsonb;
begin
 for v_data in select data::jsonb from public.saves where user_id=p_user loop
  v_sum:=0; v_n:=0;
  v_players:=v_data#>'{clubTeam,players}';
  if jsonb_typeof(v_players)='array' then
   for v_player in select value from jsonb_array_elements(v_players) loop
    v_ovr:=crims_economy.safe_num(v_player->>'ovr');
    if v_ovr is null then v_ovr:=50; end if;
    v_sum:=v_sum+least(80, greatest(40, v_ovr));
    v_n:=v_n+1;
   end loop;
  end if;
  if v_n>0 then v_best:=greatest(v_best, least(80, greatest(40, round(v_sum/v_n)::int))); end if;
 end loop;
 return v_best;
exception when others then
 return 40;
end $$;

revoke execute on function crims_economy.l231_reason(jsonb,jsonb,boolean),
 crims_economy.l233_rank(integer),
 crims_economy.l241_job_wage(text,numeric,integer,boolean),
 crims_economy.l233_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l238_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l241_club_strength(uuid)
 from public, anon, authenticated;
