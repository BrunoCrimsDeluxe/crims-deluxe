-- Lote 238: expedientes menores, manutenção dos negócios e tesouro.
-- Não altera saldos existentes. Coletas futuras usam a renda líquida.

alter table crims_economy.l233_shift add column if not exists window_start timestamptz;
alter table crims_economy.l233_shift add column if not exists parts integer not null default 0;

update crims_economy.l233_shift
 set window_start=coalesce(window_start,started_at),
     parts=case when claimed_at is null then coalesce(parts,0) else greatest(coalesce(parts,0),1) end
 where user_id is not null;

-- Manutenção 10%–25% só sobre a renda do negócio, nunca sobre a carteira.
create or replace function crims_economy.l233_biz_pay(u uuid,sl smallint,e timestamptz,n timestamptz)
returns numeric language plpgsql set search_path='' as $$
declare v_x record; v_periods integer; v_gross numeric:=0; v_net numeric:=0; v_rate numeric; v_take numeric; v_g numeric; v_on boolean;
begin
 v_on:=crims_economy.l238_on();
 for v_x in select a.k,a.level,a.invested,a.paid_at,c.base_income from crims_economy.l233_asset a join crims_economy.l233_catalog c on c.k=a.k
  where a.user_id=u and a.slot=sl and a.epoch=e and c.kind='biz' for update of a loop
  v_periods:=least(72,crims_economy.l232_periods(v_x.paid_at,n));
  if v_periods>0 then
   v_g:=v_periods*crims_economy.l233_income(v_x.base_income,v_x.level,v_x.invested);
   if v_on then
    v_rate:=crims_economy.l238_upkeep_rate(v_x.level);
    v_take:=round(v_g*v_rate,2);
    v_net:=v_net+round(v_g-v_take,2);
    perform crims_economy.l238_tesouro(v_take);
   else
    v_net:=v_net+v_g;
   end if;
   v_gross:=v_gross+v_g;
   update crims_economy.l233_asset a set paid_at=a.paid_at+make_interval(secs=>v_periods*1200)
    where a.user_id=u and a.slot=sl and a.epoch=e and a.k=v_x.k;
  end if;
 end loop;
 return v_net;
end $$;

create or replace function crims_economy.l233_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); e timestamptz; s public.saves%rowtype; saved public.saves%rowtype;
 b jsonb; d jsonb; v jsonb; outc jsonb:='{}'; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item); receipt crims_economy.l232_receipts%rowtype;
 c crims_economy.l233_catalog%rowtype; a crims_economy.l233_asset%rowtype; sh crims_economy.l233_shift%rowtype; dr crims_economy.l233_dart%rowtype; bt crims_economy.l233_batch%rowtype;
 cost numeric; income numeric:=0; lv int; qty int; available int; xp int; points int; mult numeric; changed jsonb; removed jsonb; affected int;
 v_parts int; v_win timestamptz; v_next timestamptz; v_l238 boolean;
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
  income:=round(c.base_income*.85)*qty;d:=crims_economy.l232_cash(d,'money',income);
  update crims_economy.l233_stock set qty=0 where user_id=u and slot=p_slot and epoch=e and k=c.k;
  outc:=jsonb_build_object('product',c.k,'quantity',qty,'money',income);
 elsif p_action='l233_job_start' then
  if c.k is null or c.kind<>'job' then raise exception 'CD3_L233_ITEM';end if;
  v_l238:=crims_economy.l238_on();
  select * into sh from crims_economy.l233_shift where user_id=u and epoch=e;
  if not v_l238 then
   if sh.user_id is not null and (sh.claimed_at is null or sh.started_at+interval '20 minutes'>n) then raise exception 'CD3_L232_COOLDOWN'; end if;
   select j.xp into xp from crims_economy.l233_job_xp j where user_id=u and epoch=e and k=c.k;
   income:=round(c.base_income*20*crims_economy.l233_rank(coalesce(xp,0)),2);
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
   income:=round(c.base_income*20*crims_economy.l233_rank(coalesce(xp,0))/4,2);
   insert into crims_economy.l233_shift(user_id,epoch,slot,k,started_at,ready_at,wage,window_start,parts,claimed_at)
     values(u,e,p_slot,c.k,n,n+interval '5 seconds',income,v_win,v_parts,null)
     on conflict(user_id,epoch) do update set slot=excluded.slot,k=excluded.k,started_at=n,ready_at=excluded.ready_at,wage=excluded.wage,claimed_at=null,window_start=excluded.window_start,parts=excluded.parts;
   v_next:=n+interval '5 seconds';
   outc:=jsonb_build_object('job',c.k,'ready_at',v_next,'wage',income,'parts',v_parts,'window_start',v_win);
  end if;
 elsif p_action='l233_job_claim' then
  select * into sh from crims_economy.l233_shift where user_id=u and epoch=e and slot=p_slot;
  if not found or sh.claimed_at is not null or sh.ready_at>n then raise exception 'CD3_L233_NOT_READY';end if;
  d:=crims_economy.l232_cash(d,'money',sh.wage);
  if crims_economy.l238_on() then
   update crims_economy.l233_shift set claimed_at=n, parts=coalesce(crims_economy.l233_shift.parts,0)+1 where user_id=u and epoch=e;
   insert into crims_economy.l233_job_xp(user_id,epoch,k,xp) values(u,e,sh.k,5)
     on conflict(user_id,epoch,k) do update set xp=crims_economy.l233_job_xp.xp+5;
   outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',5);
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

