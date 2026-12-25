-- Lote 224: livro-razão privado e atômico. Não altera saldos nem refaz a história.
-- O servidor calcula deltas em NUMERIC. A causa enviada pelo navegador é declaratória.
create table crims_economy.ledger224_batches (
 id bigint generated always as identity primary key,
 at timestamptz not null default clock_timestamp(),
 user_id uuid not null, slot smallint not null,
 action text not null check (action in ('opening','insert','update','delete')),
 previous_revision timestamptz, revision timestamptz,
 day integer, client_version text,
 before_state jsonb, after_state jsonb,
 flags text[] not null default '{}'
);
create index ledger224_batches_player_idx on crims_economy.ledger224_batches(user_id,slot,id desc);
create table crims_economy.ledger224_entries (
 id bigint generated always as identity primary key,
 batch_id bigint not null references crims_economy.ledger224_batches(id),
 at timestamptz not null,
 user_id uuid not null, slot smallint not null, day integer,
 account text not null check (account in ('money','bank','fii','cdb','loan','carry','ccoin')),
 currency text not null check (currency in ('BRL','CCOIN')),
 kind text not null check (kind in ('opening','income','expense','prize','transfer','debt_change','accrual','investment_settlement','adjustment','unattributed')),
 confidence text not null check(confidence in ('opening','client_reconciled','observed_delta')),
 source text not null check(length(source)<=80),
 group_id text, client_event_id text, client_at_ms bigint,
 samples integer not null default 1 check(samples>0),
 balance_before numeric not null, balance_after numeric not null,
 amount numeric generated always as (balance_after-balance_before) stored,
 check(balance_before<>balance_after)
);
create index ledger224_entries_player_idx on crims_economy.ledger224_entries(user_id,slot,id desc);
create index ledger224_entries_batch_idx on crims_economy.ledger224_entries(batch_id);
create unique index ledger224_entries_event_idx on crims_economy.ledger224_entries(user_id,slot,client_event_id) where client_event_id is not null;
alter table crims_economy.ledger224_batches enable row level security;
alter table crims_economy.ledger224_entries enable row level security;
revoke all on crims_economy.ledger224_batches,crims_economy.ledger224_entries from public,anon,authenticated;
revoke all on sequence crims_economy.ledger224_batches_id_seq,crims_economy.ledger224_entries_id_seq from public,anon,authenticated;
-- Somente o próprio extrato, somente leitura. Nenhuma tabela de auditoria geral é exposta.
grant select on crims_economy.ledger224_entries to authenticated;
create policy ledger224_own on crims_economy.ledger224_entries for select to authenticated using ((select auth.uid())=user_id);

create function crims_economy.l224_vector(d text,st jsonb,dy int,v text)
returns jsonb language sql immutable security invoker set search_path='' as $$
 select case when x->>'malformed'='true' then null else jsonb_build_object(
 'money',x->'money','bank',x->'bank','fii',x->'fii','cdb',x->'cdb',
 'loan',x->'debt','carry',x->'bank_carry','ccoin',x->'ccoin') end
 from (select crims_economy.financial_state(d,st,dy,v) x) q
$$;
revoke all on function crims_economy.l224_vector(text,jsonb,int,text) from public,anon,authenticated;

-- Uma linha por mutação reconciliada. As lacunas viram deltas observados, não falsos ganhos.
create function crims_economy.l224_write(
 u uuid, sl smallint, act text, prev timestamptz, rev timestamptz, dy int, ver text,
 b jsonb, a jsonb, j jsonb
) returns bigint language plpgsql security definer set search_path='' as $$
declare
 bid bigint; tm timestamptz:=clock_timestamp(); k text; ev jsonb; events jsonb:='[]'; f text[]:='{}';
 oldn numeric; newn numeric; cursor_n numeric; eb numeric; ea numeric; good boolean; valid_j boolean:=false;
 recs jsonb; src text; typ text; n integer; expected timestamptz; has_event boolean; ev_id text; actual_day int;
 good_accounts text[]:='{}';
 accounts constant text[]:=array['money','bank','fii','cdb','loan','carry','ccoin'];
