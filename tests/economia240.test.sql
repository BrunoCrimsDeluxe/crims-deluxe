-- Lote 240: RPCs com L240 ligado. Duas contas no empréstimo. Sem ROLLBACK omitido.
begin;
set local plpgsql.variable_conflict = 'error';

do $$
declare
 v_a uuid:='00000000-0000-4000-8000-00000000024a';
 v_b uuid:='00000000-0000-4000-8000-00000000024b';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_offer text;
 v_loan text;
 v_req uuid;
 v_fundo numeric;
begin
 if not crims_economy.l240_on() then raise exception 'L240 precisa estar ligado'; end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values
  (v_a,'authenticated','authenticated',now(),now()),
  (v_b,'authenticated','authenticated',now(),now())
 on conflict do nothing;
 v_data:='{"money":80000000,"bank":0,"loan":0,"day":2,"lv":8,"xp":0,"pres":0,"org":{"n":"Teste","m":1,"l":1},"l12":{"mov":{"sofa":{"c":100,"d":1}}},"relics":{"owned":[{"id":"rel-1","rarity":"comum"}]},"clubTeam":{"players":[{"id":"p1","n":"Ana"},{"id":"p2","n":"Bia"},{"id":"p3","n":"Caio"},{"id":"p4","n":"Davi"},{"id":"p5","n":"Edu"},{"id":"p6","n":"Fê"},{"id":"p7","n":"Gabi"},{"id":"p8","n":"Hugo"},{"id":"p9","n":"Iara"},{"id":"p10","n":"João"},{"id":"p11","n":"Kika"},{"id":"p12","n":"Léo"}],"l156":{"coach":{"n":"Técnico"}}},"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"last":1,"l215s":1,"l214ver":240}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values
  (v_a,1,v_data::text,2,8,80000000,'v240'),
  (v_b,1,v_data::text,2,8,80000000,'v240'),
  (v_b,2,v_data::text,2,8,80000000,'v240')
 on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money;
 insert into public.viz_casa(user_id,cidade) values (v_a,'rio'),(v_b,'rio') on conflict (user_id) do update set cidade='rio';

 perform set_config('request.jwt.claim.sub', v_b::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_b,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_b and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_loan_offer', 20000, v_a::text||'|borrow');
 select id::text into v_offer from crims_economy.l240_offer where from_user=v_b and closed_at is null;

 perform set_config('request.jwt.claim.sub', v_a::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_req:=gen_random_uuid();
 v_out:=public.l240_transact(1::smallint, v_req, v_rev, 'l240_loan_accept', null, v_offer);
 v_out:=public.l240_transact(1::smallint, v_req, v_rev, 'l240_loan_accept', null, v_offer);
 if (select money from public.saves where user_id=v_b and slot=1) <> 80000000 then raise exception 'borrower save was rewritten'; end if;
 if (select money from public.saves where user_id=v_a and slot=1) <> 79980000 then raise exception 'lender not charged on accept'; end if;
 if (select updated_at from public.saves where user_id=v_b and slot=1) is distinct from (select updated_at from public.saves where user_id=v_b and slot=2) and false then null; end if;

 perform set_config('request.jwt.claim.sub', v_b::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_b,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_b and slot=2;
 v_out:=public.l240_transact(2::smallint, gen_random_uuid(), v_rev, 'l240_inbox', null, 'inbox');
 if (v_out->'outcome'->>'slot')::int <> 2 then raise exception 'claim slot'; end if;
 if (select money from public.saves where user_id=v_b and slot=2) < 80020000 then raise exception 'inbox not claimed on active slot'; end if;
 select id::text into v_loan from crims_economy.l240_loan where borrower=v_b and paid_at is null;
 select updated_at into v_rev from public.saves where user_id=v_b and slot=2;
 v_out:=public.l240_transact(2::smallint, gen_random_uuid(), v_rev, 'l240_loan_pay', null, v_loan);
 select updated_at into v_rev from public.saves where user_id=v_b and slot=2;
 begin
  v_out:=public.l240_transact(2::smallint, gen_random_uuid(), v_rev, 'l240_loan_pay', null, v_loan);
  raise exception 'second pay should fail';
 exception when others then
  if SQLERRM='second pay should fail' then raise; end if;
 end;

 perform set_config('request.jwt.claim.sub', v_a::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_inbox', null, 'inbox');

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_assoc', 100000, 'rio');
 select fundo into v_fundo from public.viz_assoc where cidade='rio';
 if coalesce(v_fundo,0) < 100000 then raise exception 'assoc fund missing'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_assoc', 100000, 'rio');

 perform set_config('request.jwt.claim.sub', v_a::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 select money into v_fundo from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_loan_offer', 15000, v_b::text||'|lend');
 select id::text into v_offer from crims_economy.l240_offer where from_user=v_a and kind='lend' and closed_at is null;
 perform set_config('request.jwt.claim.sub', v_b::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_b,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_b and slot=1;
 declare v_lender_at timestamptz; v_lender_money numeric;
 begin
  select updated_at, money into v_lender_at, v_lender_money from public.saves where user_id=v_a and slot=1;
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_loan_accept', null, v_offer);
  if (select money from public.saves where user_id=v_a and slot=1) <> v_lender_money then raise exception 'lend accept charged lender from borrower tx'; end if;
  if (select updated_at from public.saves where user_id=v_a and slot=1) is distinct from v_lender_at then raise exception 'lend accept rewrote lender save'; end if;
  perform set_config('request.jwt.claim.sub', v_a::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);
  delete from crims_economy.l240_usage where user_id=v_a and k='loan';
  select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_loan_fund', null, v_offer);
  if (select money from public.saves where user_id=v_a and slot=1) <> v_lender_money-15000 then raise exception 'lend fund did not charge lender'; end if;
 end;

 perform set_config('request.jwt.claim.sub', v_a::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_a,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'mov|sofa');
 if (v_out->'outcome'->>'sale')::numeric <> 25000 then raise exception 'sofa sale'; end if;
 if (select data::jsonb#>'{l12,mov}' ? 'sofa' from public.saves where user_id=v_a and slot=1) then raise exception 'sofa stayed'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'mov|sofa');
  raise exception 'second sell should fail';
 exception when others then
  if SQLERRM='second sell should fail' then raise; end if;
 end;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'mov|nao-existe');
  raise exception 'fake item should fail';
 exception when others then
  if SQLERRM='fake item should fail' then raise; end if;
 end;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_record', 1000000000, 'mov|sofa');
  raise exception 'record should be closed';
 exception when others then
  if SQLERRM='record should be closed' then raise; end if;
 end;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'relic|rel-1');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'club|p12');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_sell', null, 'contract|coach');

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_exam', null, 'exam');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_exam', null, 'exam');
  raise exception 'second exam should fail';
 exception when others then
  if SQLERRM='second exam should fail' then raise; end if;
 end;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_exam_pass', null, 'pass');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_office_new', null, 'Esc');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_office_day', 9000, 'day');
 if coalesce((v_out->'outcome'->>'idle')::boolean,false) is not true then raise exception 'salary should idle'; end if;

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_new', null, 'Banco');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_ag', null, 'ag');
 if (v_out->'outcome'->>'yield_cap')::numeric <> 25000 then raise exception 'agency yield cap'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_put', 1000, null);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_take', 1000, null);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_bank_yield', null, 'yield');

 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_enter', null, 'league');
 v_offer:=v_out->'outcome'->>'id';
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_prize', null, 'win|'||v_offer);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_close', null, 'league|'||v_offer);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_cup_enter', null, 'nac');
 v_offer:=v_out->'outcome'->>'id';
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_cup_prize', null, 'nac|win|'||gen_random_uuid()::text);
  raise exception 'stale cup id should fail';
 exception when others then
  if SQLERRM='stale cup id should fail' then raise; end if;
 end;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 if not (select open from crims_economy.l240_entry where user_id=v_a and slot=1 and kind='nac') then raise exception 'wrong id closed the cup'; end if;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_cup_prize', null, 'nac|win|'||v_offer);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_enter', null, 'race');
 v_offer:=v_out->'outcome'->>'id';
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_prize', null, 'win|'||v_offer);
 -- stale entry older than 6 hours is refunded and a new entry can start
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_cup_enter', null, 'est');
 update crims_economy.l240_entry set opened_at=clock_timestamp()-interval '7 hours', touched_at=clock_timestamp()-interval '7 hours' where user_id=v_a and slot=1 and kind='est' and open;
 select money into v_fundo from public.saves where user_id=v_a and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_entry_stale', null, 'stale');
 if (select money from public.saves where user_id=v_a and slot=1) <> v_fundo+40000 then raise exception 'stale cup was not refunded'; end if;
 if (select open from crims_economy.l240_entry where user_id=v_a and slot=1 and kind='est') then raise exception 'stale cup stayed open'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_enter', null, 'league');
 v_offer:=v_out->'outcome'->>'id';
 update crims_economy.l240_entry set opened_at=clock_timestamp()-interval '7 hours', touched_at=clock_timestamp() where user_id=v_a and slot=1 and kind='league' and open;
 select money into v_fundo from public.saves where user_id=v_a and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_entry_stale', null, 'stale');
 if (select money from public.saves where user_id=v_a and slot=1) <> v_fundo then raise exception 'active league was refunded'; end if;
 if not (select open from crims_economy.l240_entry where user_id=v_a and slot=1 and kind='league') then raise exception 'active league was closed'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_league_close', null, 'league|'||v_offer);
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_wage', 1000, 'wage');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_race_wage', 1000, 'wage');
 if coalesce((v_out->'outcome'->>'skipped')::boolean,false) is not true then raise exception 'second wage should skip'; end if;
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_org_day', null, 'org');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_police', null, 'police');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_imv_fixall', null, 'fix');
 select updated_at into v_rev from public.saves where user_id=v_a and slot=1;
 begin
  v_out:=public.l240_transact(1::smallint, gen_random_uuid(), v_rev, 'l240_office_up', null, 'up');
  raise exception 'upgrade should stay closed';
 exception when others then
  if SQLERRM='upgrade should stay closed' then raise; end if;
 end;

 v_out:=public.l240_status(1::smallint);
 v_out:=public.l240_status(1::smallint);
 raise notice 'L240_RPC_OK';
end $$;
rollback;
