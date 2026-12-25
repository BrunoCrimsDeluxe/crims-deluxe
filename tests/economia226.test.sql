-- Must run after consolidated definitions, within BEGIN ... ROLLBACK.
insert into auth.users(id,aud,role,email,email_confirmed_at,created_at,updated_at)
values('00000000-0000-4000-8000-000000000226','authenticated','authenticated','l226-synthetic@example.invalid',now(),now(),now()),
('00000000-0000-4000-8000-000000000227','authenticated','authenticated','l226-new@example.invalid',now(),now(),now());
insert into public.saves(user_id,slot,day,lv,money,client_ver,stats,data)
values('00000000-0000-4000-8000-000000000226',1,20,20,2000000,'v224','{"nw":2110000}',
'{"money":2000000,"bank":100000,"fii":{"principal":10000,"earned":0,"lastPaidDay":20,"lock":20},"cdb":[],"loan":0,"l82":{"cc":2,"ccu":"2000000000000"},"l75":{"wh":{"fe":10000,"au":500}},"l40":{"sp":{"on":1,"sci":20000}},"raw":100,"di":{},"en":100,"hp":100,"hu":100,"th":100,"day":20,"lv":20,"xp":0,"res":0,"pres":15,"prk":["cash"],"jail":0,"hosp":0,"heat":0,"biz":{"bar":1},"st":{"wk":0,"cr":0,"bj":0},"ach":{},"l48":{"ap":["test-receipt"]},"ch":0,"fp":0}');
-- ACTIVATION_PLACEHOLDER
create function pg_temp.cooldown226() returns void language sql as $$
 update crims_economy.l225_runtime set last_action=clock_timestamp()-interval '120 seconds',last_work=clock_timestamp()-interval '120 seconds' where user_id in ('00000000-0000-4000-8000-000000000226','00000000-0000-4000-8000-000000000227')
