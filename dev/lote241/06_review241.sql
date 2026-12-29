-- Lote 241 revisão: correções do bloqueio. O gate de versão fica no arquivo 07.
-- Saldo inicial até R$ 5.000 vale mesmo com o lote desligado.

create or replace function crims_economy.l231_reason(b jsonb,a jsonb,is_new boolean)
returns text language plpgsql immutable set search_path='' as $$
declare k text; av numeric; bv numeric; neta numeric:=0; netb numeric:=0;
begin
 if a is null then return 'INVALID_ACCOUNT'; end if;
 if is_new then
  if (a->>'money')::numeric<=5000 and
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


create or replace function crims_economy.l241_pres_mul(p_user uuid, p_slot smallint)
returns numeric language sql stable set search_path='' as $$
 select 1 + least(0.50, 0.25 * coalesce((select pres from crims_economy.l236_progress where user_id=p_user and slot=p_slot), 0))
$$;

create or replace function crims_economy.l233_biz_pay(u uuid,sl smallint,e timestamptz,n timestamptz)
returns numeric language plpgsql set search_path='' as $$
declare
 v_x record;
 v_periods integer;
 v_gross numeric:=0;
 v_net numeric:=0;
 v_rate numeric;
 v_take numeric;
 v_g numeric;
 v_on boolean;
 v_cut timestamptz;
 v_old integer;
 v_new integer;
begin
 v_on:=crims_economy.l238_on();
 v_cut:=crims_economy.l241_cut();
 for v_x in select a.k,a.level,a.invested,a.paid_at,c.base_income from crims_economy.l233_asset a join crims_economy.l233_catalog c on c.k=a.k
  where a.user_id=u and a.slot=sl and a.epoch=e and c.kind='biz' loop
  if crims_economy.l241_on() then
   v_old:=greatest(0, crims_economy.l232_periods(v_x.paid_at, least(n, v_cut)));
   v_new:=least(24, greatest(0, crims_economy.l232_periods(greatest(v_x.paid_at, v_cut), n)));
   v_g:=v_old*round((v_x.base_income*1.5*v_x.level+v_x.invested*.015)*0.45,2)
      + v_new*round((v_x.base_income*1.5*v_x.level+v_x.invested*.015)*0.18,2);
   v_periods:=v_old+v_new;
  else
   v_periods:=least(72,crims_economy.l232_periods(v_x.paid_at,n));
   v_g:=v_periods*crims_economy.l233_income(v_x.base_income,v_x.level,v_x.invested);
  end if;
  if v_periods>0 then
   if v_on then
    v_rate:=crims_economy.l238_upkeep_rate(v_x.level);
    v_take:=round(v_g*v_rate,2);
    v_net:=v_net+round(v_g-v_take,2);
    perform crims_economy.l238_tesouro(v_take);
   else
    v_net:=v_net+v_g;
   end if;
   v_gross:=v_gross+v_g;
   update crims_economy.l233_asset a set paid_at=case when crims_economy.l241_on() then n else a.paid_at+make_interval(secs=>v_periods*1200) end
    where a.user_id=u and a.slot=sl and a.epoch=e and a.k=v_x.k;
  end if;
 end loop;
 if crims_economy.l241_on() then
  v_net:=round(v_net*crims_economy.l241_pres_mul(u,sl),2);
 end if;
 return v_net;
end $$;

create or replace function crims_economy.l239_accrue(p_user uuid,p_epoch timestamptz,p_slot smallint,p_now timestamptz)
returns numeric language plpgsql set search_path='' as $$
declare
 v_row crims_economy.l239_prop%rowtype;
 v_cat crims_economy.l239_catalog%rowtype;
 v_hours numeric;
 v_rent numeric;
 v_vac numeric;
 v_net numeric:=0;
 v_day date:=(p_now at time zone 'utc')::date;
 v_paid numeric;
 v_room numeric;
 v_cond int;
 v_cap numeric:=crims_economy.l239_cap();
 v_cut timestamptz;
 v_old_h numeric;
 v_new_h numeric;
 v_new_rate numeric;
