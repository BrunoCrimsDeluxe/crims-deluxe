-- Lote 244: tabuleiro da Paciência autoritativo + conquistas de crime por comprovantes.
-- Nenhuma modificação de saldo na instalação. Ações antigas de Paciência ficam fechadas;
-- mãos pré-migração têm devolução EXATA do custo registrado, nunca prêmio inventado.
create table crims_economy.l244_pac_board(
 user_id uuid not null,slot smallint not null,epoch timestamptz not null,
 id uuid not null unique,pres int not null,seq int not null default 0,
 start_at timestamptz not null,bet numeric not null check(bet>=100 and bet<=10000),
 md smallint not null check(md in(1,3)),pass int not null default 1,paid numeric not null default 0,
 board jsonb not null,done boolean not null default false,payout numeric not null default 0,
 primary key(user_id,slot),check(seq>=0 and pass>0 and paid>=0)
);
alter table crims_economy.l244_pac_board enable row level security;
revoke all on crims_economy.l244_pac_board from public,anon,authenticated;

create function crims_economy.l244_deal() returns jsonb language plpgsql volatile set search_path='' as $$
declare deck int[]:=array(select generate_series(0,51)); i int;j int;k int:=1;c int;r int;tmp int; tab jsonb:='[]'; col jsonb;
begin
 for i in reverse 52..2 loop j:=1+crims_economy.l232_random(i);tmp:=deck[i];deck[i]:=deck[j];deck[j]:=tmp;end loop;
 for c in 0..6 loop
  col:='[]';for r in 0..c loop col:=col||jsonb_build_array(jsonb_build_object('c',deck[k],'u',case when r=c then 1 else 0 end));k:=k+1;end loop;
  tab:=tab||jsonb_build_array(col);
 end loop;
 return jsonb_build_object('tab',tab,'stock',to_jsonb(deck[29:52]),'waste','[]'::jsonb,'fnd','[[],[],[],[]]'::jsonb);
end $$;

create function crims_economy.l244_count(b jsonb) returns int language sql immutable set search_path='' as $$
 select coalesce(sum(jsonb_array_length(v)),0)::int from jsonb_array_elements(b->'fnd') v
$$;

create function crims_economy.l244_view(h crims_economy.l244_pac_board) returns jsonb language plpgsql immutable set search_path='' as $$
declare b jsonb:=h.board;t jsonb:='[]';col jsonb;c jsonb;st jsonb;au boolean:=true;
begin
 if h.id is null then return null;end if;
 for col in select value from jsonb_array_elements(b->'tab') loop
  select coalesce(jsonb_agg(case when (x->>'u')::int=1 then x else '{"u":0,"c":null}'::jsonb end order by n),'[]') into c from jsonb_array_elements(col) with ordinality q(x,n);
  t:=t||jsonb_build_array(c);
  if exists(select 1 from jsonb_array_elements(col)x where (x->>'u')::int=0) then au:=false;end if;
 end loop;
 select coalesce(jsonb_agg(0),'[]') into st from generate_series(1,jsonb_array_length(b->'stock'));
 au:=au and jsonb_array_length(b->'stock')=0 and jsonb_array_length(b->'waste')=0;
 return jsonb_build_object('id',h.id,'seq',h.seq,'started',extract(epoch from h.start_at)*1000,
  'bet',h.bet,'md',h.md,'pass',h.pass,'paid',h.paid,'mv',h.seq,'stock',st,'waste',b->'waste','tab',t,'fnd',b->'fnd',
  'done',case when h.done then 1 else 0 end,'got',h.payout,
  'res',case when not h.done then null when h.payout>h.bet+h.paid then 'win' when h.payout=h.bet+h.paid then 'tie' else 'lose' end,'auto',au and not h.done,'l244',true);
end $$;

-- Only legal moves against PRIVATE canonical state. No client card identity or reward.
create function crims_economy.l244_move_board(b jsonb,md int,m text) returns jsonb language plpgsql immutable set search_path='' as $$
declare p text[]:=string_to_array(m,'|');src text;dst text;a int;r int;di int;
 stock jsonb:=b->'stock';w jsonb:=b->'waste';tab jsonb:=b->'tab';fd jsonb:=b->'fnd';
 col jsonb;target jsonb;cards jsonb;c int;topc int;lastidx int;n int;i int;z jsonb;
