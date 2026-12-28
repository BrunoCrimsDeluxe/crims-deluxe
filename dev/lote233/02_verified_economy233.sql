-- Additive private registries; existing assets and balances are not migrated or reset.
create table crims_economy.l233_config(id integer primary key check(id=1), enabled boolean not null default false);
insert into crims_economy.l233_config values(1,false);
create table crims_economy.l233_catalog(
 k text primary key, kind text not null check(kind in ('biz','factory','product','job')),
 label text not null, base_price numeric not null default 0, base_income numeric not null default 0,
 parent text, duration integer not null default 0
);
insert into crims_economy.l233_catalog(k,kind,label,base_price,base_income,parent,duration) values
 ('bar','biz','Bar',15000,1200,null,0),('club','biz','Boate',40000,3800,null,0),('cas','biz','Cassino',90000,9000,null,0),('lav','biz','Lavanderia',150000,14000,null,0),
 ('pad','biz','Padaria',8000,700,null,0),('res','biz','Restaurante',30000,2800,null,0),('pos','biz','Posto de gasolina',70000,6000,null,0),('hot','biz','Hotel',120000,11000,null,0),
 ('br','factory','Cervejaria',20000,0,null,0),('fvod','factory','Destilaria de vodka',25000,0,null,0),('frum','factory','Engenho de rum',35000,0,null,0),('fwhi','factory','Destilaria de whisky',60000,0,null,0),('fvin','factory','Vinícola',45000,0,null,0),('ff','factory','Fábrica de alimentos',30000,0,null,0),
 ('lag','product','Cerveja Lager',1500,220,'br',30),('ipa','product','Cerveja IPA',3000,480,'br',45),('sto','product','Cerveja Stout',5000,850,'br',60),
 ('vod','product','Vodka',5000,900,'fvod',60),('rum','product','Rum',6500,1100,'frum',70),('whi','product','Whisky',10000,1500,'fwhi',90),('vin','product','Vinho',12000,1800,'fvin',100),
 ('pao','product','Pão',800,120,'ff',25),('mas','product','Massas',2000,260,'ff',40),('car','product','Carne processada',4000,520,'ff',60),('sob','product','Sobremesas',3000,400,'ff',45),
 ('jar','job','Jardineiro',0,1000,null,5),('pes','job','Pescador',0,1200,null,5);
-- Epoch matches the latest ADMIN RESET; old history remains immutable and cannot pay again after reset.
create table crims_economy.l233_asset(user_id uuid not null,slot smallint not null,epoch timestamptz not null,k text not null references crims_economy.l233_catalog(k),
 level int not null check(level between 1 and 10), invested numeric not null check(invested>=0), paid_at timestamptz not null,
 primary key(user_id,slot,epoch,k));
create table crims_economy.l233_batch(user_id uuid not null,slot smallint not null,epoch timestamptz not null, factory text not null, product text not null, qty int not null check(qty between 10 and 100),cost numeric not null,ready_at timestamptz not null,
 primary key(user_id,slot,epoch,factory));
create table crims_economy.l233_stock(user_id uuid not null,slot smallint not null,epoch timestamptz not null,k text not null,qty int not null check(qty between 0 and 500),
 primary key(user_id,slot,epoch,k));
-- At most 1 paid shift per account per 20 server minutes, across slots and starter professions.
create table crims_economy.l233_shift(user_id uuid not null,epoch timestamptz not null,slot smallint not null,k text not null,
 started_at timestamptz not null,ready_at timestamptz not null, claimed_at timestamptz, wage numeric not null,
 primary key(user_id,epoch));
create table crims_economy.l233_job_xp(user_id uuid not null,epoch timestamptz not null,k text not null,xp int not null check(xp>=0),
 primary key(user_id,epoch,k));
-- Paid dart rounds are account-wide. The client cannot set score, payout or RNG.
create table crims_economy.l233_dart(user_id uuid not null,epoch timestamptz not null,slot smallint not null,bet numeric not null,
 started_at timestamptz not null, done_at timestamptz, shots int not null default 0 check(shots between 0 and 3),score int not null default 0,
 history jsonb not null default '[]'::jsonb,payout numeric not null default 0,primary key(user_id,epoch));
