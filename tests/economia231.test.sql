-- Run after installing schema in OBSERVE; rollback leaves production data untouched.
begin;
do $$
declare b jsonb; a jsonb; f jsonb;
begin
 b:=crims_economy.l231_vector('{"money":2000,"bank":100,"loan":0,"l82":{"cc":999999910091.01,"ccu":"999999910091010000000001"},"cdb":[],"fii":{"principal":0}}');
 if b is null or b->>'ccu'<>'999999910091010000000001' then raise exception 'fixed-point precision lost'; end if;
 a:=jsonb_set(b,'{ccu}',to_jsonb((b->>'ccu')::numeric+1));
 if crims_economy.l231_reason(b,a,false)<>'UNVERIFIED_CCOIN' then raise exception 'one-unit CCoin forgery accepted'; end if;
 a:=jsonb_set(b,'{money}','2000.01');
 if crims_economy.l231_reason(b,a,false)<>'UNVERIFIED_BRL' then raise exception 'BRL forgery accepted'; end if;
 a:=jsonb_set(jsonb_set(b,'{money}','1900'),'{bank}','200');
 if crims_economy.l231_reason(b,a,false) is not null then raise exception 'valid transfer rejected'; end if;
 a:=jsonb_set(b,'{money}','1999.99');
 if crims_economy.l231_reason(b,a,false) is not null then raise exception 'valid spending rejected'; end if;
 a:=jsonb_set(b,'{money}','1999.999');
 if crims_economy.l231_reason(b,a,false)<>'UNSAFE_BRL_PRECISION' then raise exception 'sub-cent change accepted'; end if;
 a:=jsonb_set(b,'{loan}','1');
 if crims_economy.l231_reason(b,a,false)<>'UNVERIFIED_LOAN' then raise exception 'forged loan accepted'; end if;
 a:=jsonb_set(b,'{l214BankCarry}','1');
 if crims_economy.l231_reason(b,a,false)<>'UNVERIFIED_INTEREST' then raise exception 'forged carry accepted'; end if;
 if crims_economy.l231_vector('{"money":"garbage","bank":0}') is not null then raise exception 'invalid money accepted'; end if;
 if crims_economy.l231_vector('{"money":1,"bank":0,"cdb":[{"principal":-1}]}') is not null then raise exception 'negative CDB accepted'; end if;
 if crims_economy.l231_vector('{"money":1,"bank":0,"l82":{"cc":2,"ccu":"1000000000000"}}') is not null then raise exception 'inconsistent CCoin mirror accepted'; end if;
 f:=crims_economy.l231_vector('{"money":2000,"bank":0}');
 if crims_economy.l231_reason(null,f,true) is not null then raise exception 'initial allocation blocked'; end if;
 if crims_economy.l231_reason(null,jsonb_set(f,'{money}','5011'),true)<>'UNVERIFIED_INITIAL_BALANCE' then raise exception 'forged initial allocation accepted'; end if;
 if has_function_privilege('anon','public.l231_admin_activity(integer,integer)','execute') or has_function_privilege('authenticated','public.l227_loteria(integer[],numeric)','execute') or has_table_privilege('authenticated','public.saves','delete') then raise exception 'permission leak'; end if;
end $$;
-- Exercise the actual trigger on an isolated table with the real row shape.
create temporary table l231_test (like public.saves including defaults);
create trigger l231_test_guard before insert or update on l231_test for each row execute function crims_economy.l231_gate();
update crims_economy.l231_config set mode='enforce' where id=1;
select set_config('request.jwt.claims','{"sub":"00000000-0000-4000-8000-000000000231","role":"authenticated","session_id":"00000000-0000-4000-8000-000000000232"}',true);
insert into l231_test(user_id,slot,data,day,lv,money,client_ver)
values('00000000-0000-4000-8000-000000000231',1,'{"money":2000,"bank":0}',1,1,2000,'v231');
update l231_test set data='{"money":9999999,"bank":0}',money=9999999;
do $$ begin
 if (select money from l231_test)<>2000 then raise exception 'actual forged save changed';end if;
 if not exists(select 1 from crims_economy.l231_rejections where user_id='00000000-0000-4000-8000-000000000231' and reason='UNVERIFIED_BRL') then raise exception 'rejection was not persisted';end if;
end $$;
update l231_test set data='{"money":1900,"bank":100}',money=1900;
do $$ begin if (select money from l231_test)<>1900 then raise exception 'valid transfer not saved';end if;end $$;
select public.l231_activity_ping('00000000-0000-4000-8000-000000000233','heartbeat');
select public.l231_activity_ping('00000000-0000-4000-8000-000000000233','leave');
do $$ begin
 if not exists(select 1 from crims_economy.l231_visits where user_id='00000000-0000-4000-8000-000000000231' and exit_kind='explicit') then raise exception 'exit not recorded';end if;
 begin perform public.l231_admin_activity(7,10);raise exception 'non-admin reached panel'; exception when insufficient_privilege then null;end;
end $$;
select 'PASS: exact CCoin, strict BRL, transfer, rejection audit, activity, permissions' as result;
rollback;
