-- Lote 238: exercita cada RPC pelo menos duas vezes. Sempre ROLLBACK no fim.
-- variable_conflict=error deve estar ligado. Rodar numa cópia ou no stub local.

begin;
set local plpgsql.variable_conflict = 'error';

do $$
declare
 v_user uuid:='00000000-0000-4000-8000-000000000238';
 v_gean uuid:='00000000-0000-4000-8000-000000000239';
 v_data jsonb;
 v_rev timestamptz;
 v_out jsonb;
 v_money numeric;
 v_id text;
 v_i int;
 v_fail text;
begin
 if to_regprocedure('public.l238_transact(smallint,uuid,timestamptz,text,numeric,text)') is null then
  raise exception 'aplicar 01-04 do lote 238 antes deste teste';
 end if;
 if current_setting('plpgsql.variable_conflict') is distinct from 'error' then
  raise exception 'plpgsql.variable_conflict precisa ser error';
 end if;

 insert into auth.users(id,aud,role,created_at,updated_at) values
  (v_user,'authenticated','authenticated',now(),now()),
  (v_gean,'authenticated','authenticated',now(),now())
 on conflict do nothing;
 insert into public.profiles(user_id,nick) values (v_user,'l238stub_tester'), (v_gean,'Gean Beck l238stub')
 on conflict (user_id) do update set nick=excluded.nick;

 v_data:='{"money":20000000,"bank":0,"loan":0,"day":4,"lv":10,"xp":0,"pres":3,"cdb":[],"fii":{"principal":0,"earned":0},"l82":{"cc":9,"ccu":"9000000000000000"},"last":123,"l215s":123,"l214ver":238,"st":{"cr":2,"bj":5},"l51r":"reset-token","l53a":7}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values
  (v_user,1,v_data::text,4,10,20000000,'v238'),
  (v_gean,1,'{"money":2000,"bank":0,"loan":0,"day":1,"lv":1,"xp":0,"pres":0,"cdb":[],"fii":{"principal":0},"l82":{"cc":0,"ccu":"0"},"last":1,"l215s":1,"l214ver":238}','1',1,2000,'v238')
 on conflict (user_id,slot) do update set data=excluded.data, money=excluded.money, lv=excluded.lv, day=excluded.day;
 insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv)
  values (v_user,1,3,10,0,3,10)
 on conflict (user_id,slot) do update set pres=3, lv=10;

 perform set_config('request.jwt.claim.sub', v_user::text, true);
 perform set_config('request.jwt.claim.role', 'authenticated', true);
 perform set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);

 -- status duas vezes
 v_out:=public.l238_status(1::smallint);
 if coalesce((v_out->>'enabled')::boolean,false) is not true then raise exception 'status 1 %', v_out; end if;
 v_out:=public.l238_status(1::smallint);
 if v_out->>'server_time' is null then raise exception 'status 2'; end if;

 -- tutorial duas vezes; a segunda do mesmo passo falha
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_tut',null,'wk');
 if (v_out#>>'{outcome,money}')::numeric<>200 then raise exception 'tut1 %', v_out; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_tut',null,'wk');
  raise exception 'tut repetido passou';
 exception when others then
  if sqlerrm='tut repetido passou' then raise; end if;
 end;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_tut',null,'cr');
 if (v_out#>>'{outcome,money}')::numeric<>300 then raise exception 'tut2 %', v_out; end if;

 -- metas duas vezes
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_ach',null,'lv5');
 if (v_out#>>'{outcome,money}')::numeric<>2000 then raise exception 'ach lv5 %', v_out; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_ach',null,'cr1');
 if (v_out#>>'{outcome,money}')::numeric<>1000 then raise exception 'ach cr1 %', v_out; end if;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),(select updated_at from public.saves where user_id=v_user and slot=1),'l238_ach',null,'casa');
  raise exception 'casa paga passou';
 exception when others then
  if sqlerrm='casa paga passou' then raise; end if;
 end;

 -- crime duas vezes
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_crime',null,'0');
 if v_out->'outcome' is null then raise exception 'crime1'; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_crime',null,'4');
 if v_out->'outcome' is null then raise exception 'crime2'; end if;
 if coalesce((v_out#>>'{outcome,ok}')::boolean,false) and ((v_out#>>'{outcome,money}')::numeric<120 or (v_out#>>'{outcome,money}')::numeric>300) then
  raise exception 'crime pichar fora da faixa %', v_out;
 end if;

 -- partida: sem resultado falha; win e loss
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_club_match',null,'random');
  raise exception 'partida sem resultado passou';
 exception when others then
  if sqlerrm='partida sem resultado passou' then raise; end if;
 end;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_club_match',null,'win');
 if v_out#>>'{outcome,result}'<>'win' then raise exception 'match1 %', v_out; end if;
 update crims_economy.l238_usage set window_start=clock_timestamp()-interval '1 minute' where user_id=v_user and k='club_match:cd';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_club_match',null,'loss');
 if v_out#>>'{outcome,result}'<>'loss' then raise exception 'match2 %', v_out; end if;

 -- violão duas vezes (teto horário e diário aplicados)
 update crims_economy.l238_usage set window_start=clock_timestamp()-interval '1 minute' where user_id=v_user and k='guitar:cd';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_guitar',null,'mus');
 if (v_out#>>'{outcome,money}')::numeric<>2000 then raise exception 'guitar1 cliente nao escolhe valor %', v_out; end if;
 update crims_economy.l238_usage set window_start=clock_timestamp()-interval '1 minute' where user_id=v_user and k='guitar:cd';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_guitar',null,'ok');
 if (v_out#>>'{outcome,money}')::numeric<>2000 then raise exception 'guitar2 %', v_out; end if;

 -- paciência start+recycle+end, duas partidas; segunda antes de 60s falha
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_start',1000,null);
 if (v_out#>>'{outcome,bet}')::numeric<>1000 then raise exception 'pac start %', v_out; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_end',52,'1');
  raise exception 'pac cedo passou';
 exception when others then
  if sqlerrm='pac cedo passou' then raise; end if;
 end;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_recycle',null,null);
 if (v_out#>>'{outcome,cost}')::numeric<>100 then raise exception 'recycle %', v_out; end if;
 update crims_economy.l238_pac set started_at=clock_timestamp()-interval '61 seconds' where user_id=v_user;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_end',52,'1');
 if (v_out#>>'{outcome,money}')::numeric > 2200 then raise exception 'pac teto %', v_out; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_start',500,null);
 update crims_economy.l238_pac set started_at=clock_timestamp()-interval '61 seconds' where user_id=v_user;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_abort',null,null);
 if coalesce((v_out#>>'{outcome,aborted}')::boolean,false) is not true then raise exception 'abort %', v_out; end if;
 -- segunda partida completa
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_start',200,null);
 update crims_economy.l238_pac set started_at=clock_timestamp()-interval '61 seconds' where user_id=v_user;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_pac_end',10,'3');
 if v_out#>>'{outcome,cards}'<>'10' then raise exception 'pac2 %', v_out; end if;

 -- jovens: scout, buy, sell cedo falha, sell depois
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_youth_scout',null,'scout');
 v_id:=v_out#>>'{outcome,id}';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_youth_sell',null,v_id);
  raise exception 'revenda imediata passou';
 exception when others then
  if sqlerrm='revenda imediata passou' then raise; end if;
 end;
 update crims_economy.l238_youth set bought_at=clock_timestamp()-interval '21 minutes' where id=v_id::uuid;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_youth_sell',null,v_id);
 if (v_out#>>'{outcome,money}')::numeric<>17500 then raise exception 'youth sell %', v_out; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_youth_buy',8000,'Outro');
 if (v_out#>>'{outcome,sale}')::numeric<>5600 then raise exception 'youth buy %', v_out; end if;

 -- luxo duas vezes; segunda do mesmo item falha
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_luxury',null,'iate');
 if (v_out#>>'{outcome,cost}')::numeric<>5000000 then raise exception 'lux1 %', v_out; end if;
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_luxury',null,'iate');
  raise exception 'lux repetido passou';
 exception when others then
  if sqlerrm='lux repetido passou' then raise; end if;
 end;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_luxury',null,'cobertura');
 if (v_out#>>'{outcome,cost}')::numeric<>8000000 then raise exception 'lux2 %', v_out; end if;

 -- teto: força uso diário de guitarra até o limite e a chamada seguinte falha
 insert into crims_economy.l238_usage(user_id,epoch,k,window_start,n)
  values (v_user, crims_economy.l232_reset_at(v_user), 'guitar:d', clock_timestamp(), 48)
 on conflict (user_id,epoch,k) do update set n=48, window_start=clock_timestamp();
 update crims_economy.l238_usage set window_start=clock_timestamp()-interval '1 minute' where user_id=v_user and k='guitar:cd';
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_guitar',null,'ok');
  raise exception 'teto guitarra passou';
 exception when others then
  if sqlerrm='teto guitarra passou' then raise; end if;
 end;

 -- reinício em conta com reset admin e prestígio
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 v_out:=public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_restart',null,null);
 if (v_out#>>'{outcome,money}')::numeric<>5000 then raise exception 'restart %', v_out; end if;
 select data::jsonb->>'l51r', (data::jsonb->>'pres')::int, (data::jsonb->>'money')::numeric, data::jsonb->>'l53a'
   into v_fail, v_i, v_money, v_id
   from public.saves where user_id=v_user and slot=1;
 if v_fail is distinct from 'reset-token' then raise exception 'restart perdeu l51r'; end if;
 if v_i<>3 then raise exception 'restart perdeu prestigio %', v_i; end if;
 if v_money<>5000 then raise exception 'restart saldo %', v_money; end if;
 if v_id is distinct from '7' then raise exception 'restart perdeu l53a'; end if;
 if (select data::jsonb#>>'{l82,ccu}' from public.saves where user_id=v_user and slot=1) is distinct from '0' then
  raise exception 'restart manteve ccoin';
 end if;
 -- segundo reinício imediato falha pelo intervalo
 select updated_at into v_rev from public.saves where user_id=v_user and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),v_rev,'l238_restart',null,null);
  raise exception 'restart duplo passou';
 exception when others then
  if sqlerrm='restart duplo passou' then raise; end if;
 end;

 -- l238_take duas vezes no mesmo teto (regressão n=n+1)
 perform crims_economy.l238_take(v_user, crims_economy.l232_reset_at(v_user), 'crime', true);
 perform crims_economy.l238_take(v_user, crims_economy.l232_reset_at(v_user), 'crime', true);

 raise notice 'L238_RPC_OK';
end $$;

rollback;