do $$declare t text;begin
 foreach t in array array['l233_config','l233_catalog','l233_asset','l233_batch','l233_stock','l233_shift','l233_job_xp','l233_dart'] loop
  execute format('alter table crims_economy.%I enable row level security',t);
  execute format('revoke all on crims_economy.%I from public,anon,authenticated',t);
 end loop;
end $$;
create function crims_economy.l233_income(base numeric,lv int,capital numeric)
returns numeric language sql immutable set search_path='' as $$select round((base*1.5*lv+capital*.015)*4,2)$$;
create function crims_economy.l233_rank(xp integer) returns numeric language sql immutable set search_path='' as $$select case when xp>=360 then 3 when xp>=180 then 2.2 when xp>=90 then 1.7 when xp>=30 then 1.3 else 1 end::numeric$$;
create function crims_economy.l233_asset_cost(kind text,price numeric,lv integer)
returns numeric language sql immutable set search_path='' as $$select case when kind='biz' then floor(price*.65*power(1.7::numeric,lv)) else round(price*.6*power(1.45::numeric,lv)) end$$;
create function crims_economy.l233_biz_pay(u uuid,sl smallint,e timestamptz,n timestamptz)
returns numeric language plpgsql set search_path='' as $$
declare x record; periods integer; pay numeric:=0;
begin
 for x in select a.k,a.level,a.invested,a.paid_at,c.base_income from crims_economy.l233_asset a join crims_economy.l233_catalog c on c.k=a.k
  where a.user_id=u and a.slot=sl and a.epoch=e and c.kind='biz' for update of a loop
  periods:=least(72,crims_economy.l232_periods(x.paid_at,n));
  if periods>0 then
   pay:=pay+periods*crims_economy.l233_income(x.base_income,x.level,x.invested);
   update crims_economy.l233_asset a set paid_at=a.paid_at+make_interval(secs=>periods*1200) where a.user_id=u and a.slot=sl and a.epoch=e and a.k=x.k;
  end if;
 end loop;
 return pay;
