-- Synthetic user, all test data and changes rolled back. Run after 01_rebalance235.sql.
begin;
do $$
declare u uuid:='00000000-0000-4000-8000-000000000244'; d jsonb; rev timestamptz; x jsonb; before_money numeric; ep timestamptz:='-infinity';
begin
 if exists(select 1 from auth.users where id=u) then raise exception 'synthetic identity collision';end if;
 if has_function_privilege('anon','public.l233_transact(smallint,uuid,timestamptz,text,numeric,text)','execute') or has_function_privilege('authenticated','crims_economy.l233_apply(smallint,uuid,timestamptz,text,numeric,text)','execute') or has_table_privilege('authenticated','crims_economy.l233_quota','select') then raise exception 'permissions';end if;
 if (select prosecdef from pg_proc where oid='public.l233_transact(smallint,uuid,timestamptz,text,numeric,text)'::regprocedure) is not true then raise exception 'definer';end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values(u,'authenticated','authenticated',now(),now());
 d:='{"money":1000000,"bank":50000,"loan":0,"day":1,"lv":1,"cdb":[],"fii":{"principal":0,"earned":0},"l82":{"cc":1000000,"ccu":"1000000000000000000"},"biz":{"bar":99999},"job":{"xp":{"jar":999999}},"last":123,"l215s":123,"l214ver":235}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values(u,1,d::text,1,1,1000000,'v235');
 perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated','session_id',gen_random_uuid())::text,true);
 update crims_economy.l233_config set enabled=true where id=1;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_biz_buy',null,'bar');
 if (x#>>'{outcome,cost}')::numeric<>9750 or (x#>>'{outcome,level}')::int<>1 then raise exception 'biz price %',x->'outcome';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 update crims_economy.l233_asset set paid_at=clock_timestamp()-interval '21 minutes' where user_id=u and k='bar';
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_biz_claim',9999999999,null);
 if (x#>>'{outcome,income}')::numeric<>875.81 then raise exception 'income %',x->'outcome';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_buy',null,'fvod');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',9999,'vod');
 if (x#>>'{outcome,cost}')::numeric<>5050 or (x#>>'{outcome,quantity}')::int<>10 then raise exception 'factory batch %',x->'outcome';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 -- Force level 10 on a second line to prove quantity-scaled cost; keep vodka batch waiting.
 insert into crims_economy.l233_asset(user_id,slot,epoch,k,level,invested,paid_at)
  values(u,1,coalesce(crims_economy.l232_reset_at(u),'-infinity'),'br',10,1,clock_timestamp());
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',null,'ipa');
 if (x#>>'{outcome,cost}')::numeric<>30500 or (x#>>'{outcome,quantity}')::int<>100 then raise exception 'scaled cost %',x->'outcome';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 -- Fill quota: vodka+ipa already 2; start four more distinct lines then the 7th must fail.
 insert into crims_economy.l233_asset(user_id,slot,epoch,k,level,invested,paid_at) values
  (u,1,coalesce(crims_economy.l232_reset_at(u),'-infinity'),'frum',1,1,clock_timestamp()),
  (u,1,coalesce(crims_economy.l232_reset_at(u),'-infinity'),'fwhi',1,1,clock_timestamp()),
  (u,1,coalesce(crims_economy.l232_reset_at(u),'-infinity'),'fvin',1,1,clock_timestamp()),
  (u,1,coalesce(crims_economy.l232_reset_at(u),'-infinity'),'ff',1,1,clock_timestamp());
 perform public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',null,'rum');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 perform public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',null,'whi');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 perform public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',null,'vin');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 perform public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',null,'pao');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 if (select started from crims_economy.l233_quota where user_id=u)<>6 then raise exception 'quota count';end if;
 delete from crims_economy.l233_batch where user_id=u and factory='ff';
 begin perform public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_start',null,'mas');raise exception 'quota missed';exception when others then if sqlerrm not like '%CD3_L233_QUOTA%' then raise;end if;end;
 -- Food catalog tweak
 if (select base_price from crims_economy.l233_catalog where k='mas')<>1750 then raise exception 'mas price';end if;
 x:=public.l233_status(1::smallint);if (x#>>'{quota,limit}')::int<>6 then raise exception 'status quota %',x->'quota';end if;
 -- Jobs and darts still pay as L233.
 update crims_economy.l233_batch set ready_at=clock_timestamp()-interval '1 second' where user_id=u;
 -- collect one finished batch path remains available
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_factory_collect',null,'fvod');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_job_start',99999,'jar');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 update crims_economy.l233_shift set ready_at=clock_timestamp()-interval '1 second' where user_id=u;
 x:=public.l233_transact(1::smallint,gen_random_uuid(),rev,'l233_job_claim');
 if (x#>>'{outcome,money}')::numeric<>20000 then raise exception 'wage %',x->'outcome';end if;
 select (data::jsonb->>'money')::numeric into before_money from public.saves where user_id=u and slot=1;
 update public.saves set data=jsonb_set(data::jsonb,'{money}',to_jsonb(before_money+100000000))::text where user_id=u and slot=1;
 if (select (data::jsonb->>'money')::numeric from public.saves where user_id=u and slot=1)<>before_money then raise exception 'forged gain';end if;
 if exists(select 1 from crims_economy.l232_permits where user_id=u) then raise exception 'unconsumed permit';end if;
end $$;
select 'PASS: lote 235 income, scaled batch cost, quota, jobs unchanged, rights and forged gains' result;
rollback;
