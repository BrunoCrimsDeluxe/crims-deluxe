-- Lote 238: regras em dados sintéticos. Rodar SÓ numa cópia.
-- Sempre termina em exceção forçada / ROLLBACK. Sequências não voltam.
-- Pré-requisito: 01–04 aplicados na cópia.

begin;

do $$
declare
 u uuid:='00000000-0000-4000-8000-000000000238';
 d jsonb; rev timestamptz; x jsonb; money0 numeric; money1 numeric;
 n int;
begin
 if to_regprocedure('public.l238_transact(smallint,uuid,timestamptz,text,numeric,text)') is null then
  raise exception 'aplicar 01-04 do lote 238 antes deste teste';
 end if;
 if exists(select 1 from auth.users where id=u) then raise exception 'synthetic identity collision'; end if;
 if has_function_privilege('anon','public.l238_transact(smallint,uuid,timestamptz,text,numeric,text)','execute') then
  raise exception 'anon cannot execute l238_transact';
 end if;
 if has_function_privilege('authenticated','crims_economy.l238_apply(smallint,uuid,timestamptz,text,numeric,text)','execute') then
  raise exception 'authenticated cannot execute l238_apply';
 end if;

 insert into auth.users(id,aud,role,created_at,updated_at) values(u,'authenticated','authenticated',now(),now());
 d:='{"money":100000,"bank":0,"loan":0,"day":1,"lv":5,"cdb":[],"fii":{"principal":0,"earned":0},"l82":{"cc":0,"ccu":"0"},"last":123,"l215s":123,"l214ver":238,"l7":{"casa":{"cofre":3,"quarto":3,"gar":3,"lab":3}}}'::jsonb;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values(u,1,d::text,1,5,100000,'v238');

 perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
 perform set_config('request.jwt.claim.sub',u::text,true);
 perform set_config('request.jwt.claim.role','authenticated',true);

 if not exists(select 1 from crims_economy.l238_config where enabled) then
  raise exception 'ative 04_activate238.sql na cópia antes do teste de RPC';
 end if;

 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_tut',null,'wk');
 if (x#>>'{outcome,money}')::numeric<>500 then raise exception 'tutorial %',x->'outcome'; end if;
 select updated_at,(data::jsonb->>'money')::numeric into rev,money0 from public.saves where user_id=u and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_tut',null,'wk');
  raise exception 'tutorial repetido passou';
 exception when others then
  if sqlerrm='tutorial repetido passou' then raise; end if;
 end;

 x:=public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_ach',null,'casa');
 if (x#>>'{outcome,money}')::numeric<>200000 then raise exception 'casa completa %',x->'outcome'; end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;

 -- casa vazia não paga
 update public.saves set data=jsonb_set(data::jsonb,'{l7,casa}','{}'::jsonb)::text where user_id=u and slot=1;
 -- o update acima pode ser recusado pelo gate; o teste de casa vazia usa a função pura
 if crims_economy.l238_casa_ok('{"l7":{"casa":{}}}'::jsonb) then raise exception 'casa vazia aceita'; end if;
 if not crims_economy.l238_casa_ok('{"l7":{"casa":{"cofre":3,"quarto":3,"gar":3,"lab":3}}}'::jsonb) then raise exception 'casa completa recusada'; end if;

 select updated_at,(data::jsonb->>'money')::numeric into rev,money0 from public.saves where user_id=u and slot=1;
 x:=public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_pac_start',1000,null);
 select updated_at,(data::jsonb->>'money')::numeric into rev,money1 from public.saves where user_id=u and slot=1;
 if money1<>money0-1000 then raise exception 'paciencia debito % %',money0,money1; end if;
 x:=public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_pac_end',20,'1');
 if (x#>>'{outcome,money}')::numeric<>5000 then raise exception 'paciencia premio %',x->'outcome'; end if;

 select updated_at into rev from public.saves where user_id=u and slot=1;
 x:=public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_youth_scout',null,'scout');
 if (x#>>'{outcome,sale}')::numeric<>17500 then raise exception 'revenda jovem %',x->'outcome'; end if;
 select updated_at into rev from public.saves where user_id=u and slot=1;
 begin
  perform public.l238_transact(1::smallint,gen_random_uuid(),rev,'l238_youth_sell',null,x#>>'{outcome,id}');
  raise exception 'revenda imediata passou';
 exception when others then
  if sqlerrm='revenda imediata passou' then raise; end if;
 end;

 select count(*) into n from public.profiles where nick ilike '%gean%';
 -- reembolso real não roda aqui; só confere a função de teto e o gate ainda em 223+ até o arquivo 06
 if crims_economy.l238_upkeep_rate(1)<>0.10 then raise exception 'upkeep nv1'; end if;
 if crims_economy.l238_upkeep_rate(10)>0.25 then raise exception 'upkeep nv10'; end if;

 raise exception 'L238_TEST_ROLLBACK';
end $$;

rollback;
