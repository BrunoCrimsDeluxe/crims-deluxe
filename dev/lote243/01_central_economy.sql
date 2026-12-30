-- Lote 243: central econômica, vinculação de provas, banco pessoal, Blackjack privado.
-- No saldo, reset, estorno ou reclassificação destrutiva de histórico.
create table if not exists crims_economy.l243_proof (
 batch_id bigint primary key references crims_economy.ledger224_batches(id),
 reference text not null, source text not null,
 coverage text not null check(coverage in ('server_calculated','bounded_client_input','admin_verified')),
 linked_at timestamptz not null default clock_timestamp()
);
alter table crims_economy.l243_proof enable row level security;
revoke all on crims_economy.l243_proof from public,anon,authenticated;
create index if not exists l243_ledger_revision_idx on crims_economy.ledger224_batches(user_id,slot,revision);
create index if not exists l243_receipt_revision_idx on crims_economy.l232_receipts(user_id,slot,revision);
create table if not exists crims_economy.l243_bank_clock (
 user_id uuid not null, slot smallint not null, epoch timestamptz not null,
 accrued_at timestamptz not null, primary key(user_id,slot)
);
alter table crims_economy.l243_bank_clock enable row level security;
revoke all on crims_economy.l243_bank_clock from public,anon,authenticated;
create table if not exists crims_economy.l243_blackjack (
 user_id uuid not null, slot smallint not null, epoch timestamptz not null,
 hand_id uuid not null unique, bet numeric not null check(bet>0),
 player_cards int[] not null, dealer_cards int[] not null, doubled boolean not null default false,
 done boolean not null default false, payout numeric not null default 0,
 message text not null default '', updated_at timestamptz not null default clock_timestamp(),
 primary key(user_id,slot)
);
alter table crims_economy.l243_blackjack enable row level security;
revoke all on crims_economy.l243_blackjack from public,anon,authenticated;

-- All historical receipt vectors are compared in the same exact units as the actual ledger.
create or replace function crims_economy.l243_ledger_vec(v jsonb)
returns jsonb language sql immutable set search_path='' as $$
 select case when v is null then null else jsonb_build_object(
 'money',v->'money','bank',v->'bank','fii',v->'fii','cdb',v->'cdb','loan',v->'loan',
 'carry',(v->>'l214BankCarry')::numeric*0.01,'ccoin',(v->>'ccu')::numeric*0.000000000001) end
$$;
create or replace function crims_economy.l243_coverage(a text)
returns text language sql immutable set search_path='' as $$
 select case when a in ('l238_club_match','l238_pac_end','l240_league_prize','l240_cup_prize','l240_race_prize','l240_police','l240_sell','l240_office_day','l240_race_wage','l240_org_day','l238_ach','l238_tut','l238_guitar','l240_exam_pass','l240_office_new') then 'bounded_client_input' else 'server_calculated' end
$$;
create or replace function crims_economy.l243_tag_receipt()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into crims_economy.l243_proof(batch_id,reference,source,coverage)
 select b.id,new.request_id::text,new.action,crims_economy.l243_coverage(new.action)
 from crims_economy.ledger224_batches b
 where b.user_id=new.user_id and b.slot=new.slot and b.revision=new.revision
 and b.before_state=crims_economy.l243_ledger_vec(new.before_state)
 and b.after_state=crims_economy.l243_ledger_vec(new.after_state)
 on conflict(batch_id) do nothing;
 return null;