begin
 if crims_economy.l241_on() then
  v_cap:=coalesce((select rent_cap from crims_economy.l241_config where id=1),500000);
 end if;
 v_cut:=crims_economy.l241_cut();
 for v_row in select * from crims_economy.l239_prop where user_id=p_user and epoch=p_epoch and slot=p_slot and sold_at is null
 loop
  select * into v_cat from crims_economy.l239_catalog where k=v_row.k;
  v_hours:=least(24, greatest(0, extract(epoch from (p_now-v_row.claimed_at))/3600));
  v_cond:=greatest(20, v_row.cond - floor(v_hours)::int);
  if crims_economy.l241_on() and v_row.claimed_at < v_cut then
   v_old_h:=least(v_hours, greatest(0, extract(epoch from (v_cut-v_row.claimed_at))/3600));
   v_new_h:=greatest(0, v_hours-v_old_h);
   select rent_hour into v_new_rate from crims_economy.l241_rent where k=v_row.k;
   v_new_rate:=coalesce(v_new_rate, v_cat.rent_hour);
   v_rent:=round((v_cat.rent_hour*v_old_h + v_new_rate*v_new_h) * v_cond / 100.0, 2);
  elsif crims_economy.l241_on() then
   select rent_hour into v_new_rate from crims_economy.l241_rent where k=v_row.k;
   v_rent:=round(coalesce(v_new_rate,v_cat.rent_hour) * v_hours * v_cond / 100.0, 2);
  else
   v_rent:=round(v_cat.rent_hour * v_hours * v_cond / 100.0, 2);
  end if;
  if v_cond<70 then
   v_vac:=round(v_row.paid * 0.0002 * (v_hours/24), 2);
  else
   v_vac:=0;
  end if;
  v_net:=v_net + greatest(0, v_rent - v_vac);
  update crims_economy.l239_prop set claimed_at=p_now, cond=v_cond
   where user_id=p_user and epoch=p_epoch and slot=p_slot and id=v_row.id;
 end loop;
 select coalesce(sum(paid),0) into v_paid from crims_economy.l239_rent_day where user_id=p_user and epoch=p_epoch and day=v_day;
 v_paid:=coalesce(v_paid,0);
 v_room:=greatest(0, v_cap-v_paid);
 if v_net>v_room then v_net:=v_room; end if;
 if v_net>0 then
  insert into crims_economy.l239_rent_day(user_id,epoch,slot,day,paid) values(p_user,p_epoch,p_slot,v_day,v_net)
   on conflict(user_id,epoch,slot,day) do update set paid=crims_economy.l239_rent_day.paid+excluded.paid;
 end if;
 return v_net;
end $$;

