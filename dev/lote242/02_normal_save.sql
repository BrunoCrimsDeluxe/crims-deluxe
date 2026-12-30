-- Executar dentro de transação com o schema de teste; finalizar com ROLLBACK.
do $test$
declare a uuid;t uuid; no_save uuid; s public.saves%rowtype; r jsonb; v jsonb; stamp bigint; cnt integer;
begin
 select user_id into strict a from public.adm;
 select user_id into strict t from public.saves where user_id<>a and data::jsonb?'bank' order by updated_at desc limit 1;
 select id into no_save from auth.users u where not exists(select 1 from public.saves z where z.user_id=u.id) and u.deleted_at is null limit 1;
 perform set_config('request.jwt.claim.sub',a::text,true);perform set_config('request.jwt.claim.role','authenticated',true);perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 execute 'set local role authenticated';
 r:=public.admin_apply_change(t,'set','money',to_jsonb('1000000000000.25'::text),gen_random_uuid());
 r:=public.admin_apply_change(t,'set','l82.cc',to_jsonb('1234567890123456789012345.123456789012'::text),gen_random_uuid());
 if no_save is not null then
   r:=public.admin_apply_change(no_save,'set','money',to_jsonb('123456.78'::text),gen_random_uuid());
   if not exists(select 1 from public.saves where user_id=no_save and slot=1 and money=123456.78) then raise exception 'new account seed failed';end if;
 end if;
 perform set_config('request.jwt.claim.sub',t::text,true);perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 select * into strict s from public.saves where user_id=t and slot=1;
 stamp:=floor(extract(epoch from clock_timestamp())*1000)::bigint;
 v:=s.data::jsonb||jsonb_build_object('last',stamp,'l215s',stamp,'l214ver',242,'l223base',s.updated_at,'l224journal',jsonb_build_object('base',s.updated_at,'events','[]'::jsonb,'dropped',0));
 v:=jsonb_set(v,'{l82,cc}',to_jsonb('1.2345678901234568e+24'::numeric));
 -- Save as a normal player after JS Number mirror conversion.
 update public.saves set data=v::text,client_ver='v242' where user_id=t and slot=1 returning * into s;
 get diagnostics cnt=row_count;
 if cnt<>1 or s.data::jsonb#>>'{l82,ccu}'<>'1234567890123456789012345123456789012' then execute 'reset role'; raise exception 'normal save rejected: rows %, reason %, progress %, vector %',cnt,(select reason from crims_economy.l231_rejections where user_id=t order by id desc limit 1),(select reason from crims_economy.l236_rejections where user_id=t order by id desc limit 1),crims_economy.l231_vector(v::text);end if;
 v:=s.data::jsonb||jsonb_build_object('last',stamp+1,'l215s',stamp+1,'l223base',s.updated_at,'money',1000000000001.25);
 update public.saves set data=v::text,client_ver='v242' where user_id=t and slot=1;
 get diagnostics cnt=row_count;
 if cnt<>0 then raise exception 'non-admin credit was not blocked';end if;
 execute 'reset role';
 perform set_config('crims.l242test2',jsonb_build_object('save_after_admin',true,'unverified_gain_blocked',true,'new_account_seed',no_save is not null)::text,true);
end $test$;
select current_setting('crims.l242test2',true)::jsonb as tests;