end $$;
create or replace function crims_economy.l243_tag_admin()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into crims_economy.l243_proof(batch_id,reference,source,coverage)
 select b.id,new.cmd_id::text,'admin:'||new.path,'admin_verified'
 from crims_economy.ledger224_batches b
 where b.user_id=new.target and b.slot=new.slot and b.revision=new.after_revision
 and (b.before_state=crims_economy.l243_ledger_vec(new.before_fin) or b.action in ('opening','insert'))
 and b.after_state=crims_economy.l243_ledger_vec(new.after_fin)
 on conflict(batch_id) do nothing;
 if new.path='loan' then
  insert into crims_economy.l243_bank_clock(user_id,slot,epoch,accrued_at)
  values(new.target,new.slot,crims_economy.l232_reset_at(new.target),clock_timestamp())
  on conflict(user_id,slot) do update set epoch=excluded.epoch,accrued_at=excluded.accrued_at;
 end if;
 return null;
end $$;
create trigger l243_receipt_proof after insert on crims_economy.l232_receipts for each row execute function crims_economy.l243_tag_receipt();
create trigger l243_admin_proof after insert on crims_economy.l242_admin_receipts for each row execute function crims_economy.l243_tag_admin();

-- Backfill only exact matches; monetary balances and historic ledger rows are immutable.
insert into crims_economy.l243_proof(batch_id,reference,source,coverage)
select distinct on (b.id) b.id,r.request_id::text,r.action,crims_economy.l243_coverage(r.action)
from crims_economy.ledger224_batches b join crims_economy.l232_receipts r
 on r.user_id=b.user_id and r.slot=b.slot and r.revision=b.revision
where b.before_state=crims_economy.l243_ledger_vec(r.before_state)
 and b.after_state=crims_economy.l243_ledger_vec(r.after_state)
order by b.id,r.at
on conflict(batch_id) do nothing;
insert into crims_economy.l243_proof(batch_id,reference,source,coverage)
select distinct on (b.id) b.id,r.cmd_id::text,'admin:'||r.path,'admin_verified'
from crims_economy.ledger224_batches b join crims_economy.l242_admin_receipts r
 on r.target=b.user_id and r.slot=b.slot and r.after_revision=b.revision
where (b.before_state=crims_economy.l243_ledger_vec(r.before_fin) or b.action in ('opening','insert'))
 and b.after_state=crims_economy.l243_ledger_vec(r.after_fin)
order by b.id,r.created_at
on conflict(batch_id) do nothing;

-- L242 writes and confirms every administrative order directly. The old BEFORE
-- trigger must never replay historical queued orders after the financial gate.
create or replace function public.saves_l53_admin()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 return new;
end $$;

-- Exact BRL changes: do not silently truncate legacy balances.
create or replace function crims_economy.l243_cash(d jsonb,k text,delta numeric)
returns jsonb language plpgsql immutable set search_path='' as $$
declare x numeric; n numeric;
begin
 if k not in ('money','bank','loan') then raise exception 'CD3_L232_ACCOUNT';end if;
 if delta=0 then return d;end if;
 x:=crims_economy.safe_num(coalesce(d->>k,'0'));
 if x is null or x<0 then raise exception 'CD3_L232_INVALID_SAVE';end if;
 n:=x+delta;
 if n<0 then raise exception 'CD3_L232_FUNDS';end if;
 perform crims_economy.l232_amount(n,0,90071992547409.91);
 if round(n::double precision::numeric,2)<>n then raise exception 'CD3_L232_PRECISION';end if;
 return jsonb_set(d,array[k],to_jsonb(n),true);
end $$;