create or replace function crims_economy.l233_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); e timestamptz; s public.saves%rowtype; saved public.saves%rowtype;
 b jsonb; d jsonb; v jsonb; outc jsonb:='{}'; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item); receipt crims_economy.l232_receipts%rowtype;
 c crims_economy.l233_catalog%rowtype; a crims_economy.l233_asset%rowtype; sh crims_economy.l233_shift%rowtype; dr crims_economy.l233_dart%rowtype; bt crims_economy.l233_batch%rowtype;
 cost numeric; income numeric:=0; lv int; qty int; available int; xp int; points int; mult numeric; changed jsonb; removed jsonb; affected int;
 v_parts int; v_win timestamptz; v_next timestamptz; v_l238 boolean;
 v_cxp int; v_clv int; v_unit numeric; v_oldp numeric;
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
  if crims_economy.l241_on() and coalesce((select hits from crims_economy.l241_day where user_id=u and epoch=e and slot=p_slot and day=(n at time zone 'utc')::date and k='shift'),0) >= coalesce((select job_shift_cap from crims_economy.l241_config where id=1),48) then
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
    insert into crims_economy.l241_day(user_id,epoch,slot,day,k,hits) values(u,e,p_slot,(n at time zone 'utc')::date,'job',1)
     on conflict(user_id,epoch,slot,day,k) do update set hits=crims_economy.l241_day.hits+1;
    if coalesce(sh.parts,0)+1>=4 then
     insert into crims_economy.l233_job_xp(user_id,epoch,k,xp) values(u,e,sh.k,25)
      on conflict(user_id,epoch,k) do update set xp=crims_economy.l233_job_xp.xp+25;
     insert into crims_economy.l241_day(user_id,epoch,slot,day,k,hits) values(u,e,p_slot,(n at time zone 'utc')::date,'shift',1)
      on conflict(user_id,epoch,slot,day,k) do update set hits=crims_economy.l241_day.hits+1;
     v_cxp:=coalesce((d->>'xp')::int,0)+25;
     v_clv:=greatest(1,coalesce((d->>'lv')::int,1));
     while v_cxp>=v_clv*100 loop
      v_cxp:=v_cxp-v_clv*100; v_clv:=v_clv+1;
      d:=jsonb_set(d,'{res}',to_jsonb(coalesce((d->>'res')::int,0)+10),true);
     end loop;
     d:=jsonb_set(jsonb_set(d,'{xp}',to_jsonb(v_cxp),true),'{lv}',to_jsonb(v_clv),true);
     outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',25,'lv',v_clv);
    else
     outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',0);
    end if;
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
  if crims_economy.l241_on() and v_crime>6 then v_crime:=least(6,(v_crime*6)/11); end if;
  v_need:=case v_crime when 0 then 1 when 1 then 2 when 2 then 4 when 3 then 8 when 4 then 1 when 5 then 2 when 6 then 3 when 7 then 5 when 8 then 6 when 9 then 7 when 10 then 10 else 14 end;
  if v_lv<v_need then raise exception 'CD3_L238_LEVEL'; end if;
  v_pres:=coalesce((select p.pres from crims_economy.l236_progress p where p.user_id=v_user and p.slot=p_slot),0);
  if not crims_economy.l241_on() and v_pres < (case when v_crime=0 or v_crime=1 then 0 when v_crime=2 or v_crime=3 or v_crime=4 then 2 else 3 end) then raise exception 'CD3_L238_PRESTIGE'; end if;
  if exists(select 1 from crims_economy.l238_usage where user_id=v_user and epoch=v_epoch and k='crime:cd:'||v_crime and window_start+interval '20 seconds'>v_now) then
   raise exception 'CD3_L232_COOLDOWN';
  end if;
  if coalesce((select paid from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='crpay' and k=(v_now at time zone 'utc')::date::text),0)>= (case when crims_economy.l241_on() then coalesce((select crime_cap from crims_economy.l241_config where id=1),60000) else 50000 end) then
   raise exception 'CD3_L238_CAP';
  end if;
  perform crims_economy.l238_take(v_user,v_epoch,'crime',true);
  perform crims_economy.l238_take(v_user,v_epoch,'crime',false);
  insert into crims_economy.l238_usage(user_id,epoch,k,window_start,n) values(v_user,v_epoch,'crime:cd:'||v_crime,v_now,1)
   on conflict(user_id,epoch,k) do update set window_start=v_now, n=1;
  if crims_economy.l241_on() then
   v_lo:=case v_crime when 0 then 540 when 1 then 900 when 2 then 1500 when 3 then 2400 when 4 then 3600 when 5 then 4800 else 5600 end;
   v_hi:=case v_crime when 0 then 700 when 1 then 1200 when 2 then 1900 when 3 then 3000 when 4 then 4300 when 5 then 5600 else 6300 end;
   v_need:=case v_crime when 0 then 1 when 1 then 3 when 2 then 5 when 3 then 8 when 4 then 11 when 5 then 14 else 18 end;
   if v_lv<v_need then raise exception 'CD3_L238_LEVEL'; end if;
  else
   v_lo:=case v_crime when 0 then 200 when 1 then 800 when 2 then 2000 when 3 then 10000 when 4 then 120 when 5 then 600 when 6 then 1500 when 7 then 2500 when 8 then 4000 when 9 then 7000 when 10 then 15000 else 32000 end;
   v_hi:=case v_crime when 0 then 400 when 1 then 1600 when 2 then 4000 when 3 then 20000 when 4 then 300 when 5 then 1400 when 6 then 3200 when 7 then 5200 when 8 then 8500 when 9 then 15000 when 10 then 32000 else 65000 end;
  end if;
  v_chance:=case v_crime when 0 then 75 when 1 then 60 when 2 then 50 when 3 then 35 when 4 then 82 when 5 then 65 when 6 then 58 when 7 then 50 when 8 then 55 when 9 then 40 when 10 then 32 else 25 end;
  v_roll:=crims_economy.l232_random(100);
  if v_roll<v_chance then
   v_income:=v_lo+crims_economy.l232_random((v_hi-v_lo+1)::int);
   if coalesce((select sum(paid) from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='crpay' and k=(v_now at time zone 'utc')::date::text),0)+v_income>(case when crims_economy.l241_on() then coalesce((select crime_cap from crims_economy.l241_config where id=1),60000) else 50000 end) then
    raise exception 'CD3_L238_CAP';
   end if;
   insert into crims_economy.l238_once(user_id,epoch,kind,k,paid)
    values(v_user,v_epoch,'crpay',(v_now at time zone 'utc')::date::text,v_income)
    on conflict(user_id,epoch,kind,k) do update set paid=crims_economy.l238_once.paid+excluded.paid;
   v_data:=crims_economy.l232_cash(v_data,'money',v_income);
   v_out:=jsonb_build_object('ok',true,'money',v_income,'fine',0,'jail',0,'crime',v_crime,'energy',case v_crime when 0 then 8 when 1 then 15 when 2 then 20 when 3 then 35 when 4 then 6 when 5 then 12 when 6 then 18 when 7 then 22 when 8 then 25 when 9 then 30 when 10 then 40 else 50 end,'xp',case v_crime when 0 then 16 when 1 then 30 when 2 then 40 when 3 then 70 when 4 then 12 when 5 then 24 when 6 then 36 when 7 then 44 when 8 then 50 when 9 then 60 when 10 then 80 else 100 end);
  else
   v_cost:=0;
   if crims_economy.l232_random(100)<45 then
    v_cost:=least(coalesce((v_data->>'money')::numeric,0),500);
    if v_cost>0 then v_data:=crims_economy.l232_cash(v_data,'money',-v_cost); end if;
    v_out:=jsonb_build_object('ok',false,'fine',v_cost,'jail',20,'crime',v_crime,'energy',case v_crime when 0 then 8 when 1 then 15 when 2 then 20 when 3 then 35 when 4 then 6 when 5 then 12 when 6 then 18 when 7 then 22 when 8 then 25 when 9 then 30 when 10 then 40 else 50 end,'xp',0);
   else
    v_out:=jsonb_build_object('ok',false,'fine',0,'jail',0,'hurt',1,'crime',v_crime,'energy',case v_crime when 0 then 8 when 1 then 15 when 2 then 20 when 3 then 35 when 4 then 6 when 5 then 12 when 6 then 18 when 7 then 22 when 8 then 25 when 9 then 30 when 10 then 40 else 50 end,'xp',0);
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