begin
 if m='stock' then
  n:=least(md,jsonb_array_length(stock));if n=0 then raise exception 'CD3_L244_RECYCLE';end if;
  for i in 1..n loop lastidx:=jsonb_array_length(stock)-1;w:=w||jsonb_build_array(stock->lastidx);stock:=stock-lastidx;end loop;
  return b||jsonb_build_object('stock',stock,'waste',w);
 end if;
 if cardinality(p)<>5 or p[1] not in ('w','f','t') or p[4] not in ('f','t') or p[2]!~'^[0-6]$' or p[3]!~'^[0-9]{1,2}$' or p[5]!~'^[0-6]$' then raise exception 'CD3_L244_MOVE';end if;
 src:=p[1];a:=p[2]::int;r:=p[3]::int;dst:=p[4];di:=p[5]::int;
 if src='w' then
  if jsonb_array_length(w)=0 then raise exception 'CD3_L244_MOVE';end if;
  cards:=jsonb_build_array(w->(jsonb_array_length(w)-1));
 elsif src='f' then
  if a>3 or jsonb_array_length(fd->a)=0 or dst='f' then raise exception 'CD3_L244_MOVE';end if;
  cards:=jsonb_build_array(fd->a->(jsonb_array_length(fd->a)-1));
 else
  col:=tab->a;
  if r>=jsonb_array_length(col) or coalesce((col->r->>'u')::int,0)<>1 or (dst='t' and a=di) then raise exception 'CD3_L244_MOVE';end if;
  if exists(select 1 from jsonb_array_elements(col) with ordinality q(x,j) where j>r and (x->>'u')::int<>1) then raise exception 'CD3_L244_MOVE';end if;
  select jsonb_agg(x->'c' order by j) into cards from jsonb_array_elements(col) with ordinality q(x,j) where j>r;
 end if;
 c:=(cards->>0)::int;
 if dst='f' then
  if di>3 or jsonb_array_length(cards)<>1 or c/13<>di or jsonb_array_length(fd->di)<>c%13 then raise exception 'CD3_L244_MOVE';end if;
 else
  target:=tab->di;n:=jsonb_array_length(target);
  if n=0 then
   if c%13<>12 then raise exception 'CD3_L244_MOVE';end if;
  else
   if (target->(n-1)->>'u')::int<>1 then raise exception 'CD3_L244_MOVE';end if;
   topc:=(target->(n-1)->>'c')::int;
   if topc%13<>c%13+1 or ((topc/13 in (1,2))=(c/13 in (1,2))) then raise exception 'CD3_L244_MOVE';end if;
  end if;
 end if;
 if src='w' then w:=w-(jsonb_array_length(w)-1);
 elsif src='f' then fd:=jsonb_set(fd,array[a::text],(fd->a)-(jsonb_array_length(fd->a)-1));
 else
  select coalesce(jsonb_agg(x order by j),'[]') into col from jsonb_array_elements(col) with ordinality q(x,j) where j<=r;
  if r>0 then col:=jsonb_set(col,array[(r-1)::text,'u'],'1');end if;
  tab:=jsonb_set(tab,array[a::text],col);
 end if;
 if dst='f' then fd:=jsonb_set(fd,array[di::text],(fd->di)||cards);
 else
  select jsonb_agg(jsonb_build_object('c',x,'u',1) order by j) into z from jsonb_array_elements(cards) with ordinality q(x,j);
  tab:=jsonb_set(tab,array[di::text],(tab->di)||z);
 end if;
 return b||jsonb_build_object('tab',tab,'waste',w,'fnd',fd);
end $$;

-- Public nonmonetary action uses account/slot/hand/sequence, a row lock and no save write.
-- A duplicate or stale move returns the canonical state without applying twice.
create function public.pacience_state(p_slot smallint) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u uuid:=auth.uid();e timestamptz;h crims_economy.l244_pac_board%rowtype;old crims_economy.l238_pac%rowtype;pr int;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 then raise exception 'CD3_L232_REQUEST';end if;
 e:=crims_economy.l232_reset_at(u);
 select coalesce((s.data::jsonb->>'pres')::int,0) into pr from public.saves s where s.user_id=u and s.slot=p_slot;
 select * into h from crims_economy.l244_pac_board where user_id=u and slot=p_slot and epoch=e and pres=pr;
 select * into old from crims_economy.l238_pac where user_id=u and slot=p_slot and epoch=e and done_at is null;
 return jsonb_build_object('hand',crims_economy.l244_view(h),'legacy',old.user_id is not null,'legacy_cost',case when old.user_id is not null then old.bet+old.paid else 0 end,'server_time',extract(epoch from now())*1000);
end $$;

