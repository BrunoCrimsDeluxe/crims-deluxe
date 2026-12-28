-- Isolated synthetic player, actual production functions, all changes rolled back.
-- No existing player is read for financial outcomes or modified. Synthetic market trade
-- is locked and rolled back; run only in a short maintenance/test transaction.
begin;
do $$
declare u uuid:='00000000-0000-4000-8000-000000000232'; u2 uuid:='00000000-0000-4000-8000-000000000233';
 d jsonb; rev timestamptz; x jsonb; rid uuid; contract_id text; n numeric; oldcc numeric; newcc numeric; asset text; season int; test_prize_id bigint;
begin
 if exists(select 1 from auth.users where id in(u,u2)) then raise exception 'test identity already exists';end if;
 if crims_economy.l232_rate(3)<>0.0008 or crims_economy.l232_periods('2026-01-01 00:00:00+00','2026-01-01 00:40:00+00')<>2 then raise exception 'rate/period';end if;
 if (crims_economy.l232_cc('{"money":1,"bank":0,"l82":{"cc":999999910091.01,"ccu":"999999910091010000000001"}}',1)#>>'{l82,ccu}')<>'999999910091010000000002' then raise exception 'fixed point';end if;
 for i in 1..50 loop if crims_economy.l232_random(37) not between 0 and 36 then raise exception 'random bounds';end if;end loop;
 if has_function_privilege('anon','public.l232_transact(smallint,uuid,timestamptz,text,numeric,text)','execute') or
    has_function_privilege('authenticated','crims_economy.l232_apply(smallint,uuid,timestamptz,text,numeric,text)','execute') or
    has_table_privilege('authenticated','crims_economy.l232_permits','insert') then raise exception 'privilege';end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values(u,'authenticated','authenticated',now(),now()),(u2,'authenticated','authenticated',now(),now());
 d:='{"money":100000,"bank":50000,"loan":0,"day":1,"lv":1,"cdb":[],"fii":{"principal":500,"earned":0},"l82":{"cc":1000000,"ccu":"1000000000000000000"},"last":123,"l215s":123,"l214ver":232}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values(u,1,d::text,1,1,100000,'v232');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated','session_id',gen_random_uuid())::text,true);
 update crims_economy.l232_config set enabled=true where id=1;
 rid:=gen_random_uuid();
 x:=public.l232_transact(1::smallint,rid,rev,'cdb_open',1000,'3');contract_id:=x#>>'{outcome,contract,id}';
 if contract_id is null or (x->>'duplicate')::boolean then raise exception 'cdb open';end if;
 select data::jsonb,updated_at into d,rev from public.saves where user_id=u and slot=1;
 if (d->>'bank')::numeric<>49000 or jsonb_array_length(d->'cdb')<>1 then raise exception 'cdb debit';end if;
 x:=public.l232_transact(1::smallint,rid,rev,'cdb_open',1000,'3');
 if x->>'duplicate'<>'true' then raise exception 'idempotency';end if;
 begin perform public.l232_transact(1::smallint,rid,rev,'cdb_open',2000,'3');raise exception 'request reused';exception when others then if sqlerrm not like '%CD3_L232_REQUEST_REUSE%' then raise;end if;end;
 update public.saves set data=jsonb_set(data::jsonb,'{money}','99999999')::text where user_id=u and slot=1;
 if (select (data::jsonb->>'money')::numeric from public.saves where user_id=u and slot=1)<>100000 then raise exception 'forged credit';end if;
 update public.saves set data=jsonb_set(jsonb_set(data::jsonb,'{bank}','48000'),'{cdb,0,principal}','2000')::text where user_id=u and slot=1;
 if (select (data::jsonb#>>'{cdb,0,principal}')::numeric from public.saves where user_id=u and slot=1)<>1000 then raise exception 'forged CDB';end if;
 update crims_economy.l232_cdb set due_at=clock_timestamp()-interval '1 second' where id::text=contract_id;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'cdb_claim');
 if (x#>>'{outcome,payout}')::numeric<>1002.40 or (x#>>'{outcome,count}')::int<>1 then raise exception 'maturity %',x->'outcome';end if;
 select data::jsonb,updated_at into d,rev from public.saves where user_id=u and slot=1;
 if (d->>'bank')::numeric<>50002.40 or jsonb_array_length(d->'cdb')<>0 then raise exception 'cdb credit';end if;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'cdb_claim');
 if (x#>>'{outcome,payout}')::numeric<>0 then raise exception 'double CDB';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'fii_open',1000,null);
 update crims_economy.l232_fii set started_at=clock_timestamp()-interval '40 minutes 1 second' where user_id=u and slot=1;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'fii_claim');
 if (x#>>'{outcome,income}')::numeric<>4 then raise exception 'FII legacy yield or wrong accrual %',x->'outcome';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'fii_claim');
 if (x#>>'{outcome,income}')::numeric<>0 then raise exception 'double FII';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 begin perform public.l232_transact(1::smallint,gen_random_uuid(),rev,'fii_close',600,null);raise exception 'unlocked verified FII';exception when others then if sqlerrm not like '%CD3_L232_FII_LOCK%' then raise;end if;end;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'fii_close',500,null);
 if (x#>>'{outcome,principal}')::numeric<>500 then raise exception 'legacy principal';end if;
 select updated_at,(data::jsonb->>'money')::numeric into rev,n from public.saves where user_id=u and slot=1;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'roulette',100,'r');
 if (x#>>'{outcome,number}')::int not between 0 and 36 or (select (data::jsonb->>'money')::numeric from public.saves where user_id=u and slot=1)<>n+(x#>>'{outcome,net}')::numeric then raise exception 'roulette';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 begin perform public.l232_transact(1::smallint,gen_random_uuid(),rev,'roulette',100,'r');raise exception 'no cooldown';exception when others then if sqlerrm not like '%CD3_L232_COOLDOWN%' then raise;end if;end;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'lot_buy',null,'42');
 select updated_at into rev from public.saves where user_id=u and slot=1;
 begin perform public.l232_transact(1::smallint,gen_random_uuid(),rev,'lot_buy',null,'42');raise exception 'duplicate number';exception when others then if sqlerrm not like '%CD3_L232_NUMBER%' then raise;end if;end;
 insert into crims_economy.l232_lot_round(round_id,prize_cc,result,drawn_at) values(-987654321,200000,42,clock_timestamp());
 insert into crims_economy.l232_lot_ticket(user_id,slot,round_id,number,bought_at) values(u,1,-987654321,42,clock_timestamp()),(u,1,-987654321,43,clock_timestamp());
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'lot_claim');
 if x#>>'{outcome,ccoin}'<>'200000' or (x#>>'{outcome,money}')::numeric<>10000 then raise exception 'lot payment %',x->'outcome';end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'lot_claim');
 if (x#>>'{outcome,ccoin}')::numeric<>0 then raise exception 'lot duplicate';end if;
 select id into season from public.liga_temp order by id desc limit 1;
 if season is not null then
  insert into public.liga_premio(user_id,temporada,rodada,valor,txt,tipo,visto,at) values(u,season,1,10000,'test only','rodada',false,clock_timestamp()) returning id into test_prize_id;
  select updated_at into rev from public.saves where user_id=u and slot=1;
  x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'league_claim');
  if (x#>>'{outcome,money}')::numeric<>10000 or not exists(select 1 from crims_economy.l232_league_claim where prize_id=test_prize_id and user_id=u) then raise exception 'league payment';end if;
  select updated_at into rev from public.saves where user_id=u and slot=1;
  x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'league_claim');
  if (x#>>'{outcome,money}')::numeric<>0 then raise exception 'league double';end if;
 end if;
 select k into asset from public.bolsa_ativo where q>10005 order by k limit 1;
 if asset is not null then
  select updated_at,(crims_economy.l231_vector(data)->>'ccu')::numeric into rev,oldcc from public.saves where user_id=u and slot=1;
  x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'stock_buy',1,asset||'|1000000');
  select updated_at,(crims_economy.l231_vector(data)->>'ccu')::numeric into rev,newcc from public.saves where user_id=u and slot=1;
  if oldcc-newcc<>(x#>>'{outcome,total_ccoin}')::numeric*1000000000000 then raise exception 'stock debit';end if;
  x:=public.l232_transact(1::smallint,gen_random_uuid(),rev,'stock_sell',1,asset||'|0');
  select updated_at into rev from public.saves where user_id=u and slot=1;
  begin perform public.l232_transact(1::smallint,gen_random_uuid(),rev,'stock_sell',1,asset||'|0');raise exception 'stock unverified sale';exception when others then if sqlerrm not like '%CD3_L232_STOCK_LEGACY%' then raise;end if;end;
 end if;
 if exists(select 1 from crims_economy.l232_permits where user_id=u) then raise exception 'unconsumed permit';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',u2,'role','authenticated')::text,true);
 begin perform public.l232_transact(1::smallint,gen_random_uuid(),rev,'lot_claim');raise exception 'other owner';exception when others then if sqlerrm not like '%CD3_L232_NO_SAVE%' then raise;end if;end;
end $$;
select 'PASS: CDB, FII, roulette, lottery, league, stock, idempotency, precision, permissions and forged credit' as result;
rollback;
