-- Lote 238: renda verificada (partidas, crimes, tutorial, metas, paciência, base, violão, luxo, reinício, taxa P2P).
-- Todo crédito passa pelo permit L232. L231 continua recusando ganho sem permit.

create or replace function crims_economy.l238_commit(p_slot smallint,p_request uuid,s public.saves,d jsonb,b jsonb,p_action text,args jsonb,outc jsonb)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); v jsonb; saved public.saves%rowtype; affected int; changed jsonb; removed jsonb;
begin
 v:=crims_economy.l231_vector(d::text);
 if v is null then raise exception 'CD3_L232_INVALID_RESULT'; end if;
 insert into crims_economy.l232_permits(user_id,slot,xid,revision,expected_data) values(u,p_slot,txid_current(),s.updated_at,d);
 update public.saves set data=d::text,money=(v->>'money')::double precision,day=coalesce((d->>'day')::int,day),lv=coalesce((d->>'lv')::int,lv),client_ver='v238'
  where user_id=u and slot=p_slot and updated_at=s.updated_at returning * into saved;
 get diagnostics affected=row_count;
 if affected<>1 or exists(select 1 from crims_economy.l232_permits where user_id=u and slot=p_slot and xid=txid_current()) then raise exception 'CD3_L232_GUARD'; end if;
 insert into crims_economy.l232_receipts(user_id,slot,request_id,action,args,before_state,after_state,outcome,revision)
 values(u,p_slot,p_request,p_action,args,b,crims_economy.l231_vector(saved.data),outc,saved.updated_at);
 select coalesce(jsonb_object_agg(k,value),'{}'::jsonb) into changed from jsonb_each(saved.data::jsonb) x(k,value) where value is distinct from s.data::jsonb->k and k not in('l224journal','l223base','last','l215s');
 select coalesce(jsonb_agg(k),'[]'::jsonb) into removed from jsonb_object_keys(s.data::jsonb) x(k) where not(saved.data::jsonb ? k) and k not in('l224journal','l223base','last','l215s');
 return jsonb_build_object('duplicate',false,'revision',saved.updated_at,'outcome',outc,'patch',changed,'removed',removed,'data',saved.data);
end $$;

