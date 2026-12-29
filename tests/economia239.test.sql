-- Lote 239: cada RPC de aluguel pelo menos duas vezes. Sempre ROLLBACK.
begin;
set local plpgsql.variable_conflict = 'error';

do $$
declare
 v_user uuid:='00000000-0000-4000-8000-000000000249';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_id text;
 v_money numeric;
 v_i int;
begin
 if to_regprocedure('public.l239_transact(smallint,uuid,timestamptz,text,numeric,text)') is null then
  raise exception 'aplicar 01-03 do lote 239 antes deste teste';
 end if;
 if current_setting('plpgsql.variable_conflict') is distinct from 'error' then
  raise exception 'plpgsql.variable_conflict precisa ser error';
 end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values (v_user,'authenticated','authenticated',now(),now())
 on conflict do nothing;
 v_data:='{"money":20000000,"bank":0,"loan":0,"day":2,"lv":8,"xp":0,"pres":0,"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"last":1,"l215s":1,"l214ver":239}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values (v_user,1,v_data::text,2,8,20000000,'v239')
 on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money, lv=excluded.lv;
 insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv)
  values (v_user,1,0,8,0,0,8)
 on conflict (user_id,slot) do update set lv=8;
 perform set_config('request.jwt.claim.sub', v_user::text, true);
 perform set_config('request.jwt.claim.role', 'authenticated', true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_refresh', null, 'catalog');
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_refresh', null, 'catalog');

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_buy', null, 'kit-per');
 v_id:=v_out->'outcome'->>'id';
 if v_id is null then raise exception 'buy failed'; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_buy', null, 'kit-per');
  raise exception 'second kitnet should be refused';
 exception when others then
  if SQLERRM='second kitnet should be refused' then raise; end if;
 end;
 if (select count(*) from crims_economy.l239_prop where user_id=v_user and k='kit-per' and sold_at is null)<>1 then
  raise exception 'second kitnet was stored';
 end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_buy', null, 'apt-zn');

 update crims_economy.l239_prop set claimed_at=clock_timestamp()-interval '4 hours', cond=40
  where user_id=v_user and id=v_id;
 select updated_at, money into v_rev, v_money from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_claim', null, 'rent');
 if (select money from public.saves where user_id=v_user and slot=1) < v_money then raise exception 'vacancy pushed wallet down'; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_claim', null, 'rent');

 update crims_economy.l239_prop set claimed_at=clock_timestamp()-interval '24 hours', cond=100
  where user_id=v_user and k='apt-zn' and sold_at is null;
 insert into crims_economy.l239_rent_day(user_id,epoch,slot,day,paid)
  values(v_user, crims_economy.l232_reset_at(v_user), 1, (clock_timestamp() at time zone 'utc')::date, 990000)
  on conflict (user_id,epoch,slot,day) do update set paid=990000;
 select money into v_money from public.saves where user_id=v_user and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_claim', null, 'rent');
 if (v_out->'outcome'->>'rent')::numeric > 10000.01 then raise exception 'daily cap did not bind'; end if;
 if (select money from public.saves where user_id=v_user and slot=1) > v_money+10000.01 then raise exception 'cap credit exceeded room'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_fix', null, v_id);
 select id into v_id from crims_economy.l239_prop where user_id=v_user and k='apt-zn' and sold_at is null;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_up', null, v_id);
  raise exception 'upgrade should be closed';
 exception when others then
  if SQLERRM='upgrade should be closed' then raise; end if;
 end;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_sell', null, v_id);
 if (v_out->'outcome'->>'sale')::numeric <= 0 then raise exception 'sell failed'; end if;
 select id into v_id from crims_economy.l239_prop where user_id=v_user and k='kit-per' and sold_at is null;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l239_transact(1::smallint, gen_random_uuid(), v_rev, 'l239_imv_sell', null, v_id);

 v_out:=public.l239_status(1::smallint);
 if coalesce((v_out->>'enabled')::boolean,false) is not true then raise exception 'status disabled'; end if;
 v_out:=public.l239_status(1::smallint);
 raise notice 'L239_RPC_OK';
end $$;
rollback;
