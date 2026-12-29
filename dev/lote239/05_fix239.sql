-- Lote 239: aluguel honesto sob o teto, desgaste, reinício só do slot.
-- Teto diário R$ 7.000.000: a mansão rende no máximo R$ 6.562.500 por dia, então um imóvel sozinho não estoura o teto.
-- Retorno = preço / aluguel por hora: kit 4 h, apt 8 h, sala 12 h, casa 16 h, loja 18 h, galpão 24 h, cobertura 36 h, mansão 48 h.

update crims_economy.l239_catalog set rent_hour=20475 where k='kit-per';
update crims_economy.l239_catalog set rent_hour=40250 where k='apt-zn';
update crims_economy.l239_catalog set rent_hour=49680 where k='casa-cen';
update crims_economy.l239_catalog set rent_hour=50416.67 where k='sala-zs';
update crims_economy.l239_catalog set rent_hour=74111.11 where k='loja-lit';
update crims_economy.l239_catalog set rent_hour=26833.33 where k='galp-zn';
update crims_economy.l239_catalog set rent_hour=141750 where k='cob-jar';
update crims_economy.l239_catalog set rent_hour=273437.50 where k='mans-jar';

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
 select paid into v_paid from crims_economy.l239_rent_day where user_id=p_user and epoch=p_epoch and day=v_day;
 v_paid:=coalesce(v_paid,0);
 v_room:=greatest(0, 7000000-v_paid);
 if v_net>v_room then v_net:=v_room; end if;
 if v_net>0 then
  insert into crims_economy.l239_rent_day(user_id,epoch,day,paid) values(p_user,p_epoch,v_day,v_net)
   on conflict(user_id,epoch,day) do update set paid=crims_economy.l239_rent_day.paid+excluded.paid;
 end if;
 return v_net;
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
  'rent_day',coalesce((select paid from crims_economy.l239_rent_day where user_id=v_user and epoch=v_epoch and day=(v_now at time zone 'utc')::date),0),
  'rent_cap',7000000
 );
end $$;

create or replace function public.l238_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_out jsonb;
 v_user uuid:=auth.uid();
 v_epoch timestamptz;
begin
 if v_user is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 v_out:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 if p_action='l238_restart' and p_slot between 1 and 3 then
  v_epoch:=crims_economy.l232_reset_at(v_user);
  update crims_economy.l239_prop set sold_at=clock_timestamp()
   where user_id=v_user and epoch=v_epoch and slot=p_slot and sold_at is null;
 end if;
 return v_out;
end $$;

revoke execute on function crims_economy.l239_accrue(uuid,timestamptz,smallint,timestamptz) from public,anon,authenticated;
revoke execute on function public.l239_status(smallint), public.l238_transact(smallint,uuid,timestamptz,text,numeric,text) from public,anon;
grant execute on function public.l239_status(smallint), public.l238_transact(smallint,uuid,timestamptz,text,numeric,text) to authenticated;
