-- Lote 241: RPCs com o lote ligado. Sempre ROLLBACK. Sequências voltam ao valor anterior.
begin;

do $$
declare
 v_user uuid:='00000000-0000-4000-8000-000000000241';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_seq_adm bigint;
 v_seq_rej bigint;
 v_adm_called boolean;
 v_rej_called boolean;
 v_money numeric;
begin
 select last_value, is_called into v_seq_adm, v_adm_called from public.adm_cmd_id_seq;
 select last_value, is_called into v_seq_rej, v_rej_called from crims_economy.l231_rejections_id_seq;
 if not crims_economy.l241_on() then raise exception 'L241 precisa estar ligado'; end if;
 if crims_economy.l241_job_wage('pes',1200,0,true) <> 1500 then raise exception 'pesca deveria pagar 1500 por expediente'; end if;
 if crims_economy.l241_job_wage('jar',1000,0,true) <> 1250 then raise exception 'jardim deveria pagar 1250 por expediente'; end if;
 if crims_economy.l233_rank(72) <> 2 then raise exception 'promocao passou de 2x'; end if;
 if crims_economy.l233_rank(6) <> 1.25 then raise exception 'promocao inicial'; end if;
 if crims_economy.l241_job_wage('jar',1000,375,true) <> 1562.50 then raise exception '15 expedientes nao podem chegar ao topo'; end if;

 insert into auth.users(id,aud,role,created_at,updated_at) values (v_user,'authenticated','authenticated',now(),now()) on conflict do nothing;
 v_data:='{"money":8000000,"bank":0,"loan":0,"day":2,"lv":8,"xp":0,"pres":0,"ch":0,"st":{"cr":1,"wk":0,"bj":0},"clubTeam":{"players":[{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70},{"ovr":70}]},"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"last":1,"l215s":1,"l214ver":241}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values (v_user,1,v_data::text,2,8,8000000,'v241')
  on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money;
 perform set_config('request.jwt.claim.sub', v_user::text, true);
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=crims_economy.l233_apply(1::smallint, gen_random_uuid(), v_rev, 'l233_job_start', null::numeric, 'jar');
 if (v_out->'outcome'->>'wage')::numeric <> 1250 then raise exception 'salario do jardim %', v_out->'outcome'->>'wage'; end if;
 update crims_economy.l233_shift set ready_at=clock_timestamp()-interval '1 second' where user_id=v_user and claimed_at is null;
 perform set_config('request.jwt.claims','',true); perform set_config('request.jwt.claim.sub','',true);
 update public.saves set data=jsonb_set(jsonb_set(data::jsonb,'{xp}','1.5'::jsonb),'{res}','5.5'::jsonb)::text where user_id=v_user and slot=1;
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform crims_economy.l233_apply(1::smallint, gen_random_uuid(), v_rev, 'l233_job_claim', null::numeric, 'jar');
 if (select money from public.saves where user_id=v_user and slot=1) <> 8001250 then raise exception 'jardim nao creditou 1250'; end if;
 if (select data::jsonb->>'res' from public.saves where user_id=v_user and slot=1) <> '5.5' then raise exception 'respeito fracionario foi alterado sem subir de nivel'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint, gen_random_uuid(), v_rev, 'l238_guitar', null, 'ok');
 if (v_out->'outcome'->>'money')::numeric <> 500 then raise exception 'violao %', v_out->'outcome'; end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint, gen_random_uuid(), v_rev, 'l238_crime', null, '0');
 if coalesce((v_out->'outcome'->>'ok')::boolean,false) and ((v_out->'outcome'->>'money')::numeric < 600 or (v_out->'outcome'->>'money')::numeric > 1000) then
  raise exception 'crime fora da faixa %', v_out->'outcome';
 end if;

 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint, gen_random_uuid(), v_rev, 'l238_ach', null, 'lv5');
 if (v_out->'outcome'->>'money')::numeric <> 1000 then raise exception 'meta nivel 5'; end if;

 -- crime antigo 11 cai numa das 7 faixas e nao estoura
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform set_config('request.jwt.claims','',true); perform set_config('request.jwt.claim.sub','',true);
 update public.saves set lv=20, data=jsonb_set(data::jsonb,'{lv}','20'::jsonb)::text where user_id=v_user and slot=1;
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);
 insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv) values (v_user,1,0,20,0,0,20)
  on conflict (user_id,slot) do update set lv=20;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint, gen_random_uuid(), v_rev, 'l238_crime', null, '11');
 if v_out->'outcome' is null then raise exception 'crime 11 sem resultado'; end if;

 -- fabrica: venda cobre o custo e fica com 60% do lucro antigo
 insert into crims_economy.l233_catalog(k,kind,label,base_price,base_income,parent,duration)
  values ('pao','product','Pão',800,120,'ff',25) on conflict (k) do nothing;
 insert into crims_economy.l233_stock(user_id,slot,epoch,k,qty)
  values (v_user,1,crims_economy.l232_reset_at(v_user),'pao',10)
  on conflict (user_id,slot,epoch,k) do update set qty=10;
 select money into v_money from public.saves where user_id=v_user and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=crims_economy.l233_apply(1::smallint, gen_random_uuid(), v_rev, 'l233_factory_sell', null::numeric, 'pao');
 if (v_out->'outcome'->>'money')::numeric <= 850 then raise exception 'fabrica vendeu abaixo do custo %', v_out->'outcome'; end if;

 -- prestigio abaixo de 3 milhoes e recusado e o saldo permanece
 perform set_config('request.jwt.claims','',true); perform set_config('request.jwt.claim.sub','',true);
 update public.saves set money=100000, data=jsonb_set(jsonb_set(data::jsonb,'{money}','100000'::jsonb),'{l82}','{"cc":7,"ccu":"7000000000000"}'::jsonb)::text where user_id=v_user and slot=1;
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);
 select money into v_money from public.saves where user_id=v_user and slot=1;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  v_out:=public.l241_transact(1::smallint, gen_random_uuid(), v_rev, 'l241_prestige', null, 'pres');
  raise exception 'prestigio baixo deveria falhar';
 exception when others then
  if SQLERRM='prestigio baixo deveria falhar' then raise; end if;
 end;
 if (select money from public.saves where user_id=v_user and slot=1) <> v_money then raise exception 'prestigio recusado alterou saldo'; end if;

 -- CDB ja resgatado nao entra no patrimonio
 insert into crims_economy.l232_cdb(id,user_id,slot,principal,term,rate,started_at,due_at,redeemed_at,payout)
  values (gen_random_uuid(), v_user, 1, 3200000, 3, 0.01, clock_timestamp(), clock_timestamp(), clock_timestamp(), 3232000);
 if crims_economy.l241_networth(v_user,1::smallint,(select data::jsonb from public.saves where user_id=v_user and slot=1)) >= 3000000 then
  raise exception 'CDB resgatado ainda conta no patrimonio';
 end if;
 delete from crims_economy.l232_cdb where user_id=v_user and slot=1;

 -- prestigio com patrimonio suficiente aplica, guarda CCoin e reinicia o dinheiro
 perform set_config('request.jwt.claims','',true); perform set_config('request.jwt.claim.sub','',true);
 update public.saves set money=4000000, data=jsonb_set(jsonb_set(data::jsonb,'{money}','4000000'::jsonb),'{pres}','0'::jsonb)::text where user_id=v_user and slot=1;
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l241_transact(1::smallint, gen_random_uuid(), v_rev, 'l241_prestige', null, 'pres');
 if (select money from public.saves where user_id=v_user and slot=1) <> 5000 then raise exception 'prestigio nao reiniciou o dinheiro'; end if;
 if (select data::jsonb#>>'{l82,cc}' from public.saves where user_id=v_user and slot=1) <> '7' then raise exception 'prestigio apagou CCoin'; end if;
 if (select pres from crims_economy.l236_progress where user_id=v_user and slot=1) <> 1 then raise exception 'prestigio nao gravou o nivel'; end if;

 -- o prestigio antigo fica recusado enquanto o lote 241 esta ligado
 begin
  perform public.l236_prestige(1::smallint, gen_random_uuid(), (select updated_at from public.saves where user_id=v_user and slot=1));
  raise exception 'prestigio antigo deveria ser recusado';
 exception when others then
  if SQLERRM='prestigio antigo deveria ser recusado' then raise; end if;
  if SQLERRM not like '%CD3_L241_PRESTIGE%' then raise; end if;
 end;

 -- liga ativa nao fecha so porque ficou 6 h parada
 perform set_config('request.jwt.claims','',true); perform set_config('request.jwt.claim.sub','',true);
 update public.saves set data=jsonb_set(data::jsonb,'{football}','{"clubLeague":{"finished":false,"season":1}}'::jsonb)::text where user_id=v_user and slot=1;
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);
 insert into crims_economy.l240_entry(user_id,epoch,slot,kind,paid,returned,open,opened_at,touched_at,id)
  values(v_user, crims_economy.l232_reset_at(v_user), 1, 'league', 20000, 1200, true, clock_timestamp()-interval '7 hours', clock_timestamp()-interval '7 hours', gen_random_uuid())
  on conflict (user_id,epoch,slot,kind) do update set paid=20000, returned=1200, open=true, opened_at=clock_timestamp()-interval '7 hours', touched_at=clock_timestamp()-interval '7 hours';
 v_out:=public.l241_status(1::smallint);
 if not (select open from crims_economy.l240_entry where user_id=v_user and slot=1 and kind='league') then raise exception 'liga ativa foi fechada'; end if;
 perform set_config('request.jwt.claims','',true); perform set_config('request.jwt.claim.sub','',true);
 update public.saves set data=(data::jsonb #- '{football,clubLeague}')::text where user_id=v_user and slot=1;
 perform set_config('request.jwt.claim.sub', v_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub',v_user,'role','authenticated')::text, true);

 -- liga abandonada que ja pagou premio e fechada sem mexer no dinheiro
 insert into crims_economy.l240_entry(user_id,epoch,slot,kind,paid,returned,open,opened_at,touched_at,id)
  values(v_user, crims_economy.l232_reset_at(v_user), 1, 'league', 20000, 1200, true, clock_timestamp()-interval '7 hours', clock_timestamp()-interval '7 hours', gen_random_uuid())
  on conflict (user_id,epoch,slot,kind) do update set paid=20000, returned=1200, open=true, opened_at=clock_timestamp()-interval '7 hours', touched_at=clock_timestamp()-interval '7 hours';
 select money into v_money from public.saves where user_id=v_user and slot=1;
 v_out:=public.l241_status(1::smallint);
 if (select open from crims_economy.l240_entry where user_id=v_user and slot=1 and kind='league') then raise exception 'liga abandonada continua aberta'; end if;
 if (select money from public.saves where user_id=v_user and slot=1) <> v_money then raise exception 'fechar liga alterou saldo'; end if;

 v_out:=public.l241_status(1::smallint);
 raise notice 'L241_RPC_OK';

 perform setval('public.adm_cmd_id_seq', v_seq_adm, v_adm_called);
 perform setval('crims_economy.l231_rejections_id_seq', v_seq_rej, v_rej_called);
end $$;
rollback;