-- Interest starts when the debt enters this server subsystem, never retroactively.
-- A game-day is 20 minutes of server time, existing 0.8%, capped at twice
-- the normal credit limit (grandfather principal above the cap).
create or replace function crims_economy.l243_accrue(p_user uuid,p_slot smallint,p_epoch timestamptz,p_now timestamptz,p_data jsonb,p_lv integer)
returns jsonb language plpgsql set search_path='' as $$
declare c crims_economy.l243_bank_clock%rowtype; d numeric; cap numeric; n int; dx numeric:=0; result jsonb:=p_data; cursor_at timestamptz;
begin
 d:=coalesce(crims_economy.safe_num(p_data->>'loan'),0);
 select * into c from crims_economy.l243_bank_clock where user_id=p_user and slot=p_slot for update;
 if not found or c.epoch is distinct from p_epoch or d=0 then
  insert into crims_economy.l243_bank_clock(user_id,slot,epoch,accrued_at) values(p_user,p_slot,p_epoch,p_now)
  on conflict(user_id,slot) do update set epoch=excluded.epoch,accrued_at=excluded.accrued_at;
  return jsonb_build_object('data',p_data,'interest',0,'periods',0);
 end if;
 -- Limit iterations, not interest: any remainder is retained until the next call.
 n:=greatest(0,least(10000,floor(extract(epoch from (p_now-c.accrued_at))/1200)::numeric))::int;
 if n=0 then return jsonb_build_object('data',p_data,'interest',0,'periods',0);end if;
 cap:=greatest(d,p_lv::numeric*40000);
 for i in 1..n loop
  exit when d+dx>=cap;
  dx:=least(cap-d,dx+round((d+dx)*0.008,2));
 end loop;
 if dx>0 then result:=crims_economy.l243_cash(p_data,'loan',dx);end if;
 cursor_at:=c.accrued_at+make_interval(secs=>n*1200);
 update crims_economy.l243_bank_clock set accrued_at=cursor_at where user_id=p_user and slot=p_slot;
 return jsonb_build_object('data',result,'interest',dx,'periods',n);
end $$;

create or replace function crims_economy.l243_bj_total(cards int[])
returns integer language plpgsql immutable set search_path='' as $$
declare v int; total int:=0; aces int:=0;
begin
 foreach v in array cards loop total:=total+case when v=1 then 11 else least(v,10) end;if v=1 then aces:=aces+1;end if;end loop;
 while total>21 and aces>0 loop total:=total-10;aces:=aces-1;end loop;
 return total;
end $$;

create or replace function crims_economy.l243_bj_view(h crims_economy.l243_blackjack)
returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('id',h.hand_id::text,'l243',true,'b',h.bet,'p',to_jsonb(h.player_cards),
 'd',case when h.done then to_jsonb(h.dealer_cards) else jsonb_build_array(h.dealer_cards[1],1) end,
 'done',case when h.done then 1 else 0 end,'dbl',case when h.doubled then 1 else 0 end,'m',h.message,'sd',1)