end $$;
create function crims_economy.l233_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); e timestamptz; s public.saves%rowtype; saved public.saves%rowtype;
 b jsonb; d jsonb; v jsonb; outc jsonb:='{}'; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item); receipt crims_economy.l232_receipts%rowtype;
 c crims_economy.l233_catalog%rowtype; a crims_economy.l233_asset%rowtype; sh crims_economy.l233_shift%rowtype; dr crims_economy.l233_dart%rowtype; bt crims_economy.l233_batch%rowtype;
 cost numeric; income numeric:=0; lv int; qty int; available int; xp int; points int; mult numeric; changed jsonb; removed jsonb; affected int;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>60 then raise exception 'CD3_L232_REQUEST';end if;
 if not exists(select 1 from crims_economy.l233_config where enabled) or not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE';end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into receipt from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if receipt.slot<>p_slot or receipt.action<>p_action or receipt.args<>args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',receipt.revision,'outcome',receipt.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 e:=crims_economy.l232_reset_at(u); b:=crims_economy.l231_vector(s.data);d:=s.data::jsonb-'l224journal';
 if b is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 select * into c from crims_economy.l233_catalog where k=p_item;
 -- Only catalog IDs and a paid action are accepted, never client-calculated revenue, time, level or stock.
 if p_action in ('l233_biz_buy','l233_factory_buy') then
  if c.k is null or c.kind<>(case when p_action='l233_biz_buy' then 'biz' else 'factory' end) then raise exception 'CD3_L233_ITEM';end if;
  select * into a from crims_economy.l233_asset where user_id=u and slot=p_slot and epoch=e and k=c.k;
  lv:=coalesce(a.level,0);if lv>=10 then raise exception 'CD3_L232_LIMIT';end if;
  if c.kind='biz' and lv>0 and crims_economy.l232_periods(a.paid_at,n)>72 then raise exception 'CD3_L233_COLLECT_FIRST';end if;
  if c.kind='factory' and exists(select 1 from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=c.k) then raise exception 'CD3_L233_BATCH_WAIT';end if;
  cost:=crims_economy.l233_asset_cost(c.kind,c.base_price,lv);
  -- Debit first; old yields cannot silently fund purchases.
  d:=crims_economy.l232_cash(d,'money',-cost);
  if c.kind='biz' then income:=crims_economy.l233_biz_pay(u,p_slot,e,n);d:=crims_economy.l232_cash(d,'money',income);end if;
  insert into crims_economy.l233_asset(user_id,slot,epoch,k,level,invested,paid_at) values(u,p_slot,e,c.k,1,cost,n)
    on conflict(user_id,slot,epoch,k) do update set level=crims_economy.l233_asset.level+1,invested=crims_economy.l233_asset.invested+excluded.invested, paid_at=excluded.paid_at;
  outc:=jsonb_build_object('asset',c.k,'level',lv+1,'cost',cost,'income',income);
 elsif p_action='l233_biz_claim' then
  income:=crims_economy.l233_biz_pay(u,p_slot,e,n);
  if income<=0 then raise exception 'CD3_L233_NOT_READY';end if;
  d:=crims_economy.l232_cash(d,'money',income);outc:=jsonb_build_object('income',income);
 elsif p_action='l233_factory_start' then
  if c.k is null or c.kind<>'product' then raise exception 'CD3_L233_ITEM';end if;
  select * into a from crims_economy.l233_asset where user_id=u and slot=p_slot and epoch=e and k=c.parent;
  if a.k is null then raise exception 'CD3_L233_FACTORY_REQUIRED';end if;
  if exists(select 1 from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=c.parent) then raise exception 'CD3_L233_BATCH_WAIT';end if;
  qty:=a.level*10;
  select coalesce(sum(st.qty),0) into available from crims_economy.l233_stock st where user_id=u and slot=p_slot and epoch=e;
  select available+coalesce(sum(ba.qty),0) into available from crims_economy.l233_batch ba where user_id=u and slot=p_slot and epoch=e;
  if available+qty>500 then raise exception 'CD3_L232_LIMIT';end if;
  cost:=c.base_price+50*a.level;d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l233_batch(user_id,slot,epoch,factory,product,qty,cost,ready_at)
    values(u,p_slot,e,c.parent,c.k,qty,cost,n+make_interval(secs=>greatest(10,round(c.duration/(1+.08*(a.level-1)))::int)))
    returning * into bt;
  outc:=jsonb_build_object('product',c.k,'quantity',qty,'cost',cost,'ready_at',bt.ready_at);
 elsif p_action='l233_factory_collect' then
  select * into bt from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=p_item;
  if not found or bt.ready_at>n then raise exception 'CD3_L233_NOT_READY';end if;
  insert into crims_economy.l233_stock(user_id,slot,epoch,k,qty) values(u,p_slot,e,bt.product,bt.qty)
    on conflict(user_id,slot,epoch,k) do update set qty=crims_economy.l233_stock.qty+excluded.qty;
  delete from crims_economy.l233_batch where user_id=u and slot=p_slot and epoch=e and factory=p_item;
  outc:=jsonb_build_object('product',bt.product,'quantity',bt.qty);
 elsif p_action='l233_factory_sell' then
  if c.k is null or c.kind<>'product' then raise exception 'CD3_L233_ITEM';end if;
  select st.qty into available from crims_economy.l233_stock st where user_id=u and slot=p_slot and epoch=e and k=c.k;
  qty:=coalesce(available,0);if qty<=0 then raise exception 'CD3_L233_NO_STOCK';end if;
  income:=round(c.base_income*.85)*qty;d:=crims_economy.l232_cash(d,'money',income);
  update crims_economy.l233_stock set qty=0 where user_id=u and slot=p_slot and epoch=e and k=c.k;
  outc:=jsonb_build_object('product',c.k,'quantity',qty,'money',income);
 elsif p_action='l233_job_start' then
  if c.k is null or c.kind<>'job' then raise exception 'CD3_L233_ITEM';end if;
  select * into sh from crims_economy.l233_shift where user_id=u and epoch=e;
  if found and (sh.claimed_at is null or sh.started_at+interval '20 minutes'>n) then raise exception 'CD3_L232_COOLDOWN';end if;
  select j.xp into xp from crims_economy.l233_job_xp j where user_id=u and epoch=e and k=c.k;
  income:=round(c.base_income*20*crims_economy.l233_rank(coalesce(xp,0)),2);
  insert into crims_economy.l233_shift(user_id,epoch,slot,k,started_at,ready_at,wage)
    values(u,e,p_slot,c.k,n,n+interval '5 seconds',income)
    on conflict(user_id,epoch) do update set slot=excluded.slot,k=excluded.k,started_at=n,ready_at=excluded.ready_at,wage=excluded.wage,claimed_at=null;
  outc:=jsonb_build_object('job',c.k,'ready_at',n+interval '5 seconds');
 elsif p_action='l233_job_claim' then
  select * into sh from crims_economy.l233_shift where user_id=u and epoch=e and slot=p_slot;
  if not found or sh.claimed_at is not null or sh.ready_at>n then raise exception 'CD3_L233_NOT_READY';end if;
  d:=crims_economy.l232_cash(d,'money',sh.wage);
  update crims_economy.l233_shift set claimed_at=n where user_id=u and epoch=e;
  insert into crims_economy.l233_job_xp(user_id,epoch,k,xp) values(u,e,sh.k,20)
    on conflict(user_id,epoch,k) do update set xp=crims_economy.l233_job_xp.xp+20;
  outc:=jsonb_build_object('job',sh.k,'money',sh.wage,'xp',20);
 elsif p_action='l233_dart_start' then
  cost:=crims_economy.l232_amount(p_amount,100,1000000000);
  select * into dr from crims_economy.l233_dart where user_id=u and epoch=e;
  if found and (dr.done_at is null or dr.done_at+interval '3 seconds'>n) then raise exception 'CD3_L232_COOLDOWN';end if;
  d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l233_dart(user_id,epoch,slot,bet,started_at) values(u,e,p_slot,cost,n)
    on conflict(user_id,epoch) do update set slot=excluded.slot,bet=excluded.bet,started_at=n,done_at=null,shots=0,score=0,history='[]'::jsonb,payout=0;
  outc:=jsonb_build_object('bet',cost);
 elsif p_action='l233_dart_throw' then
  if p_item not in('center','triple','double','outer') or p_item is null then raise exception 'CD3_L233_ITEM';end if;
  select * into dr from crims_economy.l233_dart where user_id=u and epoch=e and slot=p_slot;
  if not found or dr.done_at is not null or dr.shots>=3 then raise exception 'CD3_L233_NOT_READY';end if;
  points:=case when crims_economy.l232_random(100)<68 then case p_item when 'center' then 50 when 'triple' then 30 when 'double' then 20 else 10 end+crims_economy.l232_random(11)-5 else crims_economy.l232_random(6) end;
  dr.score:=dr.score+points;dr.shots:=dr.shots+1;dr.history:=dr.history||jsonb_build_array(jsonb_build_object('zone',p_item,'points',points));
  if dr.shots=3 then
   mult:=case when dr.score>=120 then 1.05 when dr.score>=85 then .8 when dr.score>=50 then .35 else 0 end;
   income:=round(dr.bet*mult,2);d:=crims_economy.l232_cash(d,'money',income);dr.done_at:=n;dr.payout:=income;
  end if;
  update crims_economy.l233_dart set score=dr.score,shots=dr.shots,history=dr.history,done_at=dr.done_at,payout=dr.payout where user_id=u and epoch=e;
  outc:=jsonb_build_object('points',points,'score',dr.score,'shots',dr.shots,'payout',dr.payout,'done',dr.done_at is not null);
 else raise exception 'CD3_L232_ACTION';end if;
 v:=crims_economy.l231_vector(d::text);if v is null then raise exception 'CD3_L232_INVALID_RESULT';end if;
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data) values(u,p_slot,txid_current(),s.updated_at,d);
 update public.saves set data=d::text,money=(v->>'money')::double precision,client_ver='v233'
  where user_id=u and slot=p_slot and updated_at=s.updated_at returning * into saved;
 get diagnostics affected=row_count;
 if affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=u and slot=p_slot and xid=txid_current()) then raise exception 'CD3_L232_GUARD';end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
 values(u,p_slot,p_request,p_action,args,b,crims_economy.l231_vector(saved.data),outc,saved.updated_at);
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into changed from jsonb_each(saved.data::jsonb) x(k,value) where value is distinct from s.data::jsonb->k and k not in('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into removed from jsonb_object_keys(s.data::jsonb) x(k) where not(saved.data::jsonb ? k) and k not in('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',saved.updated_at,'outcome',outc,'patch',changed,'removed',removed,'data',saved.data);
end $$;
create function public.l233_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 return crims_economy.l233_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
end $$;
create function public.l233_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); e timestamptz; n timestamptz:=clock_timestamp(); en boolean; sh jsonb; dr jsonb;
begin
 if u is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 select enabled into en from crims_economy.l233_config where id=1;
 if not en then return jsonb_build_object('enabled',false);end if;
 if not exists(select 1 from public.saves where user_id=u and slot=p_slot) then return jsonb_build_object('enabled',true,'no_save',true);end if;
 e:=crims_economy.l232_reset_at(u);
 select to_jsonb(s)-'user_id'-'epoch' into sh from crims_economy.l233_shift s where user_id=u and epoch=e;
 select to_jsonb(s)-'user_id'-'epoch' into dr from crims_economy.l233_dart s where user_id=u and epoch=e;
 return jsonb_build_object('enabled',true,'server_time',n,
  'catalog',(select jsonb_agg(to_jsonb(c) order by kind,k) from crims_economy.l233_catalog c),
  'assets',coalesce((select jsonb_object_agg(a.k,jsonb_build_object('level',a.level,'invested',a.invested,'paid_at',a.paid_at,'income',case when c.kind='biz' then crims_economy.l233_income(c.base_income,a.level,a.invested) else 0 end,'due',case when c.kind='biz' then least(72,crims_economy.l232_periods(a.paid_at,n))*crims_economy.l233_income(c.base_income,a.level,a.invested) else 0 end)) from crims_economy.l233_asset a join crims_economy.l233_catalog c on c.k=a.k where a.user_id=u and a.slot=p_slot and a.epoch=e),'{}'::jsonb),
  'batches',coalesce((select jsonb_object_agg(factory,to_jsonb(b)-'user_id'-'slot'-'epoch') from crims_economy.l233_batch b where user_id=u and slot=p_slot and epoch=e),'{}'::jsonb),
  'stock',coalesce((select jsonb_object_agg(k,qty) from crims_economy.l233_stock where user_id=u and slot=p_slot and epoch=e),'{}'::jsonb),
  'xp',coalesce((select jsonb_object_agg(k,xp) from crims_economy.l233_job_xp where user_id=u and epoch=e),'{}'::jsonb),'shift',sh,'dart',dr);
end $$;
revoke execute on function crims_economy.l233_income(numeric,int,numeric),crims_economy.l233_rank(int),crims_economy.l233_asset_cost(text,numeric,int),crims_economy.l233_biz_pay(uuid,smallint,timestamptz,timestamptz),crims_economy.l233_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
revoke execute on function public.l233_transact(smallint,uuid,timestamptz,text,numeric,text),public.l233_status(smallint) from public,anon;
grant execute on function public.l233_transact(smallint,uuid,timestamptz,text,numeric,text),public.l233_status(smallint) to authenticated;