create function public.pacience_move(p_slot smallint,p_hand uuid,p_seq integer,p_move text) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();h crims_economy.l244_pac_board%rowtype;pr int;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_hand is null or p_seq is null or p_seq<0 or p_move is null or length(p_move)>25 then raise exception 'CD3_L232_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select coalesce((data::jsonb->>'pres')::int,0) into pr from public.saves where user_id=u and slot=p_slot;
 select * into h from crims_economy.l244_pac_board where user_id=u and slot=p_slot and epoch=crims_economy.l232_reset_at(u) and pres=pr and id=p_hand for update;
 if not found or h.done then raise exception 'CD3_L244_HAND';end if;
 if p_seq<>h.seq then return jsonb_build_object('stale',true,'hand',crims_economy.l244_view(h));end if;
 -- Use legal rules; do not accept any client-selected card/count/price.
 h.board:=crims_economy.l244_move_board(h.board,h.md,p_move);h.seq:=h.seq+1;
 update crims_economy.l244_pac_board set board=h.board,seq=h.seq where user_id=u and slot=p_slot;
 return jsonb_build_object('stale',false,'hand',crims_economy.l244_view(h));
end $$;

create function crims_economy.l244_apply(p_slot smallint,p_request uuid,p_revision timestamptz,p_action text,p_amount numeric,p_item text) returns jsonb language plpgsql set search_path='' as $$
declare u uuid:=auth.uid();s public.saves%rowtype;h crims_economy.l244_pac_board%rowtype;old crims_economy.l238_pac%rowtype;
 e timestamptz;n timestamptz:=clock_timestamp();day_key date:=(n at time zone 'utc')::date;
 before_v jsonb;d jsonb;args jsonb:=jsonb_build_object('amount',p_amount,'item',p_item);rec crims_economy.l232_receipts%rowtype;
 v numeric:=0;stake numeric;profit numeric;cnt int;pr int;outcome jsonb;md int;cost numeric;ret jsonb;
