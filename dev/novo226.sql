
-- Novos saves: somente o servidor, uma abertura por identidade. Nenhuma entrada arbitrária.
create function crims_economy.l226_create_save(p_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); sl smallint:=1; tm timestamptz:=clock_timestamp(); d jsonb; b jsonb; a jsonb; st jsonb; result jsonb;
begin
 if u is null or p_request is null then raise exception 'L226: autenticação obrigatória.' using errcode='42501';end if;
 if not (select enabled from crims_economy.l225_config where id) then raise exception 'L226: modo não ativado.';end if;
 if not exists(select 1 from auth.users where id=u and email_confirmed_at is not null and not is_anonymous) then raise exception 'L226: confirme a conta primeiro.' using errcode='42501';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 if exists(select 1 from public.saves where user_id=u) or exists(select 1 from crims_economy.l225_runtime where user_id=u) then
   return jsonb_build_object('verified',true,'created',false,'message','Save já existente; nenhum saldo foi creditado.');
 end if;
 d:=crims_economy.l226_starter(1,tm);d:=jsonb_set(d,'{l214ver}','226'::jsonb,true);
 a:=crims_economy.l225_vector(d,1);b:=crims_economy.l225_vector(jsonb_set(d,'{money}','0'::jsonb),1);
 st:=jsonb_build_object('nw',crims_economy.l225_net(a),'nwx',true,'pres',0,'res',0);
 result:=jsonb_build_object('verified',true,'created',true,'request_id',p_request,'message','Save inicial criado pelo servidor.');
 insert into crims_economy.l225_receipts values(u,sl,p_request,tm,'new_save','{}',1,b,a,result,jsonb_build_object('after',crims_economy.l226_evidence(d)));
 perform crims_economy.l225_entries_add(u,sl,p_request,tm,1,'abertura_nova_conta','reset',b,a);
 insert into crims_economy.l225_runtime(user_id,slot,day,day_start,opening_net,opening_vector,last_action) values(u,sl,1,tm,crims_economy.l225_net(a),b,tm);
 insert into crims_economy.l225_permits values(txid_current(),pg_backend_pid(),u,sl,d,1,1,(a->>'money')::double precision,st,'v226','INSERT');
 insert into public.saves(user_id,slot,data,day,lv,money,stats,client_ver) values(u,sl,d::text,1,1,(a->>'money')::double precision,st,'v226');
 if exists(select 1 from crims_economy.l225_permits where tx=txid_current() and pid=pg_backend_pid() and user_id=u and slot=sl) then raise exception 'L226: permissão não consumida.';end if;
 return result;
end $$;
-- Nenhuma função auxiliar ou dados da banca acessíveis diretamente aos jogadores.
do $$
declare f record;
begin
 for f in select p.oid::regprocedure as name from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='crims_economy' and p.proname like 'l226_%' loop
  execute format('revoke all on function %s from public,anon,authenticated',f.name);
 end loop;
end $$;
grant execute on function crims_economy.l226_create_save(uuid) to authenticated;
create function public.l226_create_save(p_request uuid) returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l226_create_save(p_request)$$;
revoke all on function public.l226_create_save(uuid) from public,anon,authenticated;
grant execute on function public.l226_create_save(uuid) to authenticated;

-- Comprovante individual com acesso estritamente vinculado ao dono.
create function crims_economy.l226_proof(p_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare r crims_economy.l225_receipts%rowtype;
begin
 if auth.uid() is null then return null;end if;
 select * into r from crims_economy.l225_receipts where user_id=auth.uid() and slot=1 and request_id=p_request;
 if not found then return null;end if;
 return jsonb_build_object('request_id',r.request_id,'at',r.at,'action',r.action,'args',r.args,'day',r.day,
  'before',crims_economy.l225_numbers_as_text(r.before_state),'after',crims_economy.l225_numbers_as_text(r.after_state),
  'assets',r.evidence,'result',r.result,'origin','server_calculated');
end $$;
revoke all on function crims_economy.l226_proof(uuid) from public,anon,authenticated;
grant execute on function crims_economy.l226_proof(uuid) to authenticated;
create function public.l226_proof(p_request uuid) returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l226_proof(p_request)$$;
revoke all on function public.l226_proof(uuid) from public,anon,authenticated;
grant execute on function public.l226_proof(uuid) to authenticated;
