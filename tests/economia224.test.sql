-- Execute após instalar definições de economia224.sql, dentro de transação revertida.
-- Tabela temporária; nenhum save real é tocado.
create temp table l224_test (
 user_id uuid, slot smallint, data text, stats jsonb, day int, client_ver text, updated_at timestamptz
);
create trigger l224_test_audit after insert or update or delete on l224_test for each row execute function crims_economy.l224_record();
insert into l224_test values('00000000-0000-4000-8000-000000000224',1,
 '{"money":5000,"bank":1000,"fii":{"principal":0},"cdb":[],"loan":0,"l82":{"cc":2,"ccu":"2000000000000"}}','{}',3,'v224','2026-12-25T12:00:00Z');
update l224_test set updated_at='2026-12-25T12:01:00Z',data='{
 "money":5050,"bank":1100,"fii":{"principal":0},"cdb":[],"loan":0,"l82":{"cc":12,"ccu":"12000000000000"},
 "l224journal":{"base":"2026-12-25T12:00:00Z","dropped":0,"events":[
 {"id":"event_01","group":"egroup_01","account":"money","before":"5000","after":"4900","source":"transfer_dep","day":3,"ts":1798190000000,"count":1},
 {"id":"event_02","group":"egroup_01","account":"bank","before":"1000","after":"1100","source":"transfer_dep","day":3,"ts":1798190000000,"count":1},
 {"id":"event_03","group":"egroup_02","account":"money","before":"4900","after":"5100","source":"claimReward","day":3,"ts":1798190000001,"count":1},
 {"id":"event_04","group":"egroup_03","account":"money","before":"5100","after":"5050","source":"gym","day":3,"ts":1798190000002,"count":1},
 {"id":"event_05","group":"egroup_04","account":"ccoin","before":"2","after":"12","source":"l82Cv","day":3,"ts":1798190000003,"count":1}]}}';
do $$
declare u uuid:='00000000-0000-4000-8000-000000000224'; b bigint;
begin
 select max(id) into b from crims_economy.ledger224_batches where user_id=u;
 if (select count(*) from crims_economy.ledger224_entries where batch_id=b)<>5 then raise exception 'expected 5 discrete journal entries';end if;
 if (select count(*) from crims_economy.ledger224_entries where batch_id=b and kind='transfer')<>2 then raise exception 'transfer classification';end if;
 if (select sum(amount) from crims_economy.ledger224_entries where batch_id=b and kind='transfer')<>0 then raise exception 'transfer conservation';end if;
 if (select count(*) from crims_economy.ledger224_entries where batch_id=b and kind='prize' and amount=200)<>1 then raise exception 'prize missing';end if;
 if (select count(*) from crims_economy.ledger224_entries where batch_id=b and kind='expense' and amount=-50)<>1 then raise exception 'expense missing';end if;
 if (select count(*) from crims_economy.ledger224_entries where batch_id=b and currency='CCOIN' and amount=10)<>1 then raise exception 'CCoin missing';end if;
 if (select flags from crims_economy.ledger224_batches where id=b)<>'{}'::text[] then raise exception 'valid journal flagged';end if;
end $$;
-- Duplicação do ID de evento: somente o delta efetivo, marcado para revisão.
update l224_test set updated_at='2026-12-25T12:02:00Z',data='{
 "money":5100,"bank":1100,"fii":{"principal":0},"cdb":[],"loan":0,"l82":{"cc":12,"ccu":"12000000000000"},
 "l224journal":{"base":"2026-12-25T12:01:00Z","dropped":0,"events":[
 {"id":"event_03","group":"egroup_05","account":"money","before":"5050","after":"5100","source":"claimReward","day":3,"ts":1798190000004,"count":1}]}}';
do $$
declare b bigint;
begin
 select max(id) into b from crims_economy.ledger224_batches;
 if not exists(select 1 from crims_economy.ledger224_batches where id=b and 'invalid_or_replayed_event'=any(flags)) then raise exception 'replay not detected';end if;
 if not exists(select 1 from crims_economy.ledger224_entries where batch_id=b and kind='unattributed' and amount=50) then raise exception 'balance gap not preserved';end if;
end $$;
-- Variação sem diário, tal como um RPC legado: preservar delta do servidor sem inventar prêmio.
update l224_test set updated_at='2026-12-25T12:03:00Z', data='{"money":5100,"bank":1300,"fii":{"principal":0},"cdb":[],"loan":0,"l82":{"cc":12,"ccu":"12000000000000"}}';
do $$
begin
 if not exists(select 1 from crims_economy.ledger224_entries where account='bank' and kind='unattributed' and amount=200) then raise exception 'server delta missing';end if;
end $$;
-- Conferir que um rollback de save também reverte o lançamento.
savepoint rollback_check;
update l224_test set updated_at='2026-12-25T12:04:00Z',data='{"money":9999,"bank":1300,"fii":{"principal":0},"cdb":[],"loan":0,"l82":{"cc":12,"ccu":"12000000000000"}}';
rollback to rollback_check;
do $$ begin
 if exists(select 1 from crims_economy.ledger224_entries where balance_after=9999) then raise exception 'ledger not atomic';end if;
 if has_table_privilege('authenticated','crims_economy.ledger224_entries','INSERT') or has_table_privilege('authenticated','crims_economy.ledger224_entries','UPDATE') or has_table_privilege('anon','crims_economy.ledger224_entries','SELECT') then raise exception 'unsafe grants'; end if;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000224',true);
do $$ begin
 if jsonb_array_length(public.l224_statement(1::smallint,null,40))<>10 then raise exception 'own statement count'; end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000225',true);
do $$ begin
 if jsonb_array_length(public.l224_statement(1::smallint,null,40))<>0 then raise exception 'cross-account leak'; end if;
end $$;
reset role;