create or replace function crims_economy.l241_networth(p_user uuid, p_slot smallint, p_data jsonb)
returns numeric language plpgsql stable set search_path='' as $$
declare
 v_epoch timestamptz:=crims_economy.l232_reset_at(p_user);
 v_sum numeric:=0;
begin
 v_sum:=coalesce((p_data->>'money')::numeric,0)+coalesce((p_data->>'bank')::numeric,0);
 v_sum:=v_sum-coalesce((p_data->>'loan')::numeric,0);
 v_sum:=v_sum+coalesce((select sum(invested) from crims_economy.l233_asset where user_id=p_user and slot=p_slot and epoch=v_epoch),0);
 v_sum:=v_sum+coalesce((select sum(principal) from crims_economy.l232_fii where user_id=p_user and slot=p_slot and principal>0 and started_at>v_epoch),0);
 v_sum:=v_sum+coalesce((select sum(principal) from crims_economy.l232_cdb where user_id=p_user and slot=p_slot and redeemed_at is null and started_at>v_epoch),0);
 v_sum:=v_sum+coalesce((select sum(paid) from crims_economy.l239_prop where user_id=p_user and slot=p_slot and epoch=v_epoch and sold_at is null),0);
 v_sum:=v_sum+coalesce((select sum(cash) from crims_economy.l240_bank where user_id=p_user and slot=p_slot and epoch=v_epoch),0);
 v_sum:=v_sum-coalesce((select sum(due) from crims_economy.l240_loan where borrower=p_user and borrower_slot=p_slot and paid_at is null),0);
 return greatest(0,v_sum);
end $$;

