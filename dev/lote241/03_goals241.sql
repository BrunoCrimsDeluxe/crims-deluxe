-- Lote 241: prestígio e capítulo 1 conferidos no servidor.
-- Prestígio exige R$ 3.000.000 de patrimônio do servidor, zera os bens do slot e grava o +25%.

create or replace function crims_economy.l241_networth(p_user uuid, p_slot smallint, p_data jsonb)
returns numeric language plpgsql stable set search_path='' as $$
declare
 v_epoch timestamptz:=crims_economy.l232_reset_at(p_user);
 v_sum numeric:=0;
begin
 v_sum:=coalesce((p_data->>'money')::numeric,0)+coalesce((p_data->>'bank')::numeric,0);
 v_sum:=v_sum+coalesce((select sum(invested) from crims_economy.l233_asset where user_id=p_user and slot=p_slot and epoch=v_epoch),0);
 v_sum:=v_sum+coalesce((select sum(principal) from crims_economy.l232_fii where user_id=p_user and slot=p_slot and principal>0),0);
 v_sum:=v_sum+coalesce((select sum(principal) from crims_economy.l232_cdb where user_id=p_user and slot=p_slot),0);
 v_sum:=v_sum+coalesce((select sum(paid) from crims_economy.l239_prop where user_id=p_user and slot=p_slot and epoch=v_epoch and sold_at is null),0);
 return v_sum;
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
  if exists(select 1 from crims_economy.l238_once where user_id=v_user and epoch=v_epoch and kind='story' and k='0') then raise exception 'CD3_L233_NOT_READY'; end if;
  v_pay:=1500;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(v_user,v_epoch,'story','0',v_pay);
  v_data:=crims_economy.l232_cash(v_data,'money',v_pay);
  v_data:=jsonb_set(v_data,'{ch}','1'::jsonb,true);
  v_out:=jsonb_build_object('story',0,'money',v_pay,'ch',1);

 elsif p_action='l241_prestige' then
  v_worth:=crims_economy.l241_networth(v_user,p_slot,v_data);
  if v_worth<3000000 then raise exception 'CD3_L238_LEVEL'; end if;
  v_pres:=coalesce((select pres from crims_economy.l236_progress where user_id=v_user and slot=p_slot),0)+1;
  delete from crims_economy.l233_batch where user_id=v_user and slot=p_slot and epoch=v_epoch;
  delete from crims_economy.l233_stock where user_id=v_user and slot=p_slot and epoch=v_epoch;
  delete from crims_economy.l233_asset where user_id=v_user and slot=p_slot and epoch=v_epoch;
  delete from crims_economy.l232_cdb where user_id=v_user and slot=p_slot;
  delete from crims_economy.l232_fii where user_id=v_user and slot=p_slot;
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
  v_data:=v_seed;
  v_out:=jsonb_build_object('prestige',true,'pres',v_pres,'money',5000,'bonus',0.25*v_pres,'worth',v_worth);
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 return crims_economy.l238_commit(p_slot,p_request,v_save,v_data,v_before,p_action,v_args,v_out);
end $$;

create or replace function public.l241_transact(p_slot smallint, p_request uuid, p_revision timestamptz, p_action text, p_amount numeric default null, p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 return crims_economy.l241_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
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
 update crims_economy.l240_entry set open=false
  where user_id=v_user and epoch=v_epoch and slot=p_slot and kind='league' and open and coalesce(returned,0)>0
    and coalesce(touched_at,opened_at) < v_now-interval '6 hours';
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

revoke execute on function crims_economy.l241_networth(uuid,smallint,jsonb),
 crims_economy.l241_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public, anon, authenticated;
revoke execute on function public.l241_transact(smallint,uuid,timestamptz,text,numeric,text),
 public.l241_status(smallint) from public, anon;
grant execute on function public.l241_transact(smallint,uuid,timestamptz,text,numeric,text),
 public.l241_status(smallint) to authenticated;
