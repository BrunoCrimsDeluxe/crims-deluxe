-- Lote 239: compra, aluguel, venda, reforma. Crédito só pelo permit L232.

create or replace function crims_economy.l239_commit(p_slot smallint,p_request uuid,p_save public.saves,p_data jsonb,p_before jsonb,p_action text,p_args jsonb,p_out jsonb)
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
 update public.saves set data=p_data::text,money=(v_vec->>'money')::double precision,
   day=coalesce((p_data->>'day')::int,day),lv=coalesce((p_data->>'lv')::int,lv),client_ver='v239'
  where user_id=v_user and slot=p_slot and updated_at=p_save.updated_at returning * into v_saved;
 get diagnostics v_affected=row_count;
 if v_affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=v_user and slot=p_slot and xid=txid_current()) then
  raise exception 'CD3_L232_GUARD';
 end if;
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
begin
 for v_row in select * from crims_economy.l239_prop where user_id=p_user and epoch=p_epoch and slot=p_slot and sold_at is null for update
 loop
  select * into v_cat from crims_economy.l239_catalog where k=v_row.k;
  v_hours:=least(24, greatest(0, extract(epoch from (p_now-v_row.claimed_at))/3600));
  if v_row.cond>=70 then
   v_rent:=round(v_cat.rent_hour * (1+0.15*v_row.lv) * v_hours, 2);
   v_vac:=0;
  else
   v_rent:=0;
   v_vac:=round(v_row.paid * 0.0002 * (v_hours/24), 2);
  end if;
  v_net:=v_net + greatest(0, v_rent - v_vac);
  update crims_economy.l239_prop set claimed_at=p_now
   where user_id=p_user and epoch=p_epoch and slot=p_slot and id=v_row.id;
 end loop;
 select paid into v_paid from crims_economy.l239_rent_day where user_id=p_user and epoch=p_epoch and day=v_day;
 v_paid:=coalesce(v_paid,0);
 v_room:=greatest(0, 100000-v_paid);
 if v_net>v_room then v_net:=v_room; end if;
 if v_net>0 then
  insert into crims_economy.l239_rent_day(user_id,epoch,day,paid) values(p_user,p_epoch,v_day,v_net)
   on conflict(user_id,epoch,day) do update set paid=crims_economy.l239_rent_day.paid+excluded.paid;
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
 v_n int;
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
  select count(*) into v_n from crims_economy.l239_prop where user_id=v_user and epoch=v_epoch and slot=p_slot and sold_at is null;
  if v_n>=8 then raise exception 'CD3_L238_CAP'; end if;
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cat.price);
  v_id:=p_item||'-'||substr(replace(p_request::text,'-',''),1,8);
  insert into crims_economy.l239_prop(user_id,epoch,slot,id,k,paid,cond,lv,bought_at,claimed_at)
   values(v_user,v_epoch,p_slot,v_id,v_cat.k,v_cat.price,100,0,v_now,v_now);
  v_out:=jsonb_build_object('id',v_id,'paid',v_cat.price,'rent_hour',v_cat.rent_hour,'payback_h',4);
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
 elsif false then
  select * into v_prop from crims_economy.l239_prop where user_id=v_user and epoch=v_epoch and slot=p_slot and id=p_item and sold_at is null;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if v_prop.lv>=3 then raise exception 'CD3_L233_ITEM'; end if;
  v_cost:=round(v_prop.paid*0.10*(1+v_prop.lv*0.25),2);
  v_data:=crims_economy.l232_cash(v_data,'money',-v_cost);
  update crims_economy.l239_prop set lv=v_prop.lv+1, cond=100 where user_id=v_user and epoch=v_epoch and slot=p_slot and id=p_item;
  v_out:=jsonb_build_object('cost',v_cost,'lv',v_prop.lv+1,'id',p_item);
 elsif p_action='l239_imv_refresh' then
  v_out:=jsonb_build_object('refresh',true);
 else
  raise exception 'CD3_L232_ACTION';
 end if;
 return crims_economy.l239_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $$;

create or replace function public.l239_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 return crims_economy.l239_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
end $$;

create or replace function public.l239_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
 v_now timestamptz:=clock_timestamp();
 v_reset timestamptz;
begin
 if v_user is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if not crims_economy.l239_on() then return jsonb_build_object('enabled',false); end if;
 v_epoch:=crims_economy.l232_reset_at(v_user);
 select last_at into v_reset from crims_economy.l238_restart where user_id=v_user;
 if v_reset is not null then
  update crims_economy.l239_prop set sold_at=v_now
   where user_id=v_user and epoch=v_epoch and slot=p_slot and sold_at is null and bought_at<v_reset;
 end if;
 return jsonb_build_object(
  'enabled',true,
  'server_time',v_now,
  'catalog',(select jsonb_agg(jsonb_build_object('k',k,'t',t,'b',b,'area',area,'price',price,'need_lv',need_lv,'rent_hour',rent_hour,'payback_h',4) order by price) from crims_economy.l239_catalog),
  'owned',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'k',p.k,'paid',p.paid,'cond',p.cond,'lv',p.lv,'sale',round(p.paid*0.70,2),'rent_hour',round(c.rent_hour*(1+0.15*p.lv),2),'occupied',p.cond>=70) order by p.bought_at)
    from crims_economy.l239_prop p join crims_economy.l239_catalog c on c.k=p.k
    where p.user_id=v_user and p.epoch=v_epoch and p.slot=p_slot and p.sold_at is null),'[]'::jsonb),
  'rent_day',coalesce((select paid from crims_economy.l239_rent_day where user_id=v_user and epoch=v_epoch and day=(v_now at time zone 'utc')::date),0),
  'rent_cap',100000
 );
end $$;

revoke execute on function crims_economy.l239_commit(smallint,uuid,public.saves,jsonb,jsonb,text,jsonb,jsonb),
 crims_economy.l239_accrue(uuid,timestamptz,smallint,timestamptz),
 crims_economy.l239_apply(smallint,uuid,timestamptz,text,numeric,text),
 crims_economy.l239_on()
 from public,anon,authenticated;
revoke execute on function public.l239_transact(smallint,uuid,timestamptz,text,numeric,text),
 public.l239_status(smallint) from public,anon;
grant execute on function public.l239_transact(smallint,uuid,timestamptz,text,numeric,text),
 public.l239_status(smallint) to authenticated;