begin
 -- NULL no INSERT/DELETE significa abertura/encerramento. Snapshot inválido não é confundido com saldo zero.
 if (act in ('update','delete') and b is null) or (act in ('update','insert','opening') and a is null) then
  f:=array_append(f,'invalid_financial_snapshot');
 end if;
 if act='update' and j is not null and jsonb_typeof(j)='object' then
  begin
   expected:=(j->>'base')::timestamptz;
   if expected is not null and expected=prev and jsonb_typeof(j->'events')='array' and octet_length(j::text)<=250000 then
    events:=j->'events';valid_j:=jsonb_array_length(events)<=512;
   end if;
  exception when others then valid_j:=false; end;
  if not valid_j then f:=array_append(f,'journal_revision_or_shape'); end if;
 end if;
 if valid_j then
  if coalesce(crims_economy.safe_num(j->>'dropped'),0)>0 then f:=array_append(f,'journal_overflow'); end if;
  if exists(select 1 from jsonb_array_elements(events) x where
    jsonb_typeof(x) is distinct from 'object'
    or not coalesce(x->>'account'=any(accounts),false)
    or not coalesce(x->>'id'~'^e[a-z0-9_]{5,78}$',false)
    or not coalesce(x->>'group'~'^e[a-z0-9_]{5,78}$',false)
    or not coalesce(x->>'source'~'^[A-Za-z_$][A-Za-z0-9_$]{0,78}$',false)
    or crims_economy.safe_num(x->>'before') is null or crims_economy.safe_num(x->>'after') is null
    or crims_economy.safe_num(x->>'before')=crims_economy.safe_num(x->>'after')
    or not coalesce(x->>'day'~'^[0-9]{1,9}$',false)
    or not coalesce(x->>'ts'~'^[0-9]{1,15}$',false)
    or not coalesce(x->>'count'~'^[1-9][0-9]{0,8}$',false))
   or exists(select 1 from jsonb_array_elements(events) x group by x->>'id' having count(*)>1)
   or exists(select 1 from jsonb_array_elements(events) x join crims_economy.ledger224_entries e
        on e.user_id=u and e.slot=sl and e.client_event_id=x->>'id') then
   valid_j:=false;f:=array_append(f,'invalid_or_replayed_event');
  end if;
 end if;
 -- A replay de um payload antigo por RPC privilegiada não gera registros duplicados quando nada mudou.
 if act='update' and b is not distinct from a and (not valid_j or jsonb_array_length(events)=0) then
  if j is null or not ('invalid_or_replayed_event'=any(f)) then return null; end if;
 end if;
 if act='update' and not valid_j then f:=array_append(f,'no_reconciled_detail'); end if;
 insert into crims_economy.ledger224_batches(at,user_id,slot,action,previous_revision,revision,day,client_version,before_state,after_state,flags)
 values(tm,u,sl,act,prev,rev,dy,ver,b,a,f) returning id into bid;
 if 'invalid_financial_snapshot'=any(f) then return bid; end if;

 foreach k in array accounts loop
  oldn:=case when act in ('opening','insert') then 0 else crims_economy.safe_num(b->>k) end;
  newn:=case when act='delete' then 0 else crims_economy.safe_num(a->>k) end;
  if oldn is null or newn is null then f:=array_append(f,'missing_balance:'||k);continue; end if;
  good:=valid_j;cursor_n:=oldn;has_event:=false;
  if good then
   for ev in select x from jsonb_array_elements(events) with ordinality as e(x,i) where x->>'account'=k order by i loop
    has_event:=true;eb:=crims_economy.safe_num(ev->>'before');ea:=crims_economy.safe_num(ev->>'after');
    if eb is distinct from cursor_n then good:=false;exit;end if;
    cursor_n:=ea;
   end loop;
   if cursor_n is distinct from newn then good:=false;end if;
   if not good then f:=array_append(f,'journal_gap:'||k);end if;
  end if;
  if good then
   good_accounts:=array_append(good_accounts,k);
  elsif oldn<>newn then
   insert into crims_economy.ledger224_entries(batch_id,at,user_id,slot,day,account,currency,kind,confidence,source,balance_before,balance_after)
   values(bid,tm,u,sl,dy,k,case when k='ccoin' then 'CCOIN' else 'BRL' end,
     case when act in ('opening','insert') then 'opening' else 'unattributed' end,
     case when act in ('opening','insert') then 'opening' else 'observed_delta' end,
     case when act in ('opening','insert') then 'saldo_abertura' when act='delete' then 'encerramento_save' else 'alteracao_observada' end,oldn,newn);
  end if;
 end loop;
 for ev in select x from jsonb_array_elements(events) with ordinality as e(x,i) where x->>'account'=any(good_accounts) order by i loop
    k:=ev->>'account';
    eb:=crims_economy.safe_num(ev->>'before');ea:=crims_economy.safe_num(ev->>'after');src:=ev->>'source';
    typ:=case when src~*'(prestig|reset|recovery|restore|admin|migration)' then 'adjustment'
         when src='settleCDB' then 'investment_settlement'
         when k='loan' then 'debt_change' when k='carry' then 'accrual'
         when ea<eb then 'expense'
         when src~*'(prize|reward|victory|claim|draw|premi|lotdraw|story|achiev|finish|payout)' then 'prize'
         else 'income' end;
    insert into crims_economy.ledger224_entries(batch_id,at,user_id,slot,day,account,currency,kind,confidence,source,group_id,client_event_id,client_at_ms,samples,balance_before,balance_after)
    values(bid,tm,u,sl,(ev->>'day')::int,k,case when k='ccoin' then 'CCOIN' else 'BRL' end,typ,'client_reconciled',src,ev->>'group',ev->>'id',(ev->>'ts')::bigint,(ev->>'count')::int,eb,ea);
   end loop;
 -- Identificação conservadora: exatamente dois lançamentos em contas BRL de ativo,
 -- do mesmo grupo, com valores opostos. Não confunde crédito líquido com transferência.
 update crims_economy.ledger224_entries e set kind='transfer'
 from (select group_id from crims_economy.ledger224_entries
       where batch_id=bid and group_id is not null and confidence='client_reconciled'
       group by group_id having count(*)=2 and count(distinct account)=2 and sum(amount)=0
        and bool_and(account in ('money','bank','fii','cdb'))
        and bool_and(source~*'(dep|withdraw|wd|cdbApply|cdbBreak|fiiApply|fiiRedeem|transfer|l214Move|bankMove)')) g
 where e.batch_id=bid and e.group_id=g.group_id;
 -- Um empréstimo tem dois lados: dívida e caixa, não renda.
 update crims_economy.ledger224_entries e set kind='debt_change'
 from (select group_id from crims_economy.ledger224_entries
       where batch_id=bid and group_id is not null and confidence='client_reconciled'
       group by group_id having count(*)=2 and count(distinct account)=2
        and bool_and(account in ('money','bank','loan')) and bool_or(account='loan')
        and sum(case when account='loan' then -amount else amount end)=0
        and bool_and(source~*'(loan|repay|quit|debt)')) g
 where e.batch_id=bid and e.group_id=g.group_id;
 if exists(select 1 from crims_economy.ledger224_entries
   where batch_id=bid and currency='BRL' and kind not in ('opening','transfer','debt_change','investment_settlement')
     and (amount>=1000000000000 or (amount>=1000000 and amount>=abs(balance_before)*.5))) then
   f:=array_append(f,'large_individual_brl_credit');
 end if;
 if exists(select 1 from crims_economy.ledger224_entries
   where batch_id=bid and currency='CCOIN' and kind<>'opening' and abs(amount)>1000) then
   f:=array_append(f,'large_individual_ccoin_change');
 end if;
 update crims_economy.ledger224_batches set flags=f where id=bid;
 return bid;