$$;
create or replace function crims_economy.l243_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); e timestamptz; s public.saves%rowtype; saved public.saves%rowtype;
 r crims_economy.l232_receipts%rowtype; h crims_economy.l243_blackjack%rowtype;
 b jsonb; d jsonb; a jsonb; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);
 result jsonb:='{}'; delta numeric; base numeric; interest numeric:=0; cap numeric; debt numeric; cashpay numeric; bankpay numeric;
 from_key text; to_key text; lv integer; hand_live boolean; st boolean:=false; is_natural boolean;
 multiplier numeric:=0; pt int; dt int; w boolean; pct numeric; changed jsonb; removed jsonb; affected integer;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>128 then raise exception 'CD3_L232_REQUEST';end if;
 if not exists(select 1 from crims_economy.l231_config where id=1 and mode='enforce') or not exists(select 1 from crims_economy.l232_config where id=1 and enabled) then raise exception 'CD3_L232_STRICT_REQUIRED';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into r from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if r.slot<>p_slot or r.action<>p_action or r.args is distinct from args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',r.revision,'outcome',r.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 b:=crims_economy.l231_vector(s.data);
 if b is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 d:=s.data::jsonb-'l224journal'-'l224local';e:=crims_economy.l232_reset_at(u);
 lv:=greatest(1,coalesce((select p.lv from crims_economy.l236_progress p where p.user_id=u and p.slot=p_slot),s.lv));
 if p_action in ('l243_bank_deposit','l243_bank_withdraw') then
  from_key:=case when p_action='l243_bank_deposit' then 'money' else 'bank' end;
  to_key:=case when from_key='money' then 'bank' else 'money' end;
  base:=(b->>from_key)::numeric;
  if p_item='half' then delta:=trunc(base/2,2);elsif p_amount=0 then delta:=base;else delta:=crims_economy.l232_amount(p_amount,0.01,90071992547409.91);end if;
  if delta<=0 or delta>base then raise exception 'CD3_L232_FUNDS';end if;
  d:=crims_economy.l243_cash(d,from_key,-delta);d:=crims_economy.l243_cash(d,to_key,delta);
  result:=jsonb_build_object('moved',delta::text,'from',from_key,'to',to_key);
 elsif p_action in ('l243_bank_loan','l243_bank_repay','l243_bank_interest') then
  a:=crims_economy.l243_accrue(u,p_slot,e,n,d,lv);d:=a->'data';interest:=(a->>'interest')::numeric;
  debt:=coalesce(crims_economy.safe_num(d->>'loan'),0);
  if p_action='l243_bank_loan' then
   cap:=lv::numeric*20000;delta:=10000;
   if debt+delta>cap then raise exception 'CD3_L232_LIMIT';end if;
   d:=crims_economy.l243_cash(d,'loan',delta);d:=crims_economy.l243_cash(d,'money',delta);
   result:=jsonb_build_object('borrowed',delta::text,'interest',interest::text,'limit',cap::text);
  elsif p_action='l243_bank_repay' then
   delta:=least(debt,(b->>'money')::numeric+(b->>'bank')::numeric);
   if p_amount is not null and p_amount>0 then delta:=least(delta,crims_economy.l232_amount(p_amount,0.01,90071992547409.91));end if;
   if delta<=0 then raise exception 'CD3_L232_FUNDS';end if;
   cashpay:=least(delta,(b->>'money')::numeric);bankpay:=delta-cashpay;
   d:=crims_economy.l243_cash(d,'money',-cashpay);d:=crims_economy.l243_cash(d,'bank',-bankpay);d:=crims_economy.l243_cash(d,'loan',-delta);
   result:=jsonb_build_object('repaid',delta::text,'wallet',cashpay::text,'bank',bankpay::text,'interest',interest::text);
  else result:=jsonb_build_object('interest',interest::text,'periods',a->'periods');end if;
 elsif p_action='l243_day_trade' then
  delta:=crims_economy.l232_amount(p_amount,1000,20000);
  if delta not in (1000,5000,20000) then raise exception 'CD3_L232_AMOUNT';end if;
  if exists(select 1 from crims_economy.l232_receipts x where x.user_id=u and x.action=p_action and x.at>n-interval '3 seconds') then raise exception 'CD3_L232_COOLDOWN';end if;
  d:=crims_economy.l243_cash(d,'money',-delta);
  w:=crims_economy.l232_random(100)<47;pct:=(40+crims_economy.l232_random(71))*0.01;
  if w then base:=round(delta*(1+pct),2);d:=crims_economy.l243_cash(d,'money',base);else base:=0;end if;
  result:=jsonb_build_object('win',w,'stake',delta::text,'payout',base::text,'net',(base-delta)::text);
  d:=jsonb_set(d,'{dt}',to_jsonb(case when w then 'Lucro confirmado pelo servidor: R$ '||(base-delta)::text else 'Prejuízo confirmado: R$ '||delta::text end),true);
 elsif p_action in ('l243_bj_start','l243_bj_hit','l243_bj_stand','l243_bj_double') then
  select * into h from crims_economy.l243_blackjack where user_id=u and slot=p_slot for update;
  hand_live:=found and h.epoch=e and not h.done;
  if p_action='l243_bj_start' then
   if hand_live then raise exception 'CD3_L243_HAND_OPEN';end if;
   if exists(select 1 from crims_economy.l232_receipts x where x.user_id=u and x.action='l243_bj_start' and x.at>n-interval '3 seconds') then raise exception 'CD3_L232_COOLDOWN';end if;
   delta:=crims_economy.l232_amount(p_amount,100,100000);
   d:=crims_economy.l243_cash(d,'money',-delta);
   h.user_id:=u;h.slot:=p_slot;h.epoch:=e;h.hand_id:=gen_random_uuid();h.bet:=delta;
   h.player_cards:=array[1+crims_economy.l232_random(13),1+crims_economy.l232_random(13)];
   h.dealer_cards:=array[1+crims_economy.l232_random(13),1+crims_economy.l232_random(13)];
   h.doubled:=false;h.done:=false;h.payout:=0;h.message:='';
   st:=crims_economy.l243_bj_total(h.player_cards)=21 or crims_economy.l243_bj_total(h.dealer_cards)=21;
  else
   if not hand_live or p_item is distinct from h.hand_id::text then raise exception 'CD3_L243_HAND_CLOSED';end if;
   if p_action='l243_bj_double' then
    if cardinality(h.player_cards)<>2 or h.doubled then raise exception 'CD3_L243_HAND_CLOSED';end if;
    d:=crims_economy.l243_cash(d,'money',-h.bet);h.bet:=h.bet*2;h.doubled:=true;
   end if;
   if p_action in ('l243_bj_hit','l243_bj_double') then h.player_cards:=array_append(h.player_cards,1+crims_economy.l232_random(13));end if;
   st:=p_action in ('l243_bj_stand','l243_bj_double') or crims_economy.l243_bj_total(h.player_cards)>=21;
  end if;
  if st then
   pt:=crims_economy.l243_bj_total(h.player_cards);is_natural:=pt=21 and cardinality(h.player_cards)=2 and not h.doubled;
   if pt<=21 then
    while crims_economy.l243_bj_total(h.dealer_cards)<17 and cardinality(h.dealer_cards)<25 loop
     h.dealer_cards:=array_append(h.dealer_cards,1+crims_economy.l232_random(13));
    end loop;
    dt:=crims_economy.l243_bj_total(h.dealer_cards);
    if dt=21 and cardinality(h.dealer_cards)=2 then multiplier:=case when is_natural then 1 else 0 end;
    elsif is_natural then multiplier:=2.5;
    elsif dt>21 or pt>dt then multiplier:=2;
    elsif pt=dt then multiplier:=1;end if;
   end if;
   h.done:=true;h.payout:=round(h.bet*multiplier,2);
   if h.payout>0 then d:=crims_economy.l243_cash(d,'money',h.payout);end if;
   h.message:=case when multiplier>1 then 'Você ganhou R$ '||(h.payout-h.bet)::text||'.' when multiplier=1 then 'Empate: aposta devolvida.' else 'Você perdeu R$ '||h.bet::text||'.' end;
   -- Statistics are display-only; payment never depends on client statistics.
   if multiplier>1 and jsonb_typeof(d->'st')='object' then
    d:=jsonb_set(d,'{st,bj}',to_jsonb(coalesce(crims_economy.safe_num(d#>>'{st,bj}'),0)+1),true);
   end if;
  end if;
  h.updated_at:=n;
  insert into crims_economy.l243_blackjack values(h.user_id,h.slot,h.epoch,h.hand_id,h.bet,h.player_cards,h.dealer_cards,h.doubled,h.done,h.payout,h.message,h.updated_at)
  on conflict(user_id,slot) do update set epoch=excluded.epoch,hand_id=excluded.hand_id,bet=excluded.bet,player_cards=excluded.player_cards,dealer_cards=excluded.dealer_cards,doubled=excluded.doubled,done=excluded.done,payout=excluded.payout,message=excluded.message,updated_at=excluded.updated_at;
  a:=crims_economy.l243_bj_view(h);d:=jsonb_set(d,'{bj}',a,true);
  result:=jsonb_build_object('hand',a,'payout',h.payout::text,'done',h.done);
 else raise exception 'CD3_L232_ACTION';end if;
 -- Exact one-transaction permit for the canonical save. Never grant a free-form permit.
 d:=d||jsonb_build_object('l214ver',243);
 a:=crims_economy.l231_vector(d::text);
 if a is null then raise exception 'CD3_L232_INVALID_RESULT';end if;
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data) values(u,p_slot,txid_current(),s.updated_at,d);
 update public.saves set data=d::text,money=(a->>'money')::double precision,client_ver='v243' where user_id=u and slot=p_slot and updated_at=s.updated_at returning * into saved;
 get diagnostics affected=row_count;
 if affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=u and slot=p_slot and xid=txid_current()) or crims_economy.l231_vector(saved.data) is distinct from a then raise exception 'CD3_L232_GUARD';end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
 values(u,p_slot,p_request,p_action,args,b,crims_economy.l231_vector(saved.data),result,saved.updated_at);
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into changed from jsonb_each(saved.data::jsonb) x(k,value) where value is distinct from s.data::jsonb->k and k not in('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into removed from jsonb_object_keys(s.data::jsonb) x(k) where not(saved.data::jsonb?k) and k not in('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',saved.updated_at,'outcome',result,'patch',changed,'removed',removed,'data',saved.data,'request',p_request,'coverage','server_calculated');
end $$;

-- Common entrance; each private handler keeps its existing ownership, limits and locks.
create or replace function public.economy_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_action like 'l243\_%' escape '\' then result:=crims_economy.l243_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l241\_%' escape '\' then result:=crims_economy.l241_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l240\_%' escape '\' then result:=crims_economy.l240_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l239\_%' escape '\' then result:=crims_economy.l239_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l238\_%' escape '\' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l233\_%' escape '\' then result:=crims_economy.l233_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action in ('cdb_open','cdb_close','cdb_claim','fii_open','fii_close','fii_claim','roulette','lot_buy','lot_claim','league_claim','stock_buy','stock_sell') then result:=crims_economy.l232_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 else raise exception 'CD3_L232_ACTION';end if;
 return result||jsonb_build_object('request',p_request,'coverage',crims_economy.l243_coverage(p_action));
end $$;
create or replace function public.economy_receipt(p_slot smallint,p_request uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); s public.saves%rowtype; r crims_economy.l232_receipts%rowtype;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null then raise exception 'CD3_L232_REQUEST';end if;
 select * into r from crims_economy.l232_receipts where user_id=u and slot=p_slot and request_id=p_request;
 if not found then return jsonb_build_object('found',false);end if;
 select * into s from public.saves where user_id=u and slot=p_slot;
 return jsonb_build_object('found',true,'request',p_request,'action',r.action,'receipt_revision',r.revision,
 'revision',s.updated_at,'outcome',r.outcome,'coverage',crims_economy.l243_coverage(r.action),'data',s.data);
end $$;
create or replace function public.economy_statement(p_slot smallint,p_before bigint default null,p_limit integer default 40)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',e.id::text,'at',e.at,'day',e.day,'account',e.account,'currency',e.currency,
 'kind',case when p.source in ('l243_bank_deposit','l243_bank_withdraw') then 'transfer' when p.source in ('l243_bank_loan','l243_bank_repay','l243_bank_interest') then 'debt_change' else e.kind end,'confidence',e.confidence,'source',coalesce(p.source,e.source),'group',e.group_id,'samples',e.samples,
 'before',e.balance_before::text,'after',e.balance_after::text,'amount',e.amount::text,'proof',p.coverage,'reference',p.reference) order by e.id desc)
 from (select * from crims_economy.ledger224_entries where user_id=auth.uid() and slot=p_slot and (p_before is null or id<p_before) order by id desc limit greatest(1,least(coalesce(p_limit,40),100))) e
 left join crims_economy.l243_proof p on p.batch_id=e.batch_id),'[]'::jsonb);