create or replace function public.l233_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); e timestamptz; n timestamptz:=clock_timestamp(); en boolean; sh jsonb; dr jsonb; qw timestamptz; qs int:=0;
 next_job timestamptz; shrow crims_economy.l233_shift%rowtype;
begin
 if u is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 select enabled into en from crims_economy.l233_config where id=1;
 if not en then return jsonb_build_object('enabled',false);end if;
 if not exists(select 1 from public.saves where user_id=u and slot=p_slot) then return jsonb_build_object('enabled',true,'no_save',true);end if;
 e:=crims_economy.l232_reset_at(u);
 select * into shrow from crims_economy.l233_shift s where user_id=u and epoch=e;
 if found then
  sh:=to_jsonb(shrow)-'user_id'-'epoch';
  if shrow.claimed_at is null then next_job:=shrow.ready_at;
  elsif n>=coalesce(shrow.window_start,shrow.started_at)+interval '20 minutes' then next_job:=n;
  elsif coalesce(shrow.parts,0)>=4 then next_job:=coalesce(shrow.window_start,shrow.started_at)+interval '20 minutes';
  else next_job:=shrow.claimed_at+interval '5 minutes';
  end if;
  if crims_economy.l238_on() then
   sh:=sh||jsonb_build_object('next_at',next_job,'parts_max',4,'shift_minutes',5);
  else
   sh:=sh||jsonb_build_object('next_at',case when shrow.claimed_at is null then shrow.ready_at else shrow.started_at+interval '20 minutes' end,'parts_max',1,'shift_minutes',20);
  end if;
 end if;
 select to_jsonb(s)-'user_id'-'epoch' into dr from crims_economy.l233_dart s where user_id=u and epoch=e;
 select window_start,started into qw,qs from crims_economy.l233_quota where user_id=u and epoch=e;
 if qw is null or n>=qw+interval '20 minutes' then qs:=0; qw:=n; end if;
 return jsonb_build_object('enabled',true,'server_time',n,
  'catalog',(select jsonb_agg(to_jsonb(c) order by kind,k) from crims_economy.l233_catalog c),
  'assets',coalesce((select jsonb_object_agg(a.k,jsonb_build_object(
     'level',a.level,'invested',a.invested,'paid_at',a.paid_at,
     'gross',case when c.kind='biz' then crims_economy.l233_income(c.base_income,a.level,a.invested) else 0 end,
     'upkeep',case when c.kind='biz' and crims_economy.l238_on() then round(crims_economy.l233_income(c.base_income,a.level,a.invested)*crims_economy.l238_upkeep_rate(a.level),2) else 0 end,
     'income',case when c.kind='biz' then round(crims_economy.l233_income(c.base_income,a.level,a.invested)*(case when crims_economy.l238_on() then 1-crims_economy.l238_upkeep_rate(a.level) else 1 end),2) else 0 end,
     'due',case when c.kind='biz' then least(72,crims_economy.l232_periods(a.paid_at,n))*round(crims_economy.l233_income(c.base_income,a.level,a.invested)*(case when crims_economy.l238_on() then 1-crims_economy.l238_upkeep_rate(a.level) else 1 end),2) else 0 end
   )) from crims_economy.l233_asset a join crims_economy.l233_catalog c on c.k=a.k where a.user_id=u and a.slot=p_slot and a.epoch=e),'{}'::jsonb),
  'batches',coalesce((select jsonb_object_agg(factory,to_jsonb(b)-'user_id'-'slot'-'epoch') from crims_economy.l233_batch b where user_id=u and slot=p_slot and epoch=e),'{}'::jsonb),
  'stock',coalesce((select jsonb_object_agg(k,qty) from crims_economy.l233_stock where user_id=u and slot=p_slot and epoch=e),'{}'::jsonb),
  'xp',coalesce((select jsonb_object_agg(k,xp) from crims_economy.l233_job_xp where user_id=u and epoch=e),'{}'::jsonb),'shift',sh,'dart',dr,
  'quota',jsonb_build_object('started',qs,'limit',6,'window_start',qw,'resets_at',qw+interval '20 minutes'));
end $$;

revoke execute on function crims_economy.l233_biz_pay(uuid,smallint,timestamptz,timestamptz),
 crims_economy.l233_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
revoke execute on function public.l233_status(smallint) from public,anon;
grant execute on function public.l233_status(smallint) to authenticated;