end $$;
revoke all on function crims_economy.l224_write(uuid,smallint,text,timestamptz,timestamptz,int,text,jsonb,jsonb,jsonb) from public,anon,authenticated;

create function crims_economy.l224_record()
returns trigger language plpgsql security definer set search_path='' as $$
declare b jsonb;a jsonb;j jsonb;u uuid;sl smallint;p timestamptz;r timestamptz;dy int;v text;
begin
 if tg_op<>'INSERT' then b:=crims_economy.l224_vector(old.data,old.stats,old.day,old.client_ver);p:=old.updated_at;end if;
 if tg_op<>'DELETE' then
  a:=crims_economy.l224_vector(new.data,new.stats,new.day,new.client_ver);
  begin j:=(new.data::jsonb)->'l224journal';exception when others then j:=null;end;
  u:=new.user_id;sl:=new.slot;r:=new.updated_at;dy:=new.day;v:=new.client_ver;
 else u:=old.user_id;sl:=old.slot;dy:=old.day;v:=old.client_ver;end if;
 perform crims_economy.l224_write(u,sl,lower(tg_op),p,r,dy,v,b,a,j);
 return null;
end $$;
revoke all on function crims_economy.l224_record() from public,anon,authenticated;

create view crims_economy.ledger224_daily with (security_invoker=true) as
select user_id,slot,at::date as calendar_day,currency,kind,confidence,account,count(*) as entries,sum(amount) as net
from crims_economy.ledger224_entries group by 1,2,3,4,5,6,7;
revoke all on crims_economy.ledger224_daily from public,anon,authenticated;
-- Resultado líquido por grupo de ação, separado por moeda; dívida entra com sinal inverso.
create view crims_economy.ledger224_groups with (security_invoker=true) as
select batch_id,user_id,slot,currency,group_id,min(at) as at,min(source) as source,confidence,
 count(*) as entries,sum(case when account='loan' then -amount else amount end) as net
