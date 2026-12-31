do $test$
declare u uuid; adm uuid; s public.saves%rowtype; n int; d jsonb; r jsonb; q numeric; old_money numeric; old_cc numeric;
begin
 select user_id into strict adm from public.adm;
 select z.user_id into strict u from public.saves z where z.user_id<>adm and z.slot=1 and crims_economy.l231_vector(z.data) is not null and crims_economy.l236_state(z.data::jsonb) is not null order by z.updated_at desc limit 1;
 perform set_config('request.jwt.claim.sub',adm::text,true);perform set_config('request.jwt.claim.role','authenticated',true);perform set_config('request.jwt.claims',jsonb_build_object('sub',adm,'role','authenticated')::text,true);
 execute 'set local role authenticated';
 perform public.admin_apply_change(u,'set','money',to_jsonb('6000000.25'::text),gen_random_uuid());
 execute 'reset role';perform set_config('request.jwt.claim.sub',u::text,true);perform set_config('request.jwt.claim.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
 execute 'set local role authenticated';
 select * into strict s from public.saves where user_id=u and slot=1;
 old_money:=(s.data::jsonb->>'money')::numeric;
 old_cc:=coalesce((s.data::jsonb#>>'{l82,ccu}')::numeric,(s.data::jsonb#>>'{l82,cc}')::numeric*1000000000000,0);
 d:=s.data::jsonb||jsonb_build_object('money',old_money+1245.75,'l223base',s.updated_at,'l214ver',247,'last',1700000000000,'l215s',1700000000000);
 d:=jsonb_set(d,'{l82}',coalesce(d->'l82','{}'::jsonb)||jsonb_build_object('ccu',(old_cc+10000000000000)::text,'cc',(old_cc+10000000000000)/1000000000000));
 update public.saves set client_ver='v247',data=d::text where user_id=u and slot=1;
 get diagnostics n=row_count;if n<>1 then raise exception 'direct credit/cc rejected';end if;
 select * into strict s from public.saves where user_id=u and slot=1;
 if (s.data::jsonb->>'money')::numeric<>old_money+1245.75 then raise exception 'cash lost';end if;
 if coalesce((s.data::jsonb#>>'{l82,ccu}')::numeric,(s.data::jsonb#>>'{l82,cc}')::numeric*1000000000000,0)<>old_cc+10000000000000 then raise exception 'cc lost';end if;
 -- Hospital-like BRL and CCoin debits.
 d:=s.data::jsonb||jsonb_build_object('money',old_money+1000.50,'l223base',s.updated_at,'l214ver',247,'last',1700000000001,'l215s',1700000000001,'hosp',0);
 d:=jsonb_set(d,'{l82}',coalesce(d->'l82','{}'::jsonb)||jsonb_build_object('ccu',(old_cc+5000000000000)::text,'cc',(old_cc+5000000000000)/1000000000000));
 update public.saves set client_ver='v247',data=d::text where user_id=u and slot=1;
 get diagnostics n=row_count;if n<>1 then raise exception 'hospital debit rejected';end if;
 select * into strict s from public.saves where user_id=u and slot=1;
 if (s.data::jsonb->>'money')::numeric<>old_money+1000.50 then raise exception 'debit lost';end if;
 -- Old-client strict, technical precision, and investment guards.
 update public.saves set client_ver='v246',data=(s.data::jsonb||jsonb_build_object('money',old_money+1001.50,'l223base',s.updated_at,'l214ver',246,'last',1700000000002,'l215s',1700000000002))::text where user_id=u and slot=1;
 get diagnostics n=row_count;if n<>0 then raise exception 'old guard failed';end if;
 update public.saves set client_ver='v247',data=(s.data::jsonb||jsonb_build_object('money',-1,'l223base',s.updated_at,'l214ver',247,'last',1700000000002,'l215s',1700000000002))::text where user_id=u and slot=1;
 get diagnostics n=row_count;if n<>0 then raise exception 'negative accepted';end if;
 update public.saves set client_ver='v247',data=(s.data::jsonb||jsonb_build_object('money',123.456,'l223base',s.updated_at,'l214ver',247,'last',1700000000002,'l215s',1700000000002))::text where user_id=u and slot=1;
 get diagnostics n=row_count;if n<>0 then raise exception 'precision accepted';end if;
 update public.saves set client_ver='v247',data=(s.data::jsonb||jsonb_build_object('fii',coalesce(s.data::jsonb->'fii','{}')||jsonb_build_object('principal',coalesce((s.data::jsonb#>>'{fii,principal}')::numeric,0)+1),'l223base',s.updated_at,'l214ver',247,'last',1700000000002,'l215s',1700000000002))::text where user_id=u and slot=1;
 get diagnostics n=row_count;if n<>0 then raise exception 'instrument forged';end if;
 update public.saves set client_ver='v247',data=s.data where user_id=adm and slot=1;
 get diagnostics n=row_count;if n<>0 then raise exception 'cross-owner update';end if;
 select * into strict s from public.saves where user_id=u and slot=1;
 r:=public.economy_transact(1::smallint,gen_random_uuid(),s.updated_at,'l243_bank_deposit',100,null);
 if r->>'coverage'<>'server_calculated' or (r#>>'{outcome,moved}')::numeric<>100 then raise exception 'official bank failed';end if;
 execute 'reset role';
end $test$;
