-- Lote 240: cada RPC novo pelo menos duas vezes. Sempre ROLLBACK.
begin;
set local plpgsql.variable_conflict = 'error';

do $$
declare
 v_a uuid:='00000000-0000-4000-8000-00000000024a';
 v_b uuid:='00000000-0000-4000-8000-00000000024b';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_loan text;
 v_money numeric;
 v_req uuid;
begin
 if to_regprocedure('public.l240_transact(smallint,uuid,timestamptz,text,numeric,text)') is null then
  raise exception 'aplicar 01-03 do lote 240 antes deste teste';
 end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values
  (v_a,'authenticated','authenticated',now(),now()),
  (v_b,'authenticated','authenticated',now(),now())
 on conflict do nothing;
 v_data:='{"money":80000000,"bank":0,"loan":0,"day":2,"lv":8,"xp":0,"pres":0,"org":{"n":"Teste","m":1,"l":1},"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"last":1,"l215s":1,"l214ver":240}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values
  (v_a,1,v_data::text,2,8,80000000,'v240'),
  (v_b,1,v_data::text,2,8,80000000,'v240')
 on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money;

 perform set_config('request.jwt.claim.sub', v_a::text, true);
 perform set_config('request.jwt.claim.role', 'authenticated', true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_req:=gen_random_uuid();
 v_out:=public.l240_transact(1::smallint, v_req, v_rev, 'l240_loan_lend', 50000, v_b::text);
 v_out:=public.l240_transact(1::smallint, v_req, v_rev, 'l240_loan_lend', 50000, v_b::text);
 if coalesce((v_out->>'duplicate')::boolean,false) is not true then raise exception 'loan duplicate missing'; end if;
 if (select money from public.saves where user_id=v_b and slot=1) < 80050000 then raise exception 'borrower not credited'; end if;
 select id::text into v_loan from crims_economy.l240_loan where lender=v_a and paid_at is null;

 perform set_config('request.jwt.claim.sub', v_b::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_b,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_b and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_loan_pay', null, v_loan);
 select updated_at into v_rev from public.saves where user_id=v_b and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_loan_pay', null, v_loan);
  raise exception 'second pay should fail';
 exception when others then
  if SQLERRM='second pay should fail' then raise; end if;
 end;

 perform set_config('request.jwt.claim.sub', v_a::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_assoc', 100000, null);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_assoc', 100000, null);

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_new', null, 'Banco');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_put', 1000000, null);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_take', 100000, null);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_yield', null, 'yield');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_yield', null, 'yield');
  raise exception 'second yield should fail';
 exception when others then
  if SQLERRM='second yield should fail' then raise; end if;
 end;

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_exam', null, 'exam');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_office_new', null, 'Esc');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_office_day', 1000, 'day');

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_enter', null, 'league');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_prize', null, 'win');
 if (v_out->'outcome'->>'prize')::numeric > 20000 then raise exception 'league prize above fee'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_cup_enter', null, 'rel');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_cup_prize', null, 'rel|win');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_enter', null, 'race');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_prize', null, 'win');
 if (v_out->'outcome'->>'prize')::numeric > 75000 then raise exception 'race prize above fee'; end if;

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'mov|sofa');
 select money into v_money from public.saves where user_id=v_a and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'mov|sofa');
  raise exception 'second sell should fail';
 exception when others then
  if SQLERRM='second sell should fail' then raise; end if;
 end;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'relic|r1');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'club|p1');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'contract|coach');

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_org_day', null, 'org');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_police', null, 'police');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_wage', 1000, 'wage');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_imv_fixall', null, 'fix');

 v_out:=public.l240_status(1::smallint);
 if coalesce((v_out->>'enabled')::boolean,false) is not true then raise exception 'status disabled'; end if;
 v_out:=public.l240_status(1::smallint);
 raise notice 'L240_RPC_OK';
end $$;
rollback;
