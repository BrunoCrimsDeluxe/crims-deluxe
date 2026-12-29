-- Lote 242 revisão. Sempre ROLLBACK. Sequências voltam ao valor anterior.
begin;
do $$
declare
 v_user uuid:='00000000-0000-4000-8000-000000000242';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_seq_adm bigint;
 v_seq_rej bigint;
 v_adm boolean;
 v_rej boolean;
begin
 select last_value, is_called into v_seq_adm, v_adm from public.adm_cmd_id_seq;
 select last_value, is_called into v_seq_rej, v_rej from crims_economy.l231_rejections_id_seq;
 if not crims_economy.l242_on() then raise exception 'L242 precisa estar ligado'; end if;
 insert into auth.users(id,aud,role,created_at,updated_at) values (v_user,'authenticated','authenticated',now(),now()) on conflict do nothing;
 v_data:='{"money":5000,"bank":0,"loan":0,"day":1,"lv":1,"xp":90,"pres":0,"ch":1,"res":5.5,"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"l39":{"ma":{"col":{},"rp":0}},"last":1,"l215s":1,"l214ver":242}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values (v_user,1,v_data::text,1,1,5000,'v242')
  on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money;
 perform set_config('request.jwt.claim.sub', v_user::text, true);
 perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_chest', null, 'chest');
 if v_out->'patch' is null or v_out->'removed' is null then raise exception 'commit sem patch'; end if;
 if (v_out->'outcome'->'cards'->>0) is null then raise exception 'bau sem carta'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_chest', null, 'chest');
  raise exception 'bau repetido deveria falhar';
 exception when others then
  if SQLERRM='bau repetido deveria falhar' then raise; end if;
  if SQLERRM not like '%CD3_L242_CLAIMED%' then raise; end if;
 end;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_start', null, 'pesca');
 update crims_economy.l242_play set started_at=clock_timestamp()-interval '5 seconds' where user_id=v_user and k='pesca';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l242_transact(1::smallint, gen_random_uuid(), v_rev, 'l242_mini', null, 'pesca');
 if (v_out->'outcome'->>'money')::numeric > 1200 then raise exception 'pesca alta'; end if;
 if (select (data::jsonb->>'lv')::int from public.saves where user_id=v_user and slot=1) < 1 then raise exception 'nivel sumiu'; end if;

 raise notice 'L242_RPC_OK';
 perform setval('public.adm_cmd_id_seq', v_seq_adm, v_adm);
 perform setval('crims_economy.l231_rejections_id_seq', v_seq_rej, v_rej);
end $$;
rollback;
