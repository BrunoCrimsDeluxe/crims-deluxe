-- Lote 238: reembolso único de R$ 79.000 para a conta de Gean Beck.
-- Idempotente. Falha se não houver exatamente um perfil com nick/nome ILIKE '%gean%'.
-- Crédito pelo permit/livro L232, motivo 'L238 reembolso'. Não aplicar pela automação.

do $$
declare
 n int;
 alvo uuid;
 nick text;
 s public.saves%rowtype;
 d jsonb;
 b jsonb;
 v jsonb;
 saved public.saves%rowtype;
 amt numeric:=79000;
 req uuid:='00000000-0000-4000-8000-000000000238';
 slot smallint;
begin
 select count(*) into n from public.profiles p
  where p.nick ilike '%gean%'
     or coalesce(to_jsonb(p)->>'nome','') ilike '%gean%'
     or coalesce(to_jsonb(p)->>'name','') ilike '%gean%';
 if n<>1 then
  raise exception 'L238 reembolso: esperado exatamente 1 perfil com gean, encontrado %', n;
 end if;
 select p.user_id, p.nick into alvo, nick from public.profiles p
  where p.nick ilike '%gean%'
     or coalesce(to_jsonb(p)->>'nome','') ilike '%gean%'
     or coalesce(to_jsonb(p)->>'name','') ilike '%gean%';

 if exists(select 1 from crims_economy.l238_refund where k='gean_beck_l238') then
  raise notice 'L238 reembolso já aplicado para %', nick;
  return;
 end if;

 select sl.slot into slot from public.saves sl where sl.user_id=alvo order by sl.slot limit 1;
 if slot is null then raise exception 'L238 reembolso: save não encontrado'; end if;

 perform pg_advisory_xact_lock(hashtextextended('l232:'||alvo::text,0));
 select * into s from public.saves where user_id=alvo and slot=slot for update;
 b:=crims_economy.l231_vector(s.data);
 if b is null then raise exception 'L238 reembolso: save inválido'; end if;
 d:=s.data::jsonb-'l224journal';
 d:=crims_economy.l232_cash(d,'money',amt);
 d:=jsonb_set(d,'{l238refund}','"L238 reembolso"'::jsonb,true);
 v:=crims_economy.l231_vector(d::text);
 if v is null then raise exception 'L238 reembolso: resultado inválido'; end if;

 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data)
  values(alvo,slot,txid_current(),s.updated_at,d);
 update public.saves set data=d::text, money=(v->>'money')::double precision, client_ver=coalesce(client_ver,'v238')
  where user_id=alvo and slot=slot and updated_at=s.updated_at
  returning * into saved;
 if saved.user_id is null or exists(select 1 from crims_economy.l232_permits where user_id=alvo and slot=slot and xid=txid_current()) then
  raise exception 'L238 reembolso: gate recusou o crédito';
 end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
  values(alvo,slot,req,'l238_refund',jsonb_build_object('reason','L238 reembolso','nick',nick),b,crims_economy.l231_vector(saved.data),
         jsonb_build_object('money',amt,'reason','L238 reembolso'),saved.updated_at);
 insert into crims_economy.l238_refund(k,user_id,amount,note) values('gean_beck_l238',alvo,amt,'L238 reembolso');
 raise notice 'L238 reembolso creditado: % · R$ %', nick, amt;
end $$;