create or replace function crims_economy.l241_apply(p_slot smallint, p_request uuid, p_revision timestamptz, p_action text, p_amount numeric, p_item text)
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
 v_pres int;
 v_worth numeric;
 v_jobs numeric;
 v_pay numeric;
 v_seed jsonb;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l241_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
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
 v_data:=v_save.data::jsonb-'l224journal';
 if v_before is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;

 if p_action='l241_story' then
  if coalesce(p_item,'')<>'0' then raise exception 'CD3_L233_ITEM'; end if;
  if coalesce((v_data->>'ch')::int,0)<>0 then raise exception 'CD3_L233_NOT_READY'; end if;
  select coalesce(sum(xp),0) into v_jobs from crims_economy.l233_job_xp where user_id=v_user and epoch=v_epoch;
  if v_jobs<75 then raise exception 'CD3_L238_ACH'; end if;
  if exists(select 1 from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='story' and k='0') then
   v_data:=jsonb_set(v_data,'{ch}','1'::jsonb,true);
   v_out:=jsonb_build_object('story',0,'money',0,'ch',1,'again',true);
  else
   v_pay:=1500;
   insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(v_user,v_epoch,'story','0',v_pay);
   v_data:=crims_economy.l232_cash(v_data,'money',v_pay);
   v_data:=jsonb_set(v_data,'{ch}','1'::jsonb,true);
   v_out:=jsonb_build_object('story',0,'money',v_pay,'ch',1);
  end if;

 elsif p_action='l241_prestige' then
  if exists(select 1 from crims_economy.l240_loan where borrower=v_user and borrower_slot=p_slot and paid_at is null) then raise exception 'CD3_L240_DEBT'; end if;
  v_worth:=crims_economy.l241_networth(v_user,p_slot,v_data);
  if v_worth<3000000 then raise exception 'CD3_L238_LEVEL'; end if;
  v_pres:=coalesce((select pres from crims_economy.l236_progress where user_id=v_user and slot=p_slot), coalesce((v_data->>'pres')::int,0))+1;
  delete from crims_economy.l233_batch where user_id=v_user and slot=p_slot and epoch=v_epoch;
  delete from crims_economy.l233_stock where user_id=v_user and slot=p_slot and epoch=v_epoch;
  delete from crims_economy.l233_asset where user_id=v_user and slot=p_slot and epoch=v_epoch;
  delete from crims_economy.l232_cdb where user_id=v_user and slot=p_slot;
  delete from crims_economy.l232_fii where user_id=v_user and slot=p_slot;
  delete from crims_economy.l240_bank where user_id=v_user and slot=p_slot;
  update crims_economy.l239_prop set sold_at=v_now where user_id=v_user and slot=p_slot and epoch=v_epoch and sold_at is null;
  insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
   values(v_user,p_slot,v_pres,1,0,v_pres,1,v_now)
   on conflict(user_id,slot) do update set pres=v_pres, lv=1, xp=0, seen_at=v_now;
  v_seed:=jsonb_build_object(
   'money',5000,'bank',0,'loan',0,'day',1,'lv',1,'xp',0,'pres',v_pres,'mult',1,
   'hp',100,'en',100,'hu',100,'th',100,'res',0,'heat',0,'jail',0,'hosp',0,
   'cdb','[]'::jsonb,'fii',jsonb_build_object('principal',0,'earned',0,'lastPaidDay',1),
   'l214ver',241,'last',(extract(epoch from v_now)*1000)::bigint,
   'ch',coalesce((v_data->>'ch')::int,0),
   'ach',coalesce(v_data->'ach','{}'::jsonb)
  );
  if v_data ? 'l51r' then v_seed:=jsonb_set(v_seed,'{l51r}',v_data->'l51r',true); end if;
  if v_data ? 'l53a' then v_seed:=jsonb_set(v_seed,'{l53a}',v_data->'l53a',true); end if;
  if v_data ? 'l86z' then v_seed:=jsonb_set(v_seed,'{l86z}',v_data->'l86z',true); end if;
  if v_data ? 'l59u' then v_seed:=jsonb_set(v_seed,'{l59u}',v_data->'l59u',true); end if;
  if v_data ? 'l168c' then v_seed:=jsonb_set(v_seed,'{l168c}',v_data->'l168c',true); end if;
  if v_data ? 'fp' then v_seed:=jsonb_set(v_seed,'{fp}',v_data->'fp',true); end if;
  if v_data ? 'rpg' then v_seed:=jsonb_set(v_seed,'{rpg}',v_data->'rpg',true); end if;
  if v_data ? 'relics' then v_seed:=jsonb_set(v_seed,'{relics}',v_data->'relics',true); end if;
  if v_data ? 'oasis' then v_seed:=jsonb_set(v_seed,'{oasis}',v_data->'oasis',true); end if;
  if v_data ? 'l82' then v_seed:=jsonb_set(v_seed,'{l82}',v_data->'l82',true); end if;
  if v_data ? 'st' then v_seed:=jsonb_set(v_seed,'{st}',v_data->'st',true); end if;
  if v_data->'l48' ? 'ap' then v_seed:=jsonb_set(v_seed,'{l48}',jsonb_build_object('ap',v_data#>'{l48,ap}','news','[]'::jsonb,'unseen',0),true); end if;
  v_seed:=jsonb_set(v_seed,'{mult}',to_jsonb(1+least(0.50,0.25*v_pres)),true);
  insert into crims_economy.l236_permits(user_id,slot,request_id,revision,pres_from,pres_to,nw)
   values(v_user,p_slot,p_request,v_save.updated_at,v_pres-1,v_pres,v_worth);
  v_data:=v_seed;
  v_out:=jsonb_build_object('prestige',true,'pres',v_pres,'money',5000,'bonus',least(0.50,0.25*v_pres),'worth',v_worth);
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 return crims_economy.l238_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $$;

create or replace function public.l241_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
 v_now timestamptz:=clock_timestamp();
begin
 if v_user is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if not crims_economy.l241_on() then return jsonb_build_object('enabled',false); end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 update crims_economy.l240_entry e set open=false
  where e.user_id=v_user and e.epoch=v_epoch and e.slot=p_slot and e.kind='league' and e.open and coalesce(e.returned,0)>0
    and coalesce(e.touched_at,e.opened_at) < v_now-interval '6 hours'
    and not exists (
     select 1 from public.saves s
      where s.user_id=v_user and s.slot=p_slot
        and coalesce((s.data::jsonb#>>'{football,clubLeague,finished}')::boolean, true)=false
        and (s.data::jsonb#>>'{l240ent,league}' is null or s.data::jsonb#>>'{l240ent,league}'=e.id::text)
    );
 return jsonb_build_object(
  'enabled',true,
  'server_time',v_now,
  'jobs',coalesce((select sum(xp) from crims_economy.l233_job_xp where user_id=v_user and epoch=v_epoch),0),
  'pres',coalesce((select pres from crims_economy.l236_progress where user_id=v_user and slot=p_slot),0),
  'crime_cap',(select crime_cap from crims_economy.l241_config where id=1),
  'guitar_cap',(select guitar_cap from crims_economy.l241_config where id=1),
  'rent_cap',(select rent_cap from crims_economy.l241_config where id=1),
  'ach',jsonb_build_object('cr1',500,'cr25',2000,'lv5',1000,'lv10',2500,'lv20',4000,'lv30',6000,'job50',1500)
 );
end $$;


create or replace function crims_economy.l236_apply_prestige(p_slot smallint, p_request uuid, p_revision timestamptz)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); s public.saves%rowtype; d jsonb; st jsonb; nw numeric; rec crims_economy.l236_receipts%rowtype; permit crims_economy.l236_permits%rowtype;
begin
 if crims_economy.l241_on() then raise exception 'CD3_L241_PRESTIGE'; end if;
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


create or replace function public.l239_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
 v_now timestamptz:=clock_timestamp();
begin
 if v_user is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if not crims_economy.l239_on() then return jsonb_build_object('enabled',false); end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 return jsonb_build_object(
  'enabled',true,
  'server_time',v_now,
  'catalog',(select jsonb_agg(jsonb_build_object('k',c.k,'t',c.t,'b',c.b,'area',c.area,'price',c.price,'need_lv',c.need_lv,
     'rent_hour',case when crims_economy.l241_on() then coalesce(r.rent_hour,c.rent_hour) else c.rent_hour end,
     'payback_h',case when crims_economy.l241_on() then coalesce(r.payback_h,round(c.price/c.rent_hour,1)) else round(c.price/c.rent_hour,1) end) order by c.price)
     from crims_economy.l239_catalog c left join crims_economy.l241_rent r on r.k=c.k),
  'owned',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'k',p.k,'paid',p.paid,'cond',p.cond,'lv',p.lv,'sale',round(p.paid*0.70,2),
     'rent_hour',case when crims_economy.l241_on() then coalesce(r.rent_hour,c.rent_hour) else c.rent_hour end,'occupied',p.cond>=70) order by p.bought_at)
    from crims_economy.l239_prop p join crims_economy.l239_catalog c on c.k=p.k
    left join crims_economy.l241_rent r on r.k=p.k
    where p.user_id=v_user and p.epoch=v_epoch and p.slot=p_slot and p.sold_at is null),'[]'::jsonb),
  'rent_day',coalesce((select sum(paid) from crims_economy.l239_rent_day where user_id=v_user and epoch=v_epoch and day=(v_now at time zone 'utc')::date),0),
  'rent_cap',case when crims_economy.l241_on() then coalesce((select rent_cap from crims_economy.l241_config where id=1),500000) else crims_economy.l239_cap() end
 );