end $$;
create or replace function crims_economy.l243_reconcile(p_user uuid,p_slot smallint)
returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('slot',s.slot,'revision',s.updated_at,'last_ledger',b.revision,
 'in_sync',coalesce(crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver)=b.after_state,false),
 'official',crims_economy.l224_vector(s.data,s.stats,s.day,s.client_ver),
 'proven_batches',(select count(*) from crims_economy.l243_proof p join crims_economy.ledger224_batches x on x.id=p.batch_id where x.user_id=s.user_id and x.slot=s.slot and p.coverage in ('server_calculated','admin_verified')),
 'partial_batches',(select count(*) from crims_economy.l243_proof p join crims_economy.ledger224_batches x on x.id=p.batch_id where x.user_id=s.user_id and x.slot=s.slot and p.coverage='bounded_client_input'),
 'unlinked_batches',(select count(*) from crims_economy.ledger224_batches x left join crims_economy.l243_proof p on p.batch_id=x.id where x.user_id=s.user_id and x.slot=s.slot and x.action='update' and p.batch_id is null),
 'rejections',(select count(*) from crims_economy.l231_rejections x where x.user_id=s.user_id and x.slot=s.slot))
 from public.saves s left join lateral(select x.after_state,x.revision from crims_economy.ledger224_batches x where x.user_id=s.user_id and x.slot=s.slot and x.after_state is not null order by x.id desc limit 1)b on true
 where s.user_id=p_user and s.slot=p_slot