$$;
do $$ begin
 if crims_economy.l226_bj_total(array[1,1,9])<>21 or crims_economy.l226_bj_total(array[1,13])<>21 then raise exception 'ace rules';end if;
 if crims_economy.l226_pres_mul(15)<>3.75 then raise exception 'prestige scale';end if;
 if crims_economy.l226_random()<0 or crims_economy.l226_random()>=1 then raise exception 'random range';end if;
 if has_table_privilege('authenticated','crims_economy.l226_blackjack','SELECT') or has_table_privilege('authenticated','crims_economy.l226_lottery','INSERT') or has_function_privilege('authenticated','crims_economy.l226_dispatch(jsonb,uuid,smallint,uuid,timestamp with time zone,integer,text,jsonb)','EXECUTE') then raise exception 'private state accessible';end if;
 begin
 update public.saves set money=9e12 where user_id='00000000-0000-4000-8000-000000000226';
 raise exception 'forged save accepted';exception when insufficient_privilege then null;end;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000226',true);
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002001','cc_exchange','{"id":"fe","lots":"10"}');
 if not (r->>'ok')::boolean or (r#>>'{balances,ccoin}')::numeric<>2.00008 then raise exception 'exact CCoin %',r;end if;
 if (select x->>'stock' from jsonb_array_elements(public.l225_status()#>'{game,resources}') x where x->>'id'='fe')<>'9000' then raise exception 'stock not debited';end if;
 if public.l225_action('00000000-0000-4000-8000-000000002001','cc_exchange','{"id":"fe","lots":"10"}')<>r then raise exception 'CCoin replay changed result';end if;
 if public.l226_proof('00000000-0000-4000-8000-000000002001')#>>'{assets,before,resources,fe}'<>'10000' or public.l226_proof('00000000-0000-4000-8000-000000002001')#>>'{assets,after,resources,fe}'<>'9000' then raise exception 'CCoin asset proof';end if;
 begin perform public.l225_action('00000000-0000-4000-8000-000000002002','cc_exchange','{"id":"fe","lots":"10","rate":9000000}');raise exception 'rate injection accepted';exception when others then if sqlerrm not like '%parâmetros não autorizados%' then raise;end if;end;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002003','crime','{"id":"0"}');
 if not (r->>'ok')::boolean or (public.l225_status()#>>'{game,stats,cr}')::numeric<>1 or (public.l225_status()->>'energy')::numeric<>92 then raise exception 'crime check %',r;end if;
 if (r#>>'{balances,money}')::numeric-2000000>140 then raise exception 'crime earned beyond base';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002004','achievement','{"id":"0"}');
 if not (r->>'ok')::boolean then raise exception 'achievement not earned %',r;end if;
 if (select sum((x->>'amount')::numeric) from jsonb_array_elements(public.l225_statement()) x where x->>'source'='meta_0')<>300 then raise exception 'achievement amount';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002005','achievement','{"id":"0"}');if (r->>'ok')::boolean then raise exception 'achievement duplicated';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; b numeric; begin
 b:=(public.l225_status()#>>'{balances,money}')::numeric;
 r:=public.l225_action('00000000-0000-4000-8000-000000002006','biz_up','{"id":"bar"}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>b-16575 then raise exception 'biz cost %',r;end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002007','bank_loan','{}');
 if not (r->>'ok')::boolean or (r#>>'{balances,loan}')::numeric<>10000 then raise exception 'loan error %',r;end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002008','bank_repay','{}');
 if not (r->>'ok')::boolean or (r#>>'{balances,loan}')::numeric<>0 then raise exception 'repay error %',r;end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002009','bj_start','{"amount":"100"}');
 if not (r->>'ok')::boolean then raise exception 'blackjack start %',r;end if;
 if (public.l225_status()#>>'{game,blackjack,active}')::boolean and jsonb_array_length(public.l225_status()#>'{game,blackjack,dealer}')<>1 then raise exception 'dealer secret leaked';end if;
end $$;
reset role;
-- Force known cards on the synthetic hand only (test settlement deterministically).
update crims_economy.l226_blackjack set player=array[10,9],dealer=array[10,7],done=false,mult=null,message='fixture' where user_id='00000000-0000-4000-8000-000000000226';
select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; b numeric; begin
 b:=(public.l225_status()#>>'{balances,money}')::numeric;
 r:=public.l225_action('00000000-0000-4000-8000-000000002010','bj_stand','{}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>b+200 then raise exception 'blackjack settlement %',r;end if;
 if public.l225_action('00000000-0000-4000-8000-000000002010','bj_stand','{}')<>r then raise exception 'blackjack replay';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002011','lottery_buy','{"id":"123"}');
 if not (r->>'ok')::boolean then raise exception 'lot ticket %',r;end if;
 if (public.l225_status()#>'{game,lottery,tickets}')<>'[123]'::jsonb then raise exception 'lot ticket data';end if;
end $$;
reset role;
update crims_economy.l226_lottery set draw_at=clock_timestamp()-interval '1 second' where user_id='00000000-0000-4000-8000-000000000226';
update crims_economy.l225_runtime set day_start=clock_timestamp()-interval '1201 seconds' where user_id='00000000-0000-4000-8000-000000000226';
select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002012','sync','{}');
 if (r->>'day')::int<>21 then raise exception 'server day';end if;
 if public.l225_status()#>>'{game,lottery,drawn}' is null then raise exception 'lot not settled';end if;
 if not exists(select 1 from jsonb_array_elements(public.l225_statement()) x where x->>'source'='negocio_bar' and (x->>'amount')::numeric>0) then raise exception 'business income';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002020','factory_build','{"id":"lag"}');
 if not (r->>'ok')::boolean then raise exception 'factory build %',r;end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002021','factory_start','{"id":"lag"}');
 if not (r->>'ok')::boolean then raise exception 'factory production %',r;end if;
 if public.l225_status()#>>'{game,raw}'<>'99' then raise exception 'factory raw debit';end if;
end $$;
reset role;
update crims_economy.l226_factory_jobs set due_at=clock_timestamp()-interval '1 second' where user_id='00000000-0000-4000-8000-000000000226';
select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002022','sync','{}');
 if (select x->>'stock' from jsonb_array_elements(public.l225_status()#>'{game,products}') x where x->>'id'='lag')<>'10' then raise exception 'factory output';end if;
 if jsonb_array_length(public.l225_status()#>'{game,factory_jobs}')<>0 then raise exception 'factory job repeated';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; b numeric; begin
 b:=(public.l225_status()#>>'{balances,money}')::numeric;
 r:=public.l225_action('00000000-0000-4000-8000-000000002023','dist_sell','{"id":"lag","quantity":"all"}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>b+1870 then raise exception 'factory sale %',r;end if;
 if (select x->>'stock' from jsonb_array_elements(public.l225_status()#>'{game,products}') x where x->>'id'='lag')<>'0' then raise exception 'factory sale stock';end if;
end $$;
reset role;select pg_temp.cooldown226();set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000002013','prestige','{"confirm":"PRESTIGIO"}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>2000 or (r#>>'{balances,bank}')::numeric<>0 or (r#>>'{balances,ccoin}')::numeric<>2.00008 then raise exception 'prestige reset %',r;end if;
 if public.l225_status()#>>'{game,prestige}'<>'16' or (public.l225_status()->>'lv')::int<>1 then raise exception 'prestige/lv';end if;
 if public.l225_action('00000000-0000-4000-8000-000000002013','prestige','{"confirm":"PRESTIGIO"}')<>r then raise exception 'prestige replay';end if;
 if public.l225_status()#>>'{game,ach,0}'<>'1' then raise exception 'prior claim removed';end if;
end $$;
reset role;
do $$ begin
 if (select count(*) from crims_economy.l226_archive where user_id='00000000-0000-4000-8000-000000000226')<>1 then raise exception 'prestige archive count';end if;
 if (select data::jsonb#>'{l48,ap}' from public.saves where user_id='00000000-0000-4000-8000-000000000226')<>'["test-receipt"]'::jsonb then raise exception 'receipt lost';end if;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000227',true);
do $$ declare r jsonb; begin
 if jsonb_array_length(public.l225_statement())<>0 or public.l226_proof('00000000-0000-4000-8000-000000002001') is not null then raise exception 'cross-account proof or ledger leak';end if;
 r:=public.l226_create_save('00000000-0000-4000-8000-000000002100');
 if not (r->>'created')::boolean or (public.l225_status()#>>'{balances,money}')::numeric<>2000 then raise exception 'create new save %',r;end if;
 r:=public.l226_create_save('00000000-0000-4000-8000-000000002101');
 if (r->>'created')::boolean or (public.l225_status()#>>'{balances,money}')::numeric<>2000 then raise exception 'new save repeat';end if;
end $$;
reset role;
do $$ begin
 if exists(select 1 from crims_economy.l225_permits) then raise exception 'permit not consumed';end if;
end $$;
set constraints all immediate;
