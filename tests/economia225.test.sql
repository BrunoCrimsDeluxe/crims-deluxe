-- Run in a transaction which MUST be rolled back. Synthetic account only; no real save is edited.
insert into auth.users(id,aud,role,email,created_at,updated_at)
values('00000000-0000-4000-8000-000000000225','authenticated','authenticated','l225-synthetic-test@example.invalid',now(),now());
insert into public.saves(user_id,slot,day,lv,money,client_ver,stats,data)
values('00000000-0000-4000-8000-000000000225',1,20,1,20000,'v224','{"nw":150000}',
'{"money":20000,"bank":100000,"fii":{"principal":30000,"earned":0,"lastPaidDay":20,"lock":20},"cdb":[],"loan":0,"l82":{"cc":2,"ccu":"2000000000000"},"en":100,"hp":100,"day":20,"lv":1,"jail":0,"hosp":0,"th":100,"hu":100}');
-- ACTIVATION_PLACEHOLDER (runner substitutes dev/ativar225.sql)
do $$ begin
 if crims_economy.l225_tax(100000,1000)<>16 then raise exception 'tax bracket';end if;
 if crims_economy.l225_tax(10000000,0)<>0 then raise exception 'capital tax';end if;
 -- Even owner/legacy SECURITY DEFINER path cannot produce a credit.
 begin
  update public.saves set money=9999999,data=jsonb_set(data::jsonb,'{money}','9999999')::text where user_id='00000000-0000-4000-8000-000000000225';
  raise exception 'direct write was accepted';
 exception when insufficient_privilege then null;end;
 begin
  delete from public.saves where user_id='00000000-0000-4000-8000-000000000225';
  raise exception 'direct deletion accepted';
 exception when insufficient_privilege then null;end;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000225',true);
do $$ declare r jsonb; b jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000001001','deposit','{"amount":"10000"}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>10000 or (r#>>'{balances,bank}')::numeric<>110000 then raise exception 'deposit wrong %',r;end if;
 b:=public.l225_action('00000000-0000-4000-8000-000000001001','deposit','{"amount":"10000"}');
 if b<>r then raise exception 'replay altered receipt';end if;
 begin
  perform public.l225_action('00000000-0000-4000-8000-000000001001','deposit','{"amount":"20000"}');
  raise exception 'changed replay accepted';
 exception when others then if sqlerrm not like '%identificador já utilizado%' then raise;end if;end;
 begin
  perform public.l225_action('00000000-0000-4000-8000-000000001002','work','{"gain":15000000}');
  raise exception 'fake prize accepted';
 exception when others then if sqlerrm not like '%parâmetros não autorizados%' then raise;end if;end;
 if jsonb_array_length(public.l225_statement())<>2 then raise exception 'exactly two transfer entries expected';end if;
end $$;
reset role;
update crims_economy.l225_runtime set last_action=clock_timestamp()-interval '2 seconds' where user_id='00000000-0000-4000-8000-000000000225';
set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000001003','work','{}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>10150 then raise exception 'work reward wrong %',r;end if;
 if (public.l225_status()->>'energy')::numeric<>90 then raise exception 'work energy';end if;
end $$;
reset role;
update crims_economy.l225_runtime set last_action=clock_timestamp()-interval '2 seconds' where user_id='00000000-0000-4000-8000-000000000225';
set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000001004','sleep','{}');
 if not (r->>'ok')::boolean or (r#>>'{balances,money}')::numeric<>9150 or (r->>'day')::int<>20 then raise exception 'sleep cost/day wrong %',r;end if;
 if (public.l225_status()->>'energy')::numeric<>100 then raise exception 'sleep energy';end if;
end $$;
reset role;
update crims_economy.l225_runtime set last_action=clock_timestamp()-interval '2 seconds' where user_id='00000000-0000-4000-8000-000000000225';
set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000001005','cdb_apply','{"amount":"10000","term":"3"}');
 if not (r->>'ok')::boolean or (r#>>'{balances,cdb}')::numeric<>10000 then raise exception 'CDB application wrong %',r;end if;
end $$;
reset role;
-- Only the synthetic private runtime clock is moved, never the browser.
update crims_economy.l225_runtime set day_start=clock_timestamp()-interval '3601 seconds',last_action=clock_timestamp()-interval '2 seconds' where user_id='00000000-0000-4000-8000-000000000225';
set local role authenticated;
do $$ declare r jsonb; begin
 r:=public.l225_action('00000000-0000-4000-8000-000000001006','sync','{}');
 if (r->>'day')::int<>23 or (r#>>'{balances,cdb}')::numeric<>0 then raise exception 'server clock or maturity incorrect %',r;end if;
 if (select sum((x->>'amount')::numeric) from jsonb_array_elements(public.l225_statement()) x where x->>'source'='fii_base_diaria')<>180 then raise exception 'FII yield wrong';end if;
 if (select sum((x->>'amount')::numeric) from jsonb_array_elements(public.l225_statement()) x where x->>'source'='cdb_juros')<>24 then raise exception 'CDB interest wrong';end if;
 if (select sum((x->>'amount')::numeric) from jsonb_array_elements(public.l225_statement()) x where x->>'source'='cdb_principal')<>0 then raise exception 'CDB principal conservation';end if;
 if (r#>>'{balances,ccoin}')::numeric<>2 then raise exception 'CCoin modified';end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000226',true);
do $$ begin
 if jsonb_array_length(public.l225_statement())<>0 then raise exception 'cross-account leak';end if;
 if coalesce((public.l225_status()->>'has_save')::boolean,true) then raise exception 'cross-account status';end if;
end $$;
reset role;
do $$ begin
 if exists(select 1 from crims_economy.l225_permits) then raise exception 'unconsumed permit';end if;
 if has_table_privilege('authenticated','public.saves','UPDATE') or has_table_privilege('authenticated','public.saves','INSERT') or has_table_privilege('authenticated','public.saves','DELETE') or has_table_privilege('authenticated','crims_economy.l225_permits','INSERT') or has_table_privilege('authenticated','crims_economy.l225_entries','INSERT') then raise exception 'unsafe privileges';end if;
end $$;
set constraints all immediate;
