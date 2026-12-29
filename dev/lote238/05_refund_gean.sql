-- Lote 238: reembolso único de R$ 79.000 para Gean Beck, slot 1, como delta sobre o saldo atual.
-- Idempotente. Falha se não houver exatamente um perfil com nick/nome ILIKE '%gean%'.
-- Roda no SQL Editor como dono do banco: marca JWT da conta e consome o permit no gate L231.
-- Motivo: 'L238 reembolso'. Não aplicar pela automação.

do $$
declare
 v_n int;
 v_alvo uuid;
 v_nick text;
 v_save public.saves%rowtype;
 v_data jsonb;
 v_before jsonb;
 v_vec jsonb;
 v_saved public.saves%rowtype;
 v_amt numeric:=79000;
 v_req uuid:='00000000-0000-4000-8000-000000000238';
 v_slot smallint:=1;
 v_money numeric;
begin
 select count(*) into v_n from public.profiles p
  where p.nick ilike '%gean%'
     or coalesce(to_jsonb(p)->>'nome','') ilike '%gean%'
     or coalesce(to_jsonb(p)->>'name','') ilike '%gean%';
 if v_n<>1 then
  raise exception 'L238 reembolso: esperado exatamente 1 perfil com gean, encontrado %', v_n;
 end if;
 select p.user_id, p.nick into v_alvo, v_nick from public.profiles p
  where p.nick ilike '%gean%'
     or coalesce(to_jsonb(p)->>'nome','') ilike '%gean%'
     or coalesce(to_jsonb(p)->>'name','') ilike '%gean%';

 if exists(select 1 from crims_economy.l238_refund where k='gean_beck_l238') then
  raise notice 'L238 reembolso já aplicado para %', v_nick;
  return;
 end if;

 -- JWT da própria conta para o gate L231 consumir o permit. Sem isto o dono do banco
 -- passa direto e o permit fica, e o script acusava recusa falsa.
 perform set_config('request.jwt.claim.sub', v_alvo::text, true);
 perform set_config('request.jwt.claim.role', 'authenticated', true);
 perform set_config('request.jwt.claims', json_build_object('sub', v_alvo, 'role', 'authenticated')::text, true);

 perform pg_advisory_xact_lock(hashtextextended('l232:'||v_alvo::text,0));
 select * into v_save from public.saves where user_id=v_alvo and slot=v_slot for update;
 if v_save.user_id is null then raise exception 'L238 reembolso: save do slot 1 não encontrado'; end if;
 v_before:=crims_economy.l231_vector(v_save.data);
 if v_before is null then raise exception 'L238 reembolso: save inválido'; end if;
 v_data:=v_save.data::jsonb-'l224journal';
 v_data:=crims_economy.l232_cash(v_data,'money',v_amt);
 v_data:=jsonb_set(v_data,'{l238refund}','"L238 reembolso"'::jsonb,true);
 v_vec:=crims_economy.l231_vector(v_data::text);
 if v_vec is null then raise exception 'L238 reembolso: resultado inválido'; end if;

 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data)
  values(v_alvo,v_slot,txid_current(),v_save.updated_at,v_data);
 update public.saves set data=v_data::text, money=(v_vec->>'money')::double precision, client_ver=coalesce(client_ver,'v238')
  where user_id=v_alvo and slot=v_slot and updated_at=v_save.updated_at
  returning * into v_saved;
 if v_saved.user_id is null or exists(select 1 from crims_economy.l232_permits where user_id=v_alvo and slot=v_slot and xid=txid_current()) then
  raise exception 'L238 reembolso: gate recusou o crédito';
 end if;
 v_money:=(v_saved.data::jsonb->>'money')::numeric;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
  values(v_alvo,v_slot,v_req,'l238_refund',jsonb_build_object('reason','L238 reembolso','nick',v_nick),v_before,crims_economy.l231_vector(v_saved.data),
         jsonb_build_object('money',v_amt,'reason','L238 reembolso','balance',v_money),v_saved.updated_at);
 insert into crims_economy.l238_refund(k,user_id,amount,note) values('gean_beck_l238',v_alvo,v_amt,'L238 reembolso');
 raise notice 'L238 reembolso creditado: % · R$ % · saldo %', v_nick, v_amt, v_money;
end $$;