from crims_economy.ledger224_entries group by 1,2,3,4,5,8;
revoke all on crims_economy.ledger224_groups from public,anon,authenticated;
create view crims_economy.ledger224_review with (security_invoker=true) as
select id,at,user_id,slot,action,client_version,flags
from crims_economy.ledger224_batches where cardinality(flags)>0;
revoke all on crims_economy.ledger224_review from public,anon,authenticated;

-- Read-only endpoint: RLS + owner predicate; decimal strings preserve large values.
create function public.l224_statement(p_slot smallint,p_before bigint default null,p_limit int default 40)
returns jsonb language sql stable security invoker set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',id::text,'at',at,'day',day,'account',account,'currency',currency,
 'kind',kind,'confidence',confidence,'source',source,'group',group_id,'samples',samples,
 'before',balance_before::text,'after',balance_after::text,'amount',amount::text) order by id desc),'[]'::jsonb)
 from (select * from crims_economy.ledger224_entries
  where user_id=(select auth.uid()) and slot=p_slot and (p_before is null or id<p_before)
  order by id desc limit greatest(1,least(coalesce(p_limit,40),100))) e
$$;
revoke all on function public.l224_statement(smallint,bigint,int) from public,anon,authenticated;
grant execute on function public.l224_statement(smallint,bigint,int) to authenticated;

-- L224_PRODUCTION_BOUNDARY: a partir daqui, instalar e abrir o livro com os saldos atuais.
-- Lock da criação do trigger + abertura no mesmo commit; o jogo não sofre UPDATE.
create trigger saves_l224_ledger after insert or update or delete on public.saves
 for each row execute function crims_economy.l224_record();
select crims_economy.l224_write(s.user_id,s.slot,'opening',null,s.updated_at,s.day,s.client_ver,null,
 crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver),null) from public.saves s;
