-- Lote 242 revisão 2. Sempre ROLLBACK. Sequências voltam ao valor anterior.
begin;
do $$
declare
 v_user uuid:='00000000-0000-4000-8000-000000000242';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_money numeric;
 v_seq_adm bigint;
 v_seq_rej bigint;
 v_adm boolean;
 v_rej boolean;
begin
 select last_value, is_called into v_seq_adm, v_adm from public.adm_cmd_id_seq;
 select last_value, is_called into v_seq_rej, v_rej from crims_economy.l231_rejections_id_seq;
 if not crims_economy.l242_on() then raise exception 'L242 precisa estar ligado'; end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values (v_user,'authenticated','authenticated',now(),now()) on conflict do nothing;
 v_data:='{"money":2000000,"bank":0,"loan":0,"day":1,"lv":1,"xp":90,"pres":0,"ch":1,"res":5.5,"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"l39":{"ma":{"col":{},"rp":0}},"rpg":{"inventory":[{"id":"it1","price":2000}]},"w":[],"v":[],"last":1,"l215s":1,"l214ver":242}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values (v_user,1,v_data::text,1,1,2000000,'v242')
  on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money;
 perform set_config('request.jwt.claim.sub', v_user::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_chest', null, 'chest');
 if v_out->'patch' is null or v_out->'removed' is null then raise exception 'commit sem patch'; end if;
 if (v_out->'outcome'->'cards'->>0) is null then raise exception 'bau sem carta'; end if;
 if (v_out->'outcome'->>'money')::numeric <> 300 then raise exception 'bau diferente de 300'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_chest', null, 'chest');
  raise exception 'bau repetido deveria falhar';
 exception when others then
  if SQLERRM='bau repetido deveria falhar' then raise; end if;
  if SQLERRM not like '%CD3_L242_CLAIMED%' then raise; end if;
 end;

 select (data::jsonb->>'money')::numeric into v_money from public.saves where user_id=v_user and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_start', null, 'fight');
 if (select (data::jsonb->>'money')::numeric from public.saves where user_id=v_user and slot=1) <> v_money then raise exception 'briga cobrou entrada'; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_start', null, 'fight');
 update crims_economy.l242_play set started_at=clock_timestamp()-interval '5 seconds' where user_id=v_user and k='fight';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_fight', 1, 'fight');
 if (v_out->'outcome'->>'money')::numeric <> 300 then raise exception 'briga nao pagou 300'; end if;
 if (v_out->'outcome'->>'win') <> 'true' then raise exception 'briga sem vitoria'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_start', null, 'pesca');
 update crims_economy.l242_play set started_at=clock_timestamp()-interval '5 seconds' where user_id=v_user and k='pesca';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_mini', 1, 'pesca');
 if (v_out->'outcome'->>'money')::numeric <> 500 then raise exception 'pesca diferente de 500'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_start', 100, 'pool');
 select (data::jsonb->>'money')::numeric into v_money from public.saves where user_id=v_user and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_start', 100, 'pool');
 if (select (data::jsonb->>'money')::numeric from public.saves where user_id=v_user and slot=1) <> v_money then raise exception 'segunda sinuca cobrou de novo'; end if;
 update crims_economy.l242_play set started_at=clock_timestamp()-interval '9 seconds' where user_id=v_user and k='pool';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_casino', 1, 'pool');
 if (v_out->'outcome'->>'win') <> 'true' then raise exception 'sinuca vitoriosa virou derrota'; end if;
 if (v_out->'outcome'->>'money')::numeric <> 90 then raise exception 'sinuca lucro diferente de 90'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_pack', null, 'zum');
 if jsonb_array_length(v_out->'outcome'->'cards') <> 5 then raise exception 'pacote zumbi'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_sell', null, 'it1');
 if (v_out->'outcome'->>'money')::numeric > 400 then raise exception 'revenda acima do teto'; end if;

 raise notice 'L242_RPC_OK';
 perform setval('public.adm_cmd_id_seq', v_seq_adm, v_adm);
 perform setval('crims_economy.l231_rejections_id_seq', v_seq_rej, v_rej);
end $$;
rollback;
