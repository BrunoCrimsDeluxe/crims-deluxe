-- Lote 241: taxas novas só para ganhos futuros. Turno já aberto mantém o salário gravado.

create or replace function crims_economy.l233_rank(xp integer)
returns numeric language sql stable set search_path='' as $$
 select case
  when crims_economy.l241_on() then case when xp>=90 then 2 when xp>=30 then 1.3 else 1 end
  else case when xp>=360 then 3 when xp>=180 then 2.2 when xp>=90 then 1.7 when xp>=30 then 1.3 else 1 end
 end::numeric
$$;

create or replace function crims_economy.l233_income(base numeric,lv int,capital numeric)
returns numeric language sql stable set search_path='' as $$
 select round((base*1.5*lv+capital*.015) * case when crims_economy.l241_on() then 0.18 else 0.45 end, 2)
$$;

create or replace function crims_economy.l241_job_wage(p_k text, p_base numeric, p_xp integer, p_part boolean)
returns numeric language plpgsql stable set search_path='' as $$
declare
 v_rank numeric:=crims_economy.l233_rank(p_xp);
 v_full numeric;
begin
 if not crims_economy.l241_on() then
  v_full:=round(p_base*20*v_rank,2);
 else
  if p_k='pes' then v_full:=round(1500*v_rank,2);
  else v_full:=round(p_base*20*v_rank*0.25,2);
  end if;
 end if;
 if p_part then return round(v_full/4,2); end if;
 return v_full;
end $$;

create or replace function crims_economy.l241_club_prize(p_data jsonb)
returns numeric language plpgsql set search_path='' as $$
declare
 v_str numeric:=0;
 v_n int:=0;
 v_player jsonb;
 v_roll int;