create or replace function crims_economy.l238_casa_ok(d jsonb)
returns boolean language sql immutable set search_path='' as $$
 select coalesce((d#>>'{l7,casa,cofre}')::int,0)>=3
    and coalesce((d#>>'{l7,casa,quarto}')::int,0)>=3
    and coalesce((d#>>'{l7,casa,gar}')::int,0)>=3
    and coalesce((d#>>'{l7,casa,lab}')::int,0)>=3
$$;

create or replace function crims_economy.l238_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text)
returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid(); n timestamptz:=clock_timestamp(); e timestamptz; s public.saves%rowtype;
 b jsonb; d jsonb; outc jsonb:='{}'; args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);
 receipt crims_economy.l232_receipts%rowtype; pac crims_economy.l238_pac%rowtype; y crims_economy.l238_youth%rowtype;
 cost numeric; income numeric:=0; cards int; pc numeric; fee numeric; rate numeric; ok boolean; prize numeric;
 crime_i int; lo numeric; hi numeric; chance numeric; roll int; tut_pay numeric; ach_pay numeric; lux crims_economy.l238_luxury%rowtype;
 restart_h numeric; last_r timestamptz; seed jsonb; kind text; friendly boolean; winroll int;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null or length(coalesce(p_item,''))>80 then raise exception 'CD3_L232_REQUEST'; end if;
 if not exists(select 1 from crims_economy.l238_config where id=1 and enabled) then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE'; end if;
 if not exists(select 1 from crims_economy.l231_config where mode='enforce') then raise exception 'CD3_L232_STRICT_REQUIRED'; end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE'; end if;
 select * into receipt from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if receipt.slot<>p_slot or receipt.action<>p_action or receipt.args<>args then raise exception 'CD3_L232_REQUEST_REUSE'; end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',receipt.revision,'outcome',receipt.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001'; end if;
 e:=crims_economy.l232_reset_at(u); b:=crims_economy.l231_vector(s.data); d:=s.data::jsonb-'l224journal';
 if b is null then raise exception 'CD3_L232_INVALID_SAVE'; end if;

 if p_action='l238_club_match' then
  friendly:=coalesce(p_item,'random')='friendly';
  if not friendly then perform crims_economy.l238_take(u,e,'club_match',false); end if;
  winroll:=crims_economy.l232_random(100);
  if friendly then prize:=0;
  elsif winroll<42 then prize:=1500+crims_economy.l232_random(2001);
  elsif winroll<62 then prize:=500+crims_economy.l232_random(501);
  else prize:=0; end if;
  if prize>0 then d:=crims_economy.l232_cash(d,'money',prize); end if;
  outc:=jsonb_build_object('prize',prize,'friendly',friendly,'roll',winroll);

 elsif p_action='l238_crime' then
  crime_i:=greatest(0,least(3,coalesce(p_item,'0')::int));
  perform crims_economy.l238_take(u,e,'crime',true);
  perform crims_economy.l238_take(u,e,'crime',false);
  lo:=case crime_i when 0 then 200 when 1 then 800 when 2 then 2000 else 10000 end;
  hi:=case crime_i when 0 then 400 when 1 then 1600 when 2 then 4000 else 20000 end;
  chance:=case crime_i when 0 then 75 when 1 then 60 when 2 then 50 else 35 end;
  roll:=crims_economy.l232_random(100);
  if roll<chance then
   income:=lo+crims_economy.l232_random((hi-lo+1)::int);
   d:=crims_economy.l232_cash(d,'money',income);
   outc:=jsonb_build_object('ok',true,'money',income,'crime',crime_i);
  else
   cost:=least(coalesce((d->>'money')::numeric,0),500);
   if cost>0 then d:=crims_economy.l232_cash(d,'money',-cost); end if;
   outc:=jsonb_build_object('ok',false,'fine',cost,'crime',crime_i);
  end if;

 elsif p_action='l238_tut' then
  tut_pay:=case p_item when 'wk' then 500 when 'cr' then 800 when 'biz' then 2000 when 'gym' then 1000 when 'job' then 1000 when 'org' then 3000 when 'hero' then 2000 when 'tr' then 1500 when 'npc' then 1000 else 0 end;
  if tut_pay<=0 then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l238_once where user_id=u and epoch=e and kind='tut' and k=p_item) then raise exception 'CD3_L233_NOT_READY'; end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(u,e,'tut',p_item,tut_pay);
  d:=crims_economy.l232_cash(d,'money',tut_pay);
  outc:=jsonb_build_object('tut',p_item,'money',tut_pay);

 elsif p_action='l238_ach' then
  if p_item='casa' then
   if not crims_economy.l238_casa_ok(d) then raise exception 'CD3_L238_CASA'; end if;
   ach_pay:=200000;
  else
   ach_pay:=case p_item
    when 'cr1' then 1000 when 'lv5' then 5000 when 'lv10' then 25000 when 'bj5' then 5000
    else 0 end;
  end if;
  if ach_pay<=0 then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l238_once where user_id=u and epoch=e and kind='ach' and k=p_item) then raise exception 'CD3_L233_NOT_READY'; end if;
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(u,e,'ach',p_item,ach_pay);
  d:=crims_economy.l232_cash(d,'money',ach_pay);
  outc:=jsonb_build_object('ach',p_item,'money',ach_pay);

 elsif p_action='l238_pac_start' then
  cost:=crims_economy.l232_amount(p_amount,100,1000000);
  perform crims_economy.l238_take(u,e,'pac',false);
  select * into pac from crims_economy.l238_pac where user_id=u and epoch=e;
  if found and pac.done_at is null then raise exception 'CD3_L232_COOLDOWN'; end if;
  d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l238_pac(user_id,epoch,slot,bet,paid,pass,started_at)
   values(u,e,p_slot,cost,0,1,n)
   on conflict(user_id,epoch) do update set slot=excluded.slot,bet=excluded.bet,paid=0,pass=1,started_at=n,done_at=null,cards=null,payout=0;
  outc:=jsonb_build_object('bet',cost,'recycle',round(cost*0.10,2));

 elsif p_action='l238_pac_recycle' then
  select * into pac from crims_economy.l238_pac where user_id=u and epoch=e and slot=p_slot;
  if not found or pac.done_at is not null then raise exception 'CD3_L233_NOT_READY'; end if;
  cost:=greatest(1,round(pac.bet*0.10*pac.pass,2));
  d:=crims_economy.l232_cash(d,'money',-cost);
  update crims_economy.l238_pac set paid=paid+cost, pass=pass+1 where user_id=u and epoch=e;
  outc:=jsonb_build_object('cost',cost,'pass',pac.pass+1,'next',greatest(1,round(pac.bet*0.10*(pac.pass+1),2)));

 elsif p_action='l238_pac_end' then
  select * into pac from crims_economy.l238_pac where user_id=u and epoch=e and slot=p_slot;
  if not found or pac.done_at is not null then raise exception 'CD3_L233_NOT_READY'; end if;
  cards:=greatest(0,least(52,coalesce(p_amount,0)::int));
  pc:=case when p_item='3' then 0.30 else 0.25 end;
  income:=round(pac.bet*pc*cards,2);
  if income>0 then d:=crims_economy.l232_cash(d,'money',income); end if;
  update crims_economy.l238_pac set done_at=n, cards=cards, payout=income where user_id=u and epoch=e;
  outc:=jsonb_build_object('cards',cards,'money',income,'bet',pac.bet,'paid',pac.paid,'stake',pac.bet+pac.paid);

 elsif p_action='l238_youth_scout' then
  cost:=25000;
  d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l238_youth(id,user_id,epoch,slot,name,cost,bought_at)
   values(gen_random_uuid(),u,e,p_slot,coalesce(nullif(p_item,''),'Jovem'),cost,n)
   returning * into y;
  outc:=jsonb_build_object('id',y.id,'cost',cost,'sale',round(cost*0.70,2),'ready_at',n+interval '20 minutes');

 elsif p_action='l238_youth_buy' then
  cost:=crims_economy.l232_amount(p_amount,1000,500000);
  d:=crims_economy.l232_cash(d,'money',-cost);
  insert into crims_economy.l238_youth(id,user_id,epoch,slot,name,cost,bought_at)
   values(gen_random_uuid(),u,e,p_slot,coalesce(nullif(p_item,''),'Jovem'),cost,n)
   returning * into y;
  outc:=jsonb_build_object('id',y.id,'cost',cost,'sale',round(cost*0.70,2),'ready_at',n+interval '20 minutes');

 elsif p_action='l238_youth_sell' then
  select * into y from crims_economy.l238_youth where user_id=u and epoch=e and slot=p_slot and sold_at is null
   and (p_item is null or id::text=p_item or name=p_item)
   order by bought_at limit 1 for update;
  if not found then raise exception 'CD3_L233_ITEM'; end if;
  if y.bought_at+interval '20 minutes'>n then raise exception 'CD3_L232_COOLDOWN'; end if;
  income:=round(y.cost*0.70,2);
  d:=crims_economy.l232_cash(d,'money',income);
  update crims_economy.l238_youth set sold_at=n, sale=income where id=y.id;
  outc:=jsonb_build_object('id',y.id,'money',income,'cost',y.cost);

 elsif p_action='l238_guitar' then
  perform crims_economy.l238_take(u,e,'guitar',true);
  income:=case when coalesce(p_item,'')='mus' then 10000 else 2000 end;
  d:=crims_economy.l232_cash(d,'money',income);
  outc:=jsonb_build_object('money',income);

 elsif p_action='l238_luxury' then
  select * into lux from crims_economy.l238_luxury where k=p_item;
  if lux.k is null then raise exception 'CD3_L233_ITEM'; end if;
  if exists(select 1 from crims_economy.l238_once where user_id=u and epoch=e and kind='lux' and k=p_item) then raise exception 'CD3_L232_LIMIT'; end if;
  d:=crims_economy.l232_cash(d,'money',-lux.price);
  insert into crims_economy.l238_once(user_id,epoch,kind,k,paid) values(u,e,'lux',p_item,lux.price);
  d:=jsonb_set(d,'{l238lux}',coalesce(d->'l238lux','{}'::jsonb)||jsonb_build_object(p_item,true),true);
  outc:=jsonb_build_object('item',p_item,'cost',lux.price,'label',lux.label);

 elsif p_action='l238_p2p_fee' then
  cost:=crims_economy.l232_amount(p_amount,100,10000000000);
  rate:=coalesce((select amount from crims_economy.l238_caps where k='p2p_fee_bps'),500)/10000;
  fee:=round(cost*rate,2);
  d:=crims_economy.l232_cash(d,'money',-(cost+fee));
  perform crims_economy.l238_tesouro(fee);
  outc:=jsonb_build_object('price',cost,'fee',fee,'total',cost+fee);

 elsif p_action='l238_restart' then
  restart_h:=coalesce((select amount from crims_economy.l238_caps where k='restart_hours'),24);
  select last_at into last_r from crims_economy.l238_restart where user_id=u;
  if last_r is not null and last_r+make_interval(hours=>restart_h::int)>n then raise exception 'CD3_L232_COOLDOWN'; end if;
  -- Reinício do slot: saldo inicial R$ 5.000 pelo permit. Limites anti-farm (turno, cota, tetos) permanecem.
  seed:=jsonb_build_object(
   'money',5000,'bank',0,'loan',0,'day',1,'lv',1,'xp',0,'pres',0,'mult',1,
   'hp',100,'en',100,'hu',100,'th',100,'res',0,'heat',0,'jail',0,'hosp',0,
   'cdb','[]'::jsonb,'fii',jsonb_build_object('principal',0,'earned',0,'lastPaidDay',1),
   'l82',coalesce(d->'l82','{}'::jsonb),'l214ver',238,'last',(extract(epoch from n)*1000)::bigint,
   'l238r',to_char(n,'YYYYMMDDHH24MISS'),'log',jsonb_build_array('Reinício confirmado pelo servidor. Saldo inicial R$ 5.000.')
  );
  seed:=jsonb_set(seed,'{l215s}',seed->'last',true);
  d:=seed;
  insert into crims_economy.l238_restart(user_id,last_at,n) values(u,n,1)
   on conflict(user_id) do update set last_at=n, n=crims_economy.l238_restart.n+1;
  outc:=jsonb_build_object('money',5000,'restart',true);
 else
  raise exception 'CD3_L232_ACTION';
 end if;

 return crims_economy.l238_commit(p_slot,p_request,s,d,b,p_action,args,outc);
end $$;

create or replace function public.l238_transact(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric default null,p_item text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 return crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
end $$;

create or replace function public.l238_status(p_slot smallint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); e timestamptz; n timestamptz:=clock_timestamp(); en boolean;
begin
 if u is null or p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_LOGIN' using errcode='42501'; end if;
 select enabled into en from crims_economy.l238_config where id=1;
 if not coalesce(en,false) then return jsonb_build_object('enabled',false); end if;
 e:=crims_economy.l232_reset_at(u);
 return jsonb_build_object(
  'enabled',true,'server_time',n,
  'caps',(select jsonb_object_agg(k,jsonb_build_object('hourly',hourly,'daily',daily,'amount',amount)) from crims_economy.l238_caps),
  'luxury',(select jsonb_agg(to_jsonb(l) order by price) from crims_economy.l238_luxury l),
  'pac',(select to_jsonb(p)-'user_id'-'epoch' from crims_economy.l238_pac p where user_id=u and epoch=e),
  'youth',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name,'cost',cost,'bought_at',bought_at,'sale',round(cost*0.70,2),'ready_at',bought_at+interval '20 minutes') order by bought_at) from crims_economy.l238_youth where user_id=u and epoch=e and slot=p_slot and sold_at is null),'[]'::jsonb),
  'restart',(select jsonb_build_object('last_at',last_at,'n',n) from crims_economy.l238_restart where user_id=u)
 );
end $$;

revoke execute on function crims_economy.l238_commit(smallint,uuid,public.saves,jsonb,jsonb,text,jsonb,jsonb),
 crims_economy.l238_casa_ok(jsonb),
 crims_economy.l238_apply(smallint,uuid,timestamptz,text,numeric,text)
 from public,anon,authenticated;
revoke execute on function public.l238_transact(smallint,uuid,timestamptz,text,numeric,text),
 public.l238_status(smallint) from public,anon;
grant execute on function public.l238_transact(smallint,uuid,timestamptz,text,numeric,text),
 public.l238_status(smallint) to authenticated;
