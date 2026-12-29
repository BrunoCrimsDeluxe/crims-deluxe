-- Lote 239: um imóvel por tipo e teto de R$ 1.000.000 por dia, por usuário, slot e época.
-- As taxas por hora do catálogo permanecem. O teto corta o que passar de R$ 1.000.000 no dia.

alter table crims_economy.l239_config add column if not exists rent_cap numeric not null default 1000000;
update crims_economy.l239_config set rent_cap=1000000 where id=1;

alter table crims_economy.l239_rent_day add column if not exists slot smallint;
update crims_economy.l239_rent_day set slot=1 where slot is null;
alter table crims_economy.l239_rent_day alter column slot set not null;
alter table crims_economy.l239_rent_day drop constraint if exists l239_rent_day_pkey;
alter table crims_economy.l239_rent_day add primary key (user_id, epoch, slot, day);

create unique index if not exists l239_prop_one_type
 on crims_economy.l239_prop(user_id, epoch, slot, k)
 where sold_at is null;

create or replace function crims_economy.l239_cap()
returns numeric language sql stable set search_path='' as $$
 select coalesce((select rent_cap from crims_economy.l239_config where id=1),1000000)
$$;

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
begin
 for v_row in select * from crims_economy.l239_prop where user_id=p_user and epoch=p_epoch and slot=p_slot and sold_at is null for update
 loop
  select * into v_cat from crims_economy.l239_catalog where k=v_row.k;
  v_hours:=least(24, greatest(0, extract(epoch from (p_now-v_row.claimed_at))/3600));
  v_cond:=greatest(20, v_row.cond - floor(v_hours)::int);
  if v_cond>=70 then
   v_rent:=round(v_cat.rent_hour * v_hours, 2);
   v_vac:=0;
  else
   v_rent:=0;
   v_vac:=round(v_row.paid * 0.0002 * (v_hours/24), 2);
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

create or replace function crims_economy.l239_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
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
 v_cat crims_economy.l239_catalog%rowtype;
 v_prop crims_economy.l239_prop%rowtype;
 v_lv int;
 v_cost numeric;
 v_rent numeric;
 v_sale numeric;
 v_id text;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>80 then raise exception 'CD3_L232_REQUEST'; end if;
 if not crims_economy.l239_on() then raise exception 'CD3_L232_MAINTENANCE'; end if;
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
 v_lv:=coalesce((select p.lv from crims_economy.l236_progress p where p.user_id=v_user and p.slot=p_slot),(v_data->>'lv')::int,1);

 if p_action='l239_imv_buy' then
  select * into v_cat from crims_economy.l239_catalog where k=p_item;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_lv<v_cat.need_lv then raise exception 'CD3_L238_LEVEL'; end if;
  if exists(select 1 from crims_economy.l239_prop where user_id=v_user and epoch=v_epoch and slot=p_slot and k=v_cat.k and sold_at is null) then
   raise exception 'CD3_L238_CAP';
  end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cat.price);
  v_id:=p_item||'-'||substr(replace(p_request::text,'-',''),1,8);
  insert into crims_economy.l239_prop(user_id,epoch,slot,id,k,paid,cond,lv,bought_at,claimed_at)
   values(v_user,v_epoch,p_slot,v_id,v_cat.k,v_cat.price,100,0,v_now,v_now);
  v_out:=jsonb_build_object('id',v_id,'paid',v_cat.price,'rent_hour',v_cat.rent_hour,'payback_h',round(v_cat.price/v_cat.rent_hour,1));
 elsif p_action='l239_imv_claim' then
  v_rent:=crims_economy.l239_accrue(v_user,v_epoch,p_slot,v_now);
  if v_rent>0 then v_data:=crims_economy.l232_cash(v_data,'money',v_rent); end if;
  v_out:=jsonb_build_object('rent',v_rent);
 elsif p_action='l239_imv_sell' then
  select * into v_prop from crims_economy.l239_prop where user_id=v_user and epoch=v_epoch and slot=p_slot and id=p_item and sold_at is null;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  v_sale:=round(v_prop.paid*0.70,2);
  v_data:=crims_economy.l232_cash(v_data,'money',v_sale);
  update crims_economy.l239_prop set sold_at=v_now where user_id=v_user and epoch=v_epoch and slot=p_slot and id=p_item;
  v_out:=jsonb_build_object('sale',v_sale,'id',p_item);
 elsif p_action='l239_imv_fix' then
  select * into v_prop from crims_economy.l239_prop where user_id=v_user and epoch=v_epoch and slot=p_slot and id=p_item and sold_at is null;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_prop.cond>=98 then raise exception 'CD3_L233_ITEM'; end if;
  v_cost:=round(v_prop.paid*0.02*(100-v_prop.cond)/100,2);
  if v_cost<1 then v_cost:=1; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  update crims_economy.l239_prop set cond=100 where user_id=v_user and epoch=v_epoch and slot=p_slot and id=p_item;
  v_out:=jsonb_build_object('cost',v_cost,'id',p_item);
 elsif p_action='l239_imv_up' then
  raise exception 'CD3_L232_ACTION';
 elsif p_action='l239_imv_refresh' then
  v_out:=jsonb_build_object('refresh',true);
 else
  raise exception 'CD3_L232_ACTION';
 end if;
 return crims_economy.l239_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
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
  'catalog',(select jsonb_agg(jsonb_build_object('k',k,'t',t,'b',b,'area',area,'price',price,'need_lv',need_lv,'rent_hour',rent_hour,'payback_h',round(price/rent_hour,1)) order by price) from crims_economy.l239_catalog),
  'owned',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'k',p.k,'paid',p.paid,'cond',p.cond,'lv',p.lv,'sale',round(p.paid*0.70,2),'rent_hour',c.rent_hour,'occupied',p.cond>=70) order by p.bought_at)
    from crims_economy.l239_prop p join crims_economy.l239_catalog c on c.k=p.k
    where p.user_id=v_user and p.epoch=v_epoch and p.slot=p_slot and p.sold_at is null),'[]'::jsonb),
  'rent_day',coalesce((select paid from crims_economy.l239_rent_day where user_id=v_user and epoch=v_epoch and slot=p_slot and day=(v_now at time zone 'utc')::date),0),
  'rent_cap',crims_economy.l239_cap()
 );
end $$;

revoke execute on function crims_economy.l239_cap(),
 crims_economy.l239_accrue(uuid,timestamptz,smallint,timestamptz),
 crims_economy.l239_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public,anon,authenticated;
revoke execute on function public.l239_status(smallint) from public,anon;
grant execute on function public.l239_status(smallint) to authenticated;