begin
 for v_player in select value from jsonb_array_elements(coalesce(p_data#>'{clubTeam,players}','[]'::jsonb)) loop
  v_str:=v_str+coalesce((v_player->>'ovr')::numeric,50);
  v_n:=v_n+1;
 end loop;
 if v_n>0 then v_str:=v_str/v_n; else v_str:=50; end if;
 v_roll:=crims_economy.l232_random(100);
 if v_roll < least(80, greatest(20, v_str)) then
  return round((300+crims_economy.l232_random(401))*0.20,2);
 end if;
 if v_roll < least(90, greatest(35, v_str+10)) then
  return round((100+crims_economy.l232_random(101))*0.20,2);
 end if;
 return 0;
end $$;

create or replace function crims_economy.l241_ach_pay(p_item text, p_data jsonb, p_lv int)
returns numeric language plpgsql stable set search_path='' as $$
declare
 v_cr int:=coalesce((p_data#>>'{st,cr}')::int,0);
 v_jobs numeric:=0;
begin
 select coalesce(sum(xp),0) into v_jobs from crims_economy.l233_job_xp where user_id=auth.uid();
 if p_item='cr1' and v_cr>=1 then return 500; end if;
 if p_item='cr25' and v_cr>=25 then return 2000; end if;
 if p_item='lv5' and p_lv>=5 then return 1000; end if;
 if p_item='lv10' and p_lv>=10 then return 2500; end if;
 if p_item='lv20' and p_lv>=20 then return 4000; end if;
 if p_item='lv30' and p_lv>=30 then return 6000; end if;
 if p_item='job50' and v_jobs>=50 then return 1500; end if;
 return 0;
end $$;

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
   update crims_economy.l233_asset a set paid_at=a.paid_at+make_interval(secs=>v_periods*1200)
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
 select paid into v_paid from crims_economy.l239_rent_day where user_id=p_user and epoch=p_epoch and slot=p_slot and day=v_day;
 v_paid:=coalesce(v_paid,0);
 v_room:=greatest(0, v_cap-v_paid);
 if v_net>v_room then v_net:=v_room; end if;
 if v_net>0 then
  insert into crims_economy.l239_rent_day(user_id,epoch,slot,day,paid) values(p_user,p_epoch,p_slot,v_day,v_net)
   on conflict(user_id,epoch,slot,day) do update set paid=crims_economy.l239_rent_day.paid+excluded.paid;
 end if;
 return v_net;
end $$;

create or replace function crims_economy.l232_fii_pay(u uuid,sl smallint,d jsonb,n timestamptz)
returns jsonb language plpgsql set search_path='' as $$
declare
 v_t record;
 v_elapsed integer;
 v_gain numeric:=0;
 v_total numeric;
 v_save_principal numeric;
 v_f jsonb;
 v_cut integer;
 v_old integer;
 v_new integer;
 v_paid integer;
begin
 select coalesce(sum(principal),0) into v_total from crims_economy.l232_fii
  where user_id=u and slot=sl and principal>0 and started_at>crims_economy.l232_reset_at(u);
 v_save_principal:=coalesce(crims_economy.safe_num(d#>>'{fii,principal}'),0);
 if v_total>v_save_principal then raise exception 'CD3_L232_FII_REVIEW'; end if;
 for v_t in select * from crims_economy.l232_fii where user_id=u and slot=sl and principal>0
  and started_at>crims_economy.l232_reset_at(u) order by started_at,id loop
  v_elapsed:=crims_economy.l232_periods(v_t.started_at,n);
  if v_elapsed>v_t.paid_periods then
   if crims_economy.l241_on() then
    v_cut:=crims_economy.l232_periods(v_t.started_at, crims_economy.l241_cut());
    v_paid:=v_t.paid_periods;
    v_old:=greatest(0, least(v_elapsed, v_cut)-v_paid);
    v_new:=greatest(0, v_elapsed-greatest(v_paid, v_cut));
    v_gain:=v_gain+round(v_t.principal*0.002,2)*v_old+round(v_t.principal*0.0002,2)*v_new;
   else
    v_gain:=v_gain+round(v_t.principal*0.002,2)*(v_elapsed-v_t.paid_periods);
   end if;
   update crims_economy.l232_fii set paid_periods=v_elapsed where id=v_t.id;
  end if;
 end loop;
 if v_gain>0 then
  d:=crims_economy.l232_cash(d,'bank',v_gain);
  v_f:=coalesce(d->'fii','{}'::jsonb);
  v_f:=v_f||jsonb_build_object('earned',coalesce(crims_economy.safe_num(v_f->>'earned'),0)+v_gain);
  d:=jsonb_set(d,'{fii}',v_f,true);
 end if;
 return jsonb_build_object('data',d,'income',v_gain);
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
  income:=round(c.base_income*(case when crims_economy.l241_on() then .60 else .85 end))*qty;d:=crims_economy.l232_cash(d,'money',income);
  update crims_economy.l233_stock set qty=0 where user_id=u and slot=p_slot and epoch=e and k=c.k;
  outc:=jsonb_build_object('product',c.k,'quantity',qty,'money',income);
 elsif p_action='l233_job_start' then
  if c.k is null or c.kind<>'job' then raise exception 'CD3_L233_ITEM';end if;
  if crims_economy.l241_on() and coalesce((select hits from crims_economy.l241_day where user_id=u and epoch=e and slot=p_slot and day=(n at time zone 'utc')::date and k='job'),0) >= coalesce((select job_shift_cap from crims_economy.l241_config where id=1),48)*4 then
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
     outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',25);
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
  if crims_economy.l241_on() then
   v_prize:=crims_economy.l241_club_prize(v_data);
  else
   v_prize:=case v_result when 'win' then 1500+crims_economy.l232_random(2001) when 'draw' then 500+crims_economy.l232_random(501) else 0 end;
  end if;
  if v_prize>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_prize); end if;
  v_out:=jsonb_build_object('prize',v_prize,'result',v_result);

 elsif p_action='l238_crime' then
  v_crime:=coalesce(p_item,'0')::int;
  if v_crime<0 or v_crime>(case when crims_economy.l241_on() then 6 else 11 end) then raise exception 'CD3_L233_ITEM'; end if;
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
  if crims_economy.l241_on() and v_kind='league' then
   update crims_economy.l240_entry set open=false
    where user_id=v_user and epoch=v_epoch and slot=p_slot and kind='league' and open and coalesce(returned,0)>0
      and coalesce(touched_at,opened_at) < v_now-interval '6 hours';
  end if;
  select * into v_ent from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open for update;
  if found then
   if coalesce(v_ent.touched_at,v_ent.opened_at) < v_now-interval '6 hours' and coalesce(v_ent.returned,0)=0 then
    v_pay:=greatest(0,v_ent.paid-v_ent.returned);
    if v_pay>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_pay); end if;
    update crims_economy.l240_entry set open=false where user_id=v_user and epoch=v_epoch and slot=p_slot and kind=v_kind and open;
   else
    raise exception 'CD3_L238_CAP';
   end if;
  end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_fee);
  insert into crims_economy.l240_entry(user_id,epoch,slot,kind,paid,returned,open,opened_at,touched_at,id) values(v_user,v_epoch,p_slot,v_kind,v_fee,0,true,v_now,v_now,gen_random_uuid())
   on conflict(user_id,epoch,slot,kind) do update set paid=excluded.paid, returned=0, open=true, opened_at=v_now, touched_at=v_now, id=gen_random_uuid();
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
   when p_action='l240_league_prize' and v_res='win' then case when crims_economy.l241_on() then 1200 else 6000 end
   when p_action='l240_league_prize' and v_res='draw' then case when crims_economy.l241_on() then 400 else 2000 end
   when p_action='l240_race_prize' and v_res='win' then 75000
   when p_action='l240_cup_prize' and v_res='win' then v_ent.paid
   else 0 end;
  v_prize:=least(v_prize, greatest(0, v_ent.paid-v_ent.returned));
  v_prize:=crims_economy.l240_collect(v_user,v_prize);
  if v_prize>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_prize); end if;
  update crims_economy.l240_entry set returned=returned+v_prize, touched_at=v_now,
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
  for v_ent in select * from crims_economy.l240_entry where user_id=v_user and epoch=v_epoch and slot=p_slot and open and coalesce(returned,0)=0 and coalesce(touched_at,opened_at)<v_now-interval '6 hours'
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


revoke execute on function crims_economy.l233_rank(integer), crims_economy.l233_income(numeric,int,numeric),
 crims_economy.l241_job_wage(text,numeric,integer,boolean), crims_economy.l241_club_prize(jsonb),
 crims_economy.l241_ach_pay(text,jsonb,int), crims_economy.l233_biz_pay(uuid,smallint,timestamptz,timestamptz),
 crims_economy.l239_accrue(uuid,timestamptz,smallint,timestamptz), crims_economy.l232_fii_pay(uuid,smallint,jsonb,timestamptz),
 crims_economy.l233_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l238_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l240_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public, anon, authenticated;