end $$;


create or replace function crims_economy.l241_club_strength(p_user uuid)
returns integer language plpgsql stable set search_path='' as $$
declare v_data jsonb; v_sum numeric:=0; v_n int:=0; v_player jsonb; v_best int:=40;
begin
 for v_data in select data::jsonb from public.saves where user_id=p_user loop
  v_sum:=0; v_n:=0;
  for v_player in select value from jsonb_array_elements(coalesce(v_data#>'{clubTeam,players}','[]'::jsonb)) loop
   v_sum:=v_sum+coalesce((v_player->>'ovr')::numeric,50); v_n:=v_n+1;
  end loop;
  if v_n>0 then v_best:=greatest(v_best, least(120, greatest(40, round(v_sum/v_n)::int))); end if;
 end loop;
 return v_best;
end $$;

do $liga$
begin
 if to_regclass('public.liga_time') is null then return; end if;
 execute $fn$
create or replace function public.liga_sync(t integer)
returns void language plpgsql security definer set search_path='' as $body$
declare f record; s integer; v_forca integer;
begin
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' then return; end if;
  update public.liga_time lt set nome = fl.clube, forca = case when crims_economy.l241_on() then crims_economy.l241_club_strength(fl.user_id) else greatest(40, least(120, fl.forca)) end, nick = fl.nick
    from public.fut_liga fl where lt.temporada = t and lt.user_id = fl.user_id and fl.ativo;
  for f in select fl.*, coalesce(d.serie, 'C') as serie from public.fut_liga fl
            left join public.liga_div d on d.user_id = fl.user_id
            where fl.ativo and fl.updated_at > now() - interval '14 days'
            and not exists (select 1 from public.liga_time x where x.temporada = t and x.user_id = fl.user_id)
            order by coalesce(d.serie, 'C'), fl.updated_at desc loop
    s := public.liga_vaga(t, f.serie);
    continue when s is null;
    v_forca := case when crims_economy.l241_on() then crims_economy.l241_club_strength(f.user_id) else greatest(40, least(120, f.forca)) end;
    update public.liga_time set user_id = f.user_id, nick = f.nick, nome = f.clube, forca = v_forca
      where temporada = t and slot = s;
    insert into public.liga_div(user_id, serie) values (f.user_id, f.serie) on conflict (user_id) do nothing;
  end loop;
end $body$;
$fn$;
 execute $fn$
create or replace function public.liga_tick()
returns void language plpgsql security definer set search_path='' as $body$
declare T record; g record; h record; a record; x integer; y integer; pz bigint;
  fin bigint[] := array[500000,250000,150000,80000,40000,40000,15000,15000,15000,15000];
  mult double precision[] := array[1, 0.5, 0.25];
  k integer; s integer; nt integer; ch text; chb text; chc text; mv text; sn text;
  v_cut numeric := case when crims_economy.l241_on() then 0.20 else 1 end;
begin
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' then return; end if;
  select * into T from public.liga_temp where not fim order by id desc limit 1;
  if not found then perform public.liga_nova(); return; end if;
  perform public.liga_sync(T.id);
  if now() < T.proxima then return; end if;
  for g in select * from public.liga_jogo where temporada = T.id and rodada = T.rodada + 1 and gc is null loop
    select * into h from public.liga_time where temporada = T.id and slot = g.casa;
    select * into a from public.liga_time where temporada = T.id and slot = g.fora;
    x := public.liga_pois(1.3 * power(h.forca::double precision / a.forca, 2.2) + 0.12);
    y := public.liga_pois(1.0 * power(a.forca::double precision / h.forca, 2.2));
    sn := chr(65 + g.casa / 10);
    update public.liga_jogo set gc = x, gf = y, at = now() where temporada = T.id and rodada = g.rodada and casa = g.casa;
    update public.liga_time set j = j + 1, gp = gp + x, gc = gc + y, pts = pts + case when x > y then 3 when x = y then 1 else 0 end,
      v = v + (x > y)::int, e = (e + (x = y)::int), d = d + (x < y)::int where temporada = T.id and slot = g.casa;
    update public.liga_time set j = j + 1, gp = gp + y, gc = gc + x, pts = pts + case when y > x then 3 when x = y then 1 else 0 end,
      v = v + (y > x)::int, e = (e + (x = y)::int), d = d + (y < x)::int where temporada = T.id and slot = g.fora;
    if h.user_id is not null then pz := round((case when x > y then 10000 when x = y then 3000 else 0 end) * v_cut);
      insert into public.liga_premio (user_id, temporada, rodada, valor, txt) values (h.user_id, T.id, g.rodada, pz,
        format('Série %s R%s: %s %s × %s %s', sn, g.rodada, h.nome, x, y, a.nome)); end if;
    if a.user_id is not null then pz := round((case when y > x then 10000 when x = y then 3000 else 0 end) * v_cut);
      insert into public.liga_premio (user_id, temporada, rodada, valor, txt) values (a.user_id, T.id, g.rodada, pz,
        format('Série %s R%s: %s %s × %s %s', sn, g.rodada, h.nome, x, y, a.nome)); end if;
  end loop;
  update public.liga_temp set rodada = rodada + 1, proxima = now() + intervalo where id = T.id;
  if T.rodada + 1 >= T.total then
    for s in 0..2 loop
      select count(*) into nt from public.liga_time where temporada = T.id and slot between s*10 and s*10+9;
      continue when nt = 0;
      k := 0;
      for g in select * from public.liga_time where temporada = T.id and slot between s*10 and s*10+9
               order by pts desc, (gp - gc) desc, gp desc loop
        k := k + 1;
        if k = 1 then
          if s = 0 then ch := g.nome; elsif s = 1 then chb := g.nome; else chc := g.nome; end if;
        end if;
        if g.user_id is not null then
          mv := null;
          if s > 0 and k <= 2 then mv := 'acesso'; elsif s < 2 and k > nt - 2 then mv := 'rebaixado'; end if;
          insert into public.liga_premio (user_id, temporada, rodada, valor, txt, tipo) values (g.user_id, T.id, T.total,
            round(fin[least(k,10)] * mult[s+1] * v_cut),
            format('Liga Nacional Série %s · temporada %s encerrada: %s terminou em %sº%s', chr(65+s), T.id, g.nome, k,
              case mv when 'acesso' then ' · SUBIU para a Série ' || chr(64+s) when 'rebaixado' then ' · REBAIXADO para a Série ' || chr(66+s) else '' end),
            case when k = 1 then (case s when 0 then 'titulo' when 1 then 'titulo_b' else 'titulo_c' end) else coalesce(mv, 'final') end);
          insert into public.liga_div(user_id, serie, updated_at)
            values (g.user_id, case mv when 'acesso' then chr(64+s) when 'rebaixado' then chr(66+s) else chr(65+s) end, now())
            on conflict (user_id) do update set serie = excluded.serie, updated_at = now();
        end if;
      end loop;
    end loop;
    update public.liga_temp set fim = true, campeao = ch, campeao_b = chb, campeao_c = chc where id = T.id;
    perform public.liga_nova();
  end if;
end $body$;
$fn$;
end
$liga$;


revoke execute on function crims_economy.l231_reason(jsonb,jsonb,boolean),
 crims_economy.l241_pres_mul(uuid,smallint),
 crims_economy.l241_networth(uuid,smallint,jsonb),
 crims_economy.l241_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l233_biz_pay(uuid,smallint,timestamptz,timestamptz),
 crims_economy.l239_accrue(uuid,timestamptz,smallint,timestamptz),
 crims_economy.l233_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l238_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l236_apply_prestige(smallint,uuid,timestamptz),
 crims_economy.l241_club_strength(uuid)
 from public, anon, authenticated;
revoke execute on function public.l241_status(smallint), public.l239_status(smallint) from public, anon;
grant execute on function public.l241_status(smallint), public.l239_status(smallint) to authenticated;