begin
 if u is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_slot is null or p_slot not between 1 and 3 or p_request is null or p_revision is null then raise exception 'CD3_L232_REQUEST';end if;
 if not crims_economy.l238_on() or not exists(select 1 from crims_economy.l231_config where mode='enforce') or not exists(select 1 from crims_economy.l232_config where enabled) then raise exception 'CD3_L232_MAINTENANCE';end if;
 perform pg_advisory_xact_lock(hashtextextended('l232:'||u::text,0));
 select * into s from public.saves where user_id=u and slot=p_slot for update;
 if not found then raise exception 'CD3_L232_NO_SAVE';end if;
 select * into rec from crims_economy.l232_receipts where user_id=u and request_id=p_request;
 if found then
  if rec.slot<>p_slot or rec.action<>p_action or rec.args<>args then raise exception 'CD3_L232_REQUEST_REUSE';end if;
  return jsonb_build_object('duplicate',true,'revision',s.updated_at,'receipt_revision',rec.revision,'outcome',rec.outcome,'data',s.data);
 end if;
 if s.updated_at is distinct from p_revision then raise exception 'CD3_L232_REVISION' using errcode='40001';end if;
 e:=crims_economy.l232_reset_at(u);before_v:=crims_economy.l231_vector(s.data);
 if before_v is null then raise exception 'CD3_L232_INVALID_SAVE';end if;
 d:=s.data::jsonb-'l224journal';pr:=coalesce((d->>'pres')::int,0);
 select * into h from crims_economy.l244_pac_board where user_id=u and slot=p_slot and epoch=e and pres=pr for update;
 if p_action='l244_pac_start' then
  if h.id is not null and not h.done then raise exception 'CD3_L244_HAND_OPEN';end if;
  if p_item not in ('1','3') or p_item is null then raise exception 'CD3_L232_REQUEST';end if;
  if exists(select 1 from crims_economy.l238_pac where user_id=u and epoch=e and done_at is null) then raise exception 'CD3_L244_LEGACY';end if;
  if exists(select 1 from crims_economy.l244_pac_board bh join public.saves ss on ss.user_id=bh.user_id and ss.slot=bh.slot where bh.user_id=u and bh.epoch=e and not bh.done and bh.slot<>p_slot and bh.pres=coalesce((ss.data::jsonb->>'pres')::int,0)) then raise exception 'CD3_L244_HAND_OPEN';end if;
  cost:=crims_economy.l232_amount(p_amount,100,10000);md:=p_item::int;
  perform crims_economy.l238_take(u,e,'pac',false);
  d:=crims_economy.l243_cash(d,'money',-cost);
  insert into crims_economy.l244_pac_board(user_id,slot,epoch,id,pres,start_at,bet,md,board) values(u,p_slot,e,gen_random_uuid(),pr,n,cost,md,crims_economy.l244_deal())
  on conflict(user_id,slot) do update set epoch=excluded.epoch,id=excluded.id,pres=excluded.pres,seq=0,start_at=excluded.start_at,bet=excluded.bet,md=excluded.md,pass=1,paid=0,board=excluded.board,done=false,payout=0 returning * into h;
  outcome:=jsonb_build_object('hand',crims_economy.l244_view(h),'bet',cost);
 elsif p_action='l244_pac_legacy_refund' then
  if p_amount is not null or p_item is not null then raise exception 'CD3_L232_REQUEST';end if;
  select * into old from crims_economy.l238_pac where user_id=u and epoch=e and slot=p_slot and done_at is null for update;
  if not found then raise exception 'CD3_L233_NOT_READY';end if;
  v:=old.paid+old.bet;d:=crims_economy.l243_cash(d,'money',v);
  update crims_economy.l238_pac set done_at=n,cards=0,payout=v where user_id=u and epoch=e;
  outcome:=jsonb_build_object('refund',v,'legacy',true);
 else
  if h.id is null or h.done or p_item is distinct from h.id::text or p_amount is not null then raise exception 'CD3_L244_HAND';end if;
  if p_action='l244_pac_recycle' then
   if jsonb_array_length(h.board->'stock')<>0 or jsonb_array_length(h.board->'waste')=0 then raise exception 'CD3_L244_RECYCLE';end if;
   cost:=greatest(1,round(h.bet*.10*h.pass,2));d:=crims_economy.l243_cash(d,'money',-cost);
   select jsonb_agg(x order by j desc) into ret from jsonb_array_elements(h.board->'waste') with ordinality q(x,j);
   h.board:=h.board||jsonb_build_object('stock',ret,'waste','[]'::jsonb);h.paid:=h.paid+cost;h.pass:=h.pass+1;h.seq:=h.seq+1;
  elsif p_action='l244_pac_end' then
   if n<h.start_at+interval '60 seconds' then raise exception 'CD3_L232_COOLDOWN';end if;
   cnt:=crims_economy.l244_count(h.board);stake:=h.bet+h.paid;
   v:=least(round(h.bet*case when h.md=3 then .20 else .15 end*cnt,2),round(stake*2*cnt/52.0,2));
   insert into crims_economy.l238_profit(user_id,epoch,day,profit) values(u,e,day_key,0) on conflict(user_id,epoch,day) do nothing;
   select pp.profit into profit from crims_economy.l238_profit pp where pp.user_id=u and pp.epoch=e and pp.day=day_key for update;
   v:=least(v,stake+greatest(0,coalesce((select amount from crims_economy.l238_caps where k='pac_profit'),30000)-profit));
   if v>0 then d:=crims_economy.l243_cash(d,'money',v);end if;
   update crims_economy.l238_profit pp set profit=pp.profit+greatest(0,v-stake) where pp.user_id=u and pp.epoch=e and pp.day=day_key;
   h.payout:=v;h.done:=true;h.seq:=h.seq+1;
  elsif p_action='l244_pac_abort' then
   h.done:=true;h.payout:=0;h.seq:=h.seq+1;
  else raise exception 'CD3_L232_ACTION';end if;
  update crims_economy.l244_pac_board set board=h.board,paid=h.paid,pass=h.pass,seq=h.seq,done=h.done,payout=h.payout where user_id=u and slot=p_slot;
  outcome:=jsonb_build_object('hand',crims_economy.l244_view(h),'money',h.payout,'cards',crims_economy.l244_count(h.board),'cost',cost);
 end if;
 -- Common permit/receipt contract; no caller-controlled delta.
 return crims_economy.l238_commit(p_slot,p_request,s,d,before_v,p_action,args,outcome);
end $$;

revoke all on function crims_economy.l244_deal(),crims_economy.l244_count(jsonb),crims_economy.l244_view(crims_economy.l244_pac_board),crims_economy.l244_move_board(jsonb,integer,text),crims_economy.l244_apply(smallint,uuid,timestamptz,text,numeric,text) from public,anon,authenticated;
revoke all on function public.pacience_state(smallint),public.pacience_move(smallint,uuid,integer,text) from public,anon,authenticated;
grant execute on function public.pacience_state(smallint),public.pacience_move(smallint,uuid,integer,text) to authenticated;