$$;
create or replace function public.economy_status(p_slot smallint)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u uuid:=auth.uid(); q jsonb; h crims_economy.l243_blackjack%rowtype; c crims_economy.l243_bank_clock%rowtype;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_REQUEST';end if;
 q:=coalesce(crims_economy.l243_reconcile(u,p_slot),jsonb_build_object('no_save',true));
 select * into h from crims_economy.l243_blackjack where user_id=u and slot=p_slot and epoch=crims_economy.l232_reset_at(u);
 select * into c from crims_economy.l243_bank_clock where user_id=u and slot=p_slot and epoch=crims_economy.l232_reset_at(u);
 return q||jsonb_build_object('server_time',now(),'strict',(select mode='enforce' from crims_economy.l231_config where id=1),
 'blackjack',case when h.hand_id is not null then crims_economy.l243_bj_view(h) else null end,
 'bank_clock',c.accrued_at,'interest_rate',0.008,'interest_period_seconds',1200);
end $$;
create or replace function public.admin_economy_audit(p_limit integer default 40)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.is_adm() then raise exception 'CD3_ADMIN_FORBIDDEN' using errcode='42501';end if;
 return jsonb_build_object('accounts',coalesce((select jsonb_agg(jsonb_build_object('nick',coalesce(p.nick,'Jogador '||left(s.user_id::text,6)),'account',s.user_id,'reconciliation',crims_economy.l243_reconcile(s.user_id,s.slot)) order by p.nick,s.slot) from public.saves s left join public.profiles p on p.user_id=s.user_id),'[]'::jsonb),
 'recent',coalesce((select jsonb_agg(jsonb_build_object('nick',coalesce(p.nick,'Jogador '||left(x.user_id::text,6)),'action',x.action,'coverage',crims_economy.l243_coverage(x.action),'at',x.at,'reference',x.request_id::text,'slot',x.slot,'before',x.before_state,'after',x.after_state) order by x.at desc)
 from (select * from crims_economy.l232_receipts order by at desc limit greatest(1,least(coalesce(p_limit,40),100))) x left join public.profiles p on p.user_id=x.user_id),'[]'::jsonb),
 'admin_recent',coalesce((select jsonb_agg(jsonb_build_object('nick',coalesce(p.nick,'Jogador '||left(x.target::text,6)),'path',x.path,'op',x.op,'reference',x.cmd_id::text,'at',x.created_at,'before',x.before_value#>>'{}','after',x.after_value#>>'{}') order by x.created_at desc)
 from (select * from crims_economy.l242_admin_receipts order by created_at desc limit greatest(1,least(coalesce(p_limit,40),100))) x left join public.profiles p on p.user_id=x.target),'[]'::jsonb));
end $$;

-- Only authenticated API entry points get execute. Private functions never do.
revoke all on function crims_economy.l243_ledger_vec(jsonb),crims_economy.l243_coverage(text),crims_economy.l243_tag_receipt(),crims_economy.l243_tag_admin(),crims_economy.l243_cash(jsonb,text,numeric),crims_economy.l243_accrue(uuid,smallint,timestamptz,timestamptz,jsonb,integer),crims_economy.l243_bj_total(integer[]),crims_economy.l243_bj_view(crims_economy.l243_blackjack),crims_economy.l243_apply(smallint,uuid,timestamptz,text,numeric,text),crims_economy.l243_reconcile(uuid,smallint) from public,anon,authenticated;
revoke all on function public.economy_transact(smallint,uuid,timestamptz,text,numeric,text),public.economy_receipt(smallint,uuid),public.economy_statement(smallint,bigint,integer),public.economy_status(smallint),public.admin_economy_audit(integer) from public,anon,authenticated;
grant execute on function public.economy_transact(smallint,uuid,timestamptz,text,numeric,text),public.economy_receipt(smallint,uuid),public.economy_statement(smallint,bigint,integer),public.economy_status(smallint),public.admin_economy_audit(integer) to authenticated;

-- Prevent ordinary clients from forgiving their own debt without paying.
CREATE OR REPLACE FUNCTION crims_economy.l231_reason(b jsonb, a jsonb, is_new boolean)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
declare k text; av numeric; bv numeric; neta numeric:=0; netb numeric:=0;
begin
 if a is null then return 'INVALID_ACCOUNT'; end if;
 if is_new then
  if (a->>'money')::numeric<=5010 and
    (a->>'bank')::numeric=0 and (a->>'fii')::numeric=0 and (a->>'cdb')::numeric=0 and
    (a->>'loan')::numeric=0 and (a->>'l214BankCarry')::numeric=0 and (a->>'ccu')::numeric=0 then return null; end if;
  return 'UNVERIFIED_INITIAL_BALANCE';
 end if;
 if b is null then return 'LEGACY_REVIEW_REQUIRED'; end if;
 if (a->>'ccu')::numeric>(b->>'ccu')::numeric then return 'UNVERIFIED_CCOIN'; end if;
 if (a->>'loan')::numeric>(b->>'loan')::numeric then return 'UNVERIFIED_LOAN'; end if;
 if (a->>'l214BankCarry')::numeric>(b->>'l214BankCarry')::numeric then return 'UNVERIFIED_INTEREST'; end if;
 foreach k in array array['money','bank','fii','cdb'] loop
  av:=(a->>k)::numeric; bv:=(b->>k)::numeric;
  -- Grandfather historical precision; any *changed* balance must be within the exact
  -- JS cent range and cannot create sub-cent money. A legacy balance is never rounded in place.
  if av<>bv and (av>90071992547409.91 or av<>trunc(av,2)) then return 'UNSAFE_BRL_PRECISION'; end if;
  neta:=neta+av; netb:=netb+bv;
 end loop;
 neta:=neta+(a->>'l214BankCarry')::numeric*0.01; netb:=netb+(b->>'l214BankCarry')::numeric*0.01;
 if neta>netb then return 'UNVERIFIED_BRL'; end if;
 -- A debt reduction requires an equal or larger asset debit; arbitrary debt forgiveness can only come from an authorized server operation.
 if (a->>'loan')::numeric < (b->>'loan')::numeric and netb-neta < (b->>'loan')::numeric-(a->>'loan')::numeric then return 'UNVERIFIED_DEBT_REDUCTION';end if;
 return null;
end $function$;
