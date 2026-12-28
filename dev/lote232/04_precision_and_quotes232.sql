create or replace function crims_economy.l232_cc(d jsonb,units_delta numeric)
returns jsonb language plpgsql immutable set search_path='' as $$
declare n numeric; g jsonb;
begin
 if units_delta=0 then return d;end if;
 n:=(crims_economy.l231_vector(d::text)->>'ccu')::numeric+units_delta;
 if n is null or n<0 or n<>trunc(n) or length(trunc(n)::text)>160 then raise exception 'CD3_L232_CCOIN';end if;
 g:=coalesce(d->'l82','{}'::jsonb);
 if jsonb_typeof(g)<>'object' then g:='{}';end if;
 g:=g||jsonb_build_object('ccu',trunc(n)::text,'cc',n*0.000000000001);
 return jsonb_set(d,'{l82}',g,true);
end $$;
-- Financial writes occur only inside one transaction with a one-time exact save permit.
-- No input contains a reward amount, outcome, date, interest rate, or target user.
create or replace function crims_economy.l232_fii_pay(u uuid,sl smallint,d jsonb,n timestamptz)
returns jsonb language plpgsql set search_path='' as $$
declare t record; elapsed integer; gain numeric:=0; total numeric; save_principal numeric; f jsonb;
begin
 select coalesce(sum(principal),0) into total from crims_economy.l232_fii
  where user_id=u and slot=sl and principal>0 and started_at>crims_economy.l232_reset_at(u);
 save_principal:=coalesce(crims_economy.safe_num(d#>>'{fii,principal}'),0);
 if total>save_principal then raise exception 'CD3_L232_FII_REVIEW';end if;
 for t in select * from crims_economy.l232_fii where user_id=u and slot=sl and principal>0
  and started_at>crims_economy.l232_reset_at(u) order by started_at,id for update loop
  elapsed:=crims_economy.l232_periods(t.started_at,n);
  if elapsed>t.paid_periods then
   gain:=gain+round(t.principal*0.002,2)*(elapsed-t.paid_periods);
   update crims_economy.l232_fii set paid_periods=elapsed where id=t.id;
  end if;
 end loop;
 if gain>0 then
  d:=crims_economy.l232_cash(d,'bank',gain);
  f:=coalesce(d->'fii','{}'::jsonb);
  f:=f||jsonb_build_object('earned',coalesce(crims_economy.safe_num(f->>'earned'),0)+gain);
  d:=jsonb_set(d,'{fii}',f,true);
 end if;
 return jsonb_build_object('data',d,'income',gain);
end $$;
create or replace function crims_economy.l232_cdb_pay(u uuid,sl smallint,d jsonb,n timestamptz,item text)
returns jsonb language plpgsql set search_path='' as $$
declare t record; q jsonb; pay_value numeric; sum_pay numeric:=0; sum_gain numeric:=0; hits integer:=0; apps jsonb:=coalesce(d->'cdb','[]'::jsonb);
begin
 -- Only a privately recorded deposit may earn interest. A historical deposit may
 -- return its existing principal through an explicit early-redemption request.
 for q in select value from jsonb_array_elements(apps) loop
  if item is not null and q->>'id'<>item then continue;end if;
  select * into t from crims_economy.l232_cdb where id::text=q->>'id' and user_id=u and slot=sl
   and redeemed_at is null and started_at>crims_economy.l232_reset_at(u) for update;
  if found then
   if t.principal<>(q->>'principal')::numeric then raise exception 'CD3_L232_CDB_REVIEW';end if;
   if item is null and t.due_at>n then continue;end if;
   pay_value:=case when n>=t.due_at then round(t.principal*power(1+t.rate,t.term),2) else t.principal end;
   update crims_economy.l232_cdb set redeemed_at=n,payout=pay_value where id=t.id;
  else
   if item is null then continue;end if;
   -- An ID belonging to any server contract cannot be treated as legacy.
   if exists(select 1 from crims_economy.l232_cdb x where x.id::text=q->>'id') then raise exception 'CD3_L232_CDB_REVIEW';end if;
   pay_value:=crims_economy.l232_amount((q->>'principal')::numeric,0.01,90071992547409.91);
  end if;
  sum_pay:=sum_pay+pay_value;sum_gain:=sum_gain+pay_value-(q->>'principal')::numeric;hits:=hits+1;
  apps:=(select coalesce(jsonb_agg(value),'[]'::jsonb) from jsonb_array_elements(apps) where value->>'id' is distinct from q->>'id');
 end loop;
 if item is not null and hits<>1 then raise exception 'CD3_L232_CDB_NOT_FOUND';end if;
 if hits>0 then d:=crims_economy.l232_cash(d,'bank',sum_pay);d:=jsonb_set(d,'{cdb}',apps,true);end if;
 return jsonb_build_object('data',d,'payout',sum_pay,'income',sum_gain,'count',hits);
end $$;

create or replace function crims_economy.l232_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); s public.saves%rowtype; saved public.saves%rowtype;
 b jsonb; d jsonb; f jsonb; v jsonb; outcome jsonb:='{}'; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);
 receipt crims_economy.l232_receipts%rowtype; a numeric; rate numeric; term int; contract_uuid uuid; total numeric; verified numeric; legacy numeric;
 remaining numeric; take numeric; t record; row_count_saved integer; rid bigint; rnum integer; prize bigint; ccoins numeric:=0; brl numeric:=0;
 wins integer:=0; near_wins integer:=0; cnt integer:=0; res jsonb:='[]'; color text; fee numeric; trade_qty int; asset_key text; price_limit numeric; quote jsonb; old_units numeric; cutoff timestamptz; changed jsonb; removed jsonb;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>128 then raise exception 'CD3_L232_REQUEST' using errcode='22023';end if;
 if not exists(select 1 from crims_economy.l232_config where id=1 and enabled) then raise exception 'CD3_L232_MAINTENANCE';end if;
 if not exists(select 1 from crims_economy.l231_config where id=1 and mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED';end if;
 -- Per-account serialization prevents races across slots, including lottery and market.
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into receipt from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if receipt.slot<>p_slot or receipt.action<>p_action or receipt.args<>args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',receipt.revision,'outcome',receipt.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 b:=crims_economy.l231_vector(s.data);
 if b is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 d:=s.data::jsonb-'l224journal';
 -- Bounded server-owned new positions; legacy holdings are not repriced or deleted.
 if p_action='cdb_open' then
  a:=crims_economy.l232_amount(p_amount,100,100000000);
  if p_item is null or p_item !~ '^(3|7|14|30|60)$' then raise exception 'CD3_L232_TERM';end if;
  term:=p_item::int;rate:=crims_economy.l232_rate(term);
  select coalesce(sum(principal),0),count(*) into total,cnt from crims_economy.l232_cdb where user_id=u and slot=p_slot and redeemed_at is null and started_at>crims_economy.l232_reset_at(u);
  if total+a>100000000 or cnt>=25 then raise exception 'CD3_L232_LIMIT';end if;
  d:=crims_economy.l232_cash(d,'bank',-a);contract_uuid:=gen_random_uuid();
  insert into crims_economy.l232_cdb(id,user_id,slot,principal,term,rate,started_at,due_at) values(contract_uuid,u,p_slot,a,term,rate,n,n+make_interval(secs=>term*1200));
  v:=jsonb_build_object('id',contract_uuid::text,'principal',a,'days',term,'rate',rate,'createdDay',s.day,'maturityDay',s.day+term,'serverDue',n+make_interval(secs=>term*1200),'l232',true);
  d:=jsonb_set(d,'{cdb}',coalesce(d->'cdb','[]'::jsonb)||jsonb_build_array(v),true);
  outcome:=jsonb_build_object('contract',v,'principal',a);
 elsif p_action in ('cdb_claim','cdb_close') then
  if p_action='cdb_close' and (p_item is null or p_item='') then raise exception 'CD3_L232_REQUEST';end if;
  v:=crims_economy.l232_cdb_pay(u,p_slot,d,n,case when p_action='cdb_close' then p_item else null end);
  d:=v->'data';outcome:=v-'data';
 elsif p_action in ('fii_open','fii_close','fii_claim') then
  -- Accrue full server-time periods before changing principal; historic principal earns nothing until verified.
  v:=crims_economy.l232_fii_pay(u,p_slot,d,n);d:=v->'data';outcome:=v-'data';
  f:=coalesce(d->'fii','{}'::jsonb);if jsonb_typeof(f)<>'object' then f:='{}';end if;
  total:=coalesce(crims_economy.safe_num(f->>'principal'),0);
  select coalesce(sum(principal),0),count(*) into verified,cnt from crims_economy.l232_fii where user_id=u and slot=p_slot and principal>0 and started_at>crims_economy.l232_reset_at(u);
  legacy:=total-verified;if legacy<0 then raise exception 'CD3_L232_FII_REVIEW';end if;
  if p_action='fii_open' then
   a:=crims_economy.l232_amount(p_amount,100,100000000);
   if verified+a>100000000 or cnt>=50 then raise exception 'CD3_L232_LIMIT';end if;
   d:=crims_economy.l232_cash(d,'money',-a);
   insert into crims_economy.l232_fii(id,user_id,slot,principal,started_at) values(gen_random_uuid(),u,p_slot,a,n);
   f:=f||jsonb_build_object('principal',total+a,'lock',s.day+3);
   d:=jsonb_set(d,'{fii}',f,true);outcome:=outcome||jsonb_build_object('principal',a);
  elsif p_action='fii_close' then
   a:=crims_economy.l232_amount(p_amount,0.01,90071992547409.91);
   if a>trunc(total,2) then raise exception 'CD3_L232_FUNDS';end if;
   -- Existing capital may be reclaimed without inventing historical yield. New lots are locked for 3 real game-day periods.
   remaining:=greatest(0,a-trunc(legacy,2));
   for t in select * from crims_economy.l232_fii where user_id=u and slot=p_slot and principal>0
    and started_at>crims_economy.l232_reset_at(u) and started_at+interval '60 minutes'<=n order by started_at,id for update loop
    exit when remaining<=0;take:=least(remaining,t.principal);
    update crims_economy.l232_fii set principal=principal-take where id=t.id;remaining:=remaining-take;
   end loop;
   if remaining>0 then raise exception 'CD3_L232_FII_LOCK';end if;
   d:=crims_economy.l232_cash(d,'bank',a);f:=f||jsonb_build_object('principal',total-a);
   d:=jsonb_set(d,'{fii}',f,true);outcome:=outcome||jsonb_build_object('principal',a);
  end if;
 elsif p_action='roulette' then
  a:=crims_economy.l232_amount(p_amount,100,1000000000);
  if p_item not in('r','b','z') or p_item is null then raise exception 'CD3_L232_COLOR';end if;
  if exists(select 1 from crims_economy.l232_receipts where user_id=u and action='roulette' and at>n-interval '3 seconds') then raise exception 'CD3_L232_COOLDOWN';end if;
  d:=crims_economy.l232_cash(d,'money',-a);
  rnum:=crims_economy.l232_random(37);
  color:=case when rnum=0 then 'z' when rnum=any(array[1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]) then 'r' else 'b' end;
  brl:=case when color=p_item then a*(case when color='z' then 36 else 2 end) else 0 end;
  d:=crims_economy.l232_cash(d,'money',brl);outcome:=jsonb_build_object('number',rnum,'color',color,'bet',a,'payout',brl,'net',brl-a);
  d:=jsonb_set(d,'{cm}',to_jsonb(format('🎡 Roleta: %s (%s) — %s R$ %s',rnum,case color when 'r' then 'vermelho' when 'b' then 'preto' else 'verde' end,case when brl>0 then 'ganhou' else 'perdeu' end,abs(brl-a))),true);
 elsif p_action='lot_buy' then
  rid:=crims_economy.l232_round_id(n);
  insert into crims_economy.l232_lot_round(round_id,prize_cc) values(rid,200000+1000*crims_economy.l232_random(801)) on conflict do nothing;
  if (select count(*) from crims_economy.l232_lot_ticket where user_id=u and round_id=rid)>=10 then raise exception 'CD3_L232_TICKET_LIMIT';end if;
  if p_item='r' then
   loop rnum:=1+crims_economy.l232_random(2000);exit when not exists(select 1 from crims_economy.l232_lot_ticket where user_id=u and round_id=rid and number=rnum);end loop;
  elsif p_item ~ '^[0-9]{1,4}$' then rnum:=p_item::int;
  else raise exception 'CD3_L232_NUMBER';end if;
  if rnum not between 1 and 2000 or exists(select 1 from crims_economy.l232_lot_ticket where user_id=u and round_id=rid and number=rnum) then raise exception 'CD3_L232_NUMBER';end if;
  d:=crims_economy.l232_cash(d,'money',-5000);
  insert into crims_economy.l232_lot_ticket(user_id,slot,round_id,number,bought_at) values(u,p_slot,rid,rnum,n);
  outcome:=jsonb_build_object('round',rid,'number',rnum,'paid',5000);
 elsif p_action='lot_claim' then
  rid:=crims_economy.l232_round_id(n);
  for t in select distinct round_id from crims_economy.l232_lot_ticket where user_id=u and slot=p_slot and claimed_at is null and round_id<rid and bought_at>crims_economy.l232_reset_at(u) order by round_id limit 50 loop
   select result,prize_cc into rnum,prize from crims_economy.l232_lot_round where round_id=t.round_id for update;
   if rnum is null then rnum:=1+crims_economy.l232_random(2000);update crims_economy.l232_lot_round set result=rnum,drawn_at=n where round_id=t.round_id;end if;
   select count(*) filter(where number=rnum),count(*) filter(where abs(number-rnum) between 1 and 10),count(*) into wins,near_wins,cnt
    from crims_economy.l232_lot_ticket where user_id=u and slot=p_slot and round_id=t.round_id and claimed_at is null and bought_at>crims_economy.l232_reset_at(u);
   ccoins:=ccoins+wins*prize; brl:=brl+near_wins*10000;
   update crims_economy.l232_lot_ticket set claimed_at=n where user_id=u and slot=p_slot and round_id=t.round_id and claimed_at is null and bought_at>crims_economy.l232_reset_at(u);
   res:=res||jsonb_build_array(jsonb_build_object('round',t.round_id,'result',rnum,'tickets',cnt,'ccoin',wins*prize,'money',near_wins*10000));
  end loop;
  d:=crims_economy.l232_cash(d,'money',brl);d:=crims_economy.l232_cc(d,ccoins*1000000000000);
  outcome:=jsonb_build_object('money',brl,'ccoin',ccoins::text,'draws',res);
 elsif p_action='league_claim' then
  select greatest(league_since,crims_economy.l232_reset_at(u)) into cutoff from crims_economy.l232_config where id=1;
  for t in select p.* from public.liga_premio p where p.user_id=u and not p.visto and p.at>=cutoff and p.valor between 0 and 500000
    and not exists(select 1 from crims_economy.l232_league_claim c where c.prize_id=p.id) order by p.id limit 100 for update of p loop
   insert into crims_economy.l232_league_claim(prize_id,user_id,slot,amount) values(t.id,u,p_slot,t.valor);
   update public.liga_premio set visto=true where id=t.id and user_id=u;
   brl:=brl+t.valor;cnt:=cnt+1;res:=res||jsonb_build_array(jsonb_build_object('id',t.id,'amount',t.valor,'type',t.tipo,'text',t.txt));
  end loop;
  d:=crims_economy.l232_cash(d,'money',brl);
  -- Club cash/trophies are informational game progress; authoritative cash credit is only the wallet above.
  if jsonb_typeof(d->'clubTeam')='object' and cnt>0 then
   f:=d->'clubTeam';f:=f||jsonb_build_object('cash',coalesce(crims_economy.safe_num(f->>'cash'),0)+brl);
   d:=jsonb_set(d,'{clubTeam}',f,true);
  end if;
  outcome:=jsonb_build_object('money',brl,'count',cnt,'prizes',res);
 elsif p_action in('stock_buy','stock_sell') then
  a:=crims_economy.l232_amount(p_amount,1,5000);
  asset_key:=split_part(p_item,'|',1);price_limit:=crims_economy.safe_num(split_part(p_item,'|',2));
  if a<>trunc(a) or p_item is null or price_limit is null or price_limit<0 or not exists(select 1 from public.bolsa_ativo where k=asset_key) then raise exception 'CD3_L232_STOCK';end if;
  trade_qty:=a::int;old_units:=(b->>'ccu')::numeric;
  if p_action='stock_buy' then
   quote:=public.bolsa_comprar(asset_key,trade_qty,least(price_limit,old_units*0.000000000001));
   fee:=(quote->>'total')::numeric;
   if fee is null or fee<=0 then raise exception 'CD3_L232_STOCK';end if;
   d:=crims_economy.l232_cc(d,-fee*1000000000000);
   insert into crims_economy.l232_stock(user_id,slot,k,qty) values(u,p_slot,asset_key,trade_qty)
    on conflict(user_id,slot,k) do update set qty=crims_economy.l232_stock.qty+excluded.qty;
  else
   select x.qty into verified from crims_economy.l232_stock x where user_id=u and slot=p_slot and k=asset_key for update;
   if coalesce(verified,0)<trade_qty then raise exception 'CD3_L232_STOCK_LEGACY';end if;
   quote:=public.bolsa_vender(asset_key,trade_qty,price_limit);
   fee:=(quote->>'total')::numeric;
   if fee is null or fee<0 then raise exception 'CD3_L232_STOCK';end if;
   d:=crims_economy.l232_cc(d,fee*1000000000000);
   update crims_economy.l232_stock x set qty=x.qty-trade_qty where user_id=u and slot=p_slot and k=asset_key;
  end if;
  outcome:=jsonb_build_object('asset',asset_key,'quantity',trade_qty,'total_ccoin',fee::text,'side',p_action);
 else raise exception 'CD3_L232_ACTION' using errcode='22023';end if;
 v:=crims_economy.l231_vector(d::text);
 if v is null then raise exception 'CD3_L232_INVALID_RESULT';end if;
 -- The permit is one transaction, owner, slot, previous row revision, and exact resulting JSON.
 -- It cannot be minted by Data API users; the strict trigger consumes it once.
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data)
 values(u,p_slot,txid_current(),s.updated_at,d);
 update public.saves set data=d::text,money=(v->>'money')::double precision,client_ver='v232'
  where user_id=u and slot=p_slot and updated_at=s.updated_at returning * into saved;
 get diagnostics row_count_saved=row_count;
 if row_count_saved<>1 or exists(select 1 from crims_economy.l232_permits where user_id=u and slot=p_slot and xid=txid_current()) then raise exception 'CD3_L232_GUARD';end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
 values(u,p_slot,p_request,p_action,args,b,crims_economy.l231_vector(saved.data),outcome,saved.updated_at);
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into changed from jsonb_each(saved.data::jsonb) e(k,value)
 where value is distinct from s.data::jsonb->k and k not in('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into removed from jsonb_object_keys(s.data::jsonb) e(k)
 where not(saved.data::jsonb ? k) and k not in('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',saved.updated_at,'outcome',outcome,'patch',changed,'removed',removed,'data',saved.data);
end $$;
create or replace function public.l232_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 return crims_economy.l232_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
end $$;
create or replace function public.l232_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); rid bigint; cutoff timestamptz; s public.saves%rowtype; x jsonb; en boolean;
begin
 if u is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 select enabled,greatest(league_since,crims_economy.l232_reset_at(u)) into en,cutoff from crims_economy.l232_config where id=1;
 if not en then return jsonb_build_object('enabled',false);end if;
 select * into s from public.saves where user_id=u and slot=p_slot;
 if not found then return jsonb_build_object('enabled',true,'no_save',true);end if;
 rid:=crims_economy.l232_round_id(n);
 insert into crims_economy.l232_lot_round(round_id,prize_cc) values(rid,200000+1000*crims_economy.l232_random(801)) on conflict do nothing;
 select jsonb_build_object('enabled',true,'server_time',n,'revision',s.updated_at,
  'cdb',coalesce((select jsonb_agg(jsonb_build_object('id',id,'principal',principal,'rate',rate,'due_at',due_at,'term',term) order by due_at) from crims_economy.l232_cdb where user_id=u and slot=p_slot and redeemed_at is null and started_at>crims_economy.l232_reset_at(u)),'[]'::jsonb),
  'fii_verified',coalesce((select sum(principal) from crims_economy.l232_fii where user_id=u and slot=p_slot and principal>0 and started_at>crims_economy.l232_reset_at(u)),0),
  'fii_legacy',greatest(0,coalesce(crims_economy.safe_num(s.data::jsonb#>>'{fii,principal}'),0)-coalesce((select sum(principal) from crims_economy.l232_fii where user_id=u and slot=p_slot and principal>0 and started_at>crims_economy.l232_reset_at(u)),0)),
  'fii_due',coalesce((select sum(round(principal*0.002,2)*greatest(0,crims_economy.l232_periods(started_at,n)-paid_periods)) from crims_economy.l232_fii where user_id=u and slot=p_slot and principal>0 and started_at>crims_economy.l232_reset_at(u)),0),
  'round',rid,'draw_at',to_timestamp((rid+1)*12000),'prize_cc',(select prize_cc from crims_economy.l232_lot_round where round_id=rid),
  'tickets',coalesce((select jsonb_agg(number order by number) from crims_economy.l232_lot_ticket where user_id=u and round_id=rid),'[]'::jsonb),
  'lot_pending',(select count(*) from crims_economy.l232_lot_ticket where user_id=u and slot=p_slot and round_id<rid and claimed_at is null and bought_at>crims_economy.l232_reset_at(u)),
  'league_pending',(select count(*) from public.liga_premio p where p.user_id=u and not p.visto and p.at>=cutoff and not exists(select 1 from crims_economy.l232_league_claim c where c.prize_id=p.id)),
  'league_money',coalesce((select sum(p.valor) from public.liga_premio p where p.user_id=u and not p.visto and p.at>=cutoff and not exists(select 1 from crims_economy.l232_league_claim c where c.prize_id=p.id)),0),
  'stock',coalesce((select jsonb_object_agg(k,qty) from crims_economy.l232_stock where user_id=u and slot=p_slot),'{}'::jsonb),
  'receipts',coalesce((select jsonb_agg(to_jsonb(q) order by q.at desc) from (select at,action,outcome from crims_economy.l232_receipts where user_id=u and slot=p_slot order by at desc limit 10) q),'[]'::jsonb)
 ) into x;return x;
end $$;
revoke execute on function crims_economy.l232_fii_pay(uuid,smallint,jsonb,timestamptz),crims_economy.l232_cdb_pay(uuid,smallint,jsonb,timestamptz,text),crims_economy.l232_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
revoke execute on function public.l232_transact(smallint,uuid,timestamptz,text,numeric,text),public.l232_status(smallint) from public,anon;
grant execute on function public.l232_transact(smallint,uuid,timestamptz,text,numeric,text),public.l232_status(smallint) to authenticated;
