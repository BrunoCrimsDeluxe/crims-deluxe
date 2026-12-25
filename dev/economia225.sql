-- Lote 225: autoridade econômica do servidor. Instalação inativa.
-- Nenhum save é alterado nesta migração. Ativação separada e atômica.
create table crims_economy.l225_config(id boolean primary key check(id), enabled boolean not null default false, activated_at timestamptz);
insert into crims_economy.l225_config(id) values(true);
create table crims_economy.l225_runtime(
 user_id uuid not null, slot smallint not null, day int not null,
 day_start timestamptz not null, opening_net numeric not null,
 opening_vector jsonb not null, last_work timestamptz, last_sleep timestamptz,
 last_action timestamptz, primary key(user_id,slot)
);
create table crims_economy.l225_receipts(
 user_id uuid not null, slot smallint not null, request_id uuid not null,
 at timestamptz not null, action text not null, args jsonb not null,
 day int not null, before_state jsonb not null, after_state jsonb not null,
 result jsonb not null, primary key(user_id,slot,request_id)
);
create table crims_economy.l225_entries(
 id bigint generated always as identity primary key,
 user_id uuid not null, slot smallint not null, request_id uuid not null,
 at timestamptz not null, day int not null, source text not null, kind text not null
 check(kind in ('income','expense','transfer','prize','tax')),
 account text not null check(account in ('money','bank','fii','cdb','loan','carry','ccoin')),
 currency text not null check(currency in ('BRL','CCOIN')),
 balance_before numeric not null,balance_after numeric not null,
 amount numeric generated always as (balance_after-balance_before) stored,
 foreign key(user_id,slot,request_id) references crims_economy.l225_receipts(user_id,slot,request_id) deferrable initially deferred,
 check(balance_before<>balance_after)
);
create index l225_entries_owner_idx on crims_economy.l225_entries(user_id,slot,id desc);
-- Permissão de uso único, privada, vinculada à transação e ao payload exato.
create table crims_economy.l225_permits(
 tx bigint not null, pid int not null, user_id uuid not null, slot smallint not null,
 data jsonb not null, day int not null, lv int not null, money double precision not null,
 stats jsonb, client_ver text not null, primary key(tx,pid,user_id,slot)
);
alter table crims_economy.l225_config enable row level security;
alter table crims_economy.l225_runtime enable row level security;
alter table crims_economy.l225_receipts enable row level security;
alter table crims_economy.l225_entries enable row level security;
alter table crims_economy.l225_permits enable row level security;
revoke all on crims_economy.l225_config,crims_economy.l225_runtime,crims_economy.l225_receipts,crims_economy.l225_entries,crims_economy.l225_permits from public,anon,authenticated;
revoke all on sequence crims_economy.l225_entries_id_seq from public,anon,authenticated;

create function crims_economy.l225_guard() returns trigger language plpgsql security definer set search_path='' as $$
declare p crims_economy.l225_permits%rowtype;
begin
 if not (select enabled from crims_economy.l225_config where id) then
   if tg_op='DELETE' then return old; else return new; end if;
 end if;
 if tg_op<>'UPDATE' then raise exception 'L225: criação/exclusão de saves suspensa durante migração.' using errcode='42501'; end if;
 if new.user_id is distinct from old.user_id or new.slot is distinct from old.slot then raise exception 'L225: identidade imutável.' using errcode='42501';end if;
 select * into p from crims_economy.l225_permits where tx=txid_current() and pid=pg_backend_pid() and user_id=new.user_id and slot=new.slot;
 if not found or new.data::jsonb is distinct from p.data or new.day is distinct from p.day
 or new.lv is distinct from p.lv or new.money is distinct from p.money
 or new.stats is distinct from p.stats or new.client_ver is distinct from p.client_ver then
  raise exception 'L225: apenas alterações calculadas pelo servidor são aceitas.' using errcode='42501';
 end if;
 if tg_name='zzzz_l225_exact' then
  delete from crims_economy.l225_permits where tx=txid_current() and pid=pg_backend_pid() and user_id=new.user_id and slot=new.slot;
 end if;
 return new;
end $$;
revoke all on function crims_economy.l225_guard() from public,anon,authenticated;
create trigger aaaa_l225_exact before insert or update or delete on public.saves for each row execute function crims_economy.l225_guard();
create trigger zzzz_l225_exact before insert or update or delete on public.saves for each row execute function crims_economy.l225_guard();
create function crims_economy.l225_guard_truncate() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if (select enabled from crims_economy.l225_config where id) then raise exception 'L225: truncamento proibido.' using errcode='42501';end if;
 return null;
end $$;
revoke all on function crims_economy.l225_guard_truncate() from public,anon,authenticated;
create trigger l225_no_truncate before truncate on public.saves for each statement execute function crims_economy.l225_guard_truncate();

create function crims_economy.l225_vector(d jsonb,dy int) returns jsonb language plpgsql immutable set search_path='' as $$
declare v jsonb; k text;
begin
 v:=crims_economy.l224_vector(d::text,'{}'::jsonb,dy,'v225');
 if v is null then raise exception 'L225: save precisa de revisão.';end if;
 foreach k in array array['money','bank','fii','cdb','loan','carry','ccoin'] loop
  if crims_economy.safe_num(v->>k) is null or (v->>k)::numeric<0 then raise exception 'L225: saldo necessita revisão.';end if;
 end loop;
 return v;
end $$;
create function crims_economy.l225_net(v jsonb) returns numeric language sql immutable set search_path='' as $$
 select (v->>'money')::numeric+(v->>'bank')::numeric+(v->>'fii')::numeric+(v->>'cdb')::numeric+(v->>'carry')::numeric-(v->>'loan')::numeric
$$;
create function crims_economy.l225_tax(w numeric,g numeric) returns numeric language sql immutable set search_path='' as $$
 select case when w<=20000 or g<=0 then 0 else round(g*(least(greatest(w-20000,0),80000)*.02
 +least(greatest(w-100000,0),900000)*.04
 +least(greatest(w-1000000,0),9000000)*.07
 +least(greatest(w-10000000,0),90000000)*.11
 +greatest(w-100000000,0)*.16)/w) end
$$;
create function crims_economy.l225_rate(n int) returns numeric language sql immutable set search_path='' as $$
 select case n when 3 then .0008 when 7 then .0010 when 14 then .0012 when 30 then .0015 when 60 then .0018 else null end::numeric
$$;
-- Não usa float nem valores enviados como prêmio pelo navegador.
create function crims_economy.l225_entries_add(u uuid,sl smallint,r uuid,tm timestamptz,dy int,src text,typ text,b jsonb,a jsonb)
returns void language sql set search_path='' as $$
 insert into crims_economy.l225_entries(user_id,slot,request_id,at,day,source,kind,account,currency,balance_before,balance_after)
 select u,sl,r,tm,dy,src,typ,k,case when k='ccoin' then 'CCOIN' else 'BRL' end,(b->>k)::numeric,(a->>k)::numeric
 from unnest(array['money','bank','fii','cdb','loan','carry','ccoin']) k where (b->>k)::numeric<>(a->>k)::numeric
$$;
create function crims_economy.l225_numbers_as_text(v jsonb) returns jsonb language sql immutable set search_path='' as $$
 select jsonb_object_agg(key,value#>>'{}') from jsonb_each(v)
$$;
create function crims_economy.l225_status()
returns jsonb language plpgsql security definer set search_path='' as $$
declare s public.saves%rowtype; r crims_economy.l225_runtime%rowtype; d jsonb; v jsonb; c jsonb;
begin
 select to_jsonb(x) into c from crims_economy.l225_config x where id;
 if not coalesce((c->>'enabled')::boolean,false) then return jsonb_build_object('enabled',false);end if;
 if auth.uid() is null then return jsonb_build_object('enabled',true,'authenticated',false);end if;
 select * into s from public.saves where user_id=auth.uid() and slot=1;
 if not found then return jsonb_build_object('enabled',true,'authenticated',true,'has_save',false);end if;
 select * into r from crims_economy.l225_runtime where user_id=s.user_id and slot=s.slot;
 if not found then raise exception 'L225: conta sem abertura validada.';end if;
 d:=s.data::jsonb;v:=crims_economy.l225_vector(d,r.day);
 return jsonb_build_object('enabled',true,'authenticated',true,'has_save',true,'day',r.day,'lv',s.lv,
  'balances',crims_economy.l225_numbers_as_text(v),'opening',crims_economy.l225_numbers_as_text(r.opening_vector),
  'energy',coalesce(d->>'en','0'),'day_start',r.day_start,'server_now',clock_timestamp(),
  'fii_lock',coalesce(d#>>'{fii,lock}','0'),'cdb',coalesce((select jsonb_agg(x||jsonb_build_object('principal',x->>'principal')) from jsonb_array_elements(coalesce(d->'cdb','[]'::jsonb)) x),'[]'::jsonb),
  'next_work',r.last_work+interval '10 seconds','next_sleep',r.last_sleep+interval '60 seconds',
  'pending_days',greatest(0,floor(extract(epoch from (clock_timestamp()-r.day_start))/1200)),
  'activated_at',c->>'activated_at');
end $$;
create function crims_economy.l225_statement()
returns jsonb language sql security definer set search_path='' as $$
 select coalesce(jsonb_agg(to_jsonb(q) order by id desc),'[]'::jsonb) from
 (select id,request_id,at,day,source,kind,account,currency,amount::text,balance_before::text,balance_after::text
 from crims_economy.l225_entries where user_id=auth.uid() and slot=1 order by id desc limit 100) q
$$;

create function crims_economy.l225_action(p_request uuid,p_action text,p_args jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); sl smallint:=1; s public.saves%rowtype; r crims_economy.l225_runtime%rowtype;
 prior crims_economy.l225_receipts%rowtype; d jsonb; initial jsonb; b jsonb; a jsonb;
 tm timestamptz; n numeric; cash numeric; bank numeric; fi numeric; g numeric; due numeric; w numeric; debit numeric;
 act text; args jsonb:=coalesce(p_args,'{}'::jsonb); result jsonb; st jsonb; term int; rate numeric; q jsonb; kept jsonb;
 contract_id text; count_days int; j int; en numeric; err text; principal numeric; cdb_total numeric; vday int;
begin
 if u is null or p_request is null then raise exception 'L225: autenticação e identificador obrigatórios.' using errcode='42501';end if;
 if not (select enabled from crims_economy.l225_config where id) then raise exception 'L225: ainda não ativado.';end if;
 if p_action is null or p_action not in ('sync','deposit','withdraw','work','sleep','fii_apply','fii_redeem','cdb_apply','cdb_redeem') or jsonb_typeof(args)<>'object' or octet_length(args::text)>512 then raise exception 'L225: ação indisponível.';end if;
 if (p_action in ('sync','work','sleep') and args<>'{}'::jsonb)
 or (p_action in ('deposit','withdraw','fii_apply','fii_redeem') and (not args?'amount' or args-'amount'<>'{}'::jsonb))
 or (p_action='cdb_apply' and (not args?'amount' or not args?'term' or args-'amount'-'term'<>'{}'::jsonb))
 or (p_action='cdb_redeem' and (not args?'id' or args-'id'<>'{}'::jsonb)) then raise exception 'L225: parâmetros não autorizados.';end if;
 if args?'amount' and not coalesce(args->>'amount'~'^[0-9]{1,100}(\.[0-9]{1,2})?$',false) then raise exception 'L225: valor inválido.';end if;
 if args?'term' and not coalesce(args->>'term'~'^(3|7|14|30|60)$',false) then raise exception 'L225: prazo inválido.';end if;
 if args?'id' and not coalesce(length(args->>'id') between 1 and 80,false) then raise exception 'L225: contrato inválido.';end if;
 select * into s from public.saves where user_id=u and slot=sl for update;
 if not found then raise exception 'L225: não existe save anterior. Cadastro de novos saves em migração.';end if;
 select * into r from crims_economy.l225_runtime where user_id=u and slot=sl for update;
 if not found then raise exception 'L225: abertura inexistente.';end if;
 select * into prior from crims_economy.l225_receipts where user_id=u and slot=sl and request_id=p_request;
 if found then
  if prior.action<>p_action or prior.args<>args then raise exception 'L225: identificador já utilizado com outros parâmetros.';end if;
  return prior.result;
 end if;
 tm:=clock_timestamp();
 if r.last_action is not null and tm<r.last_action+interval '1 second' then raise exception 'L225: aguarde 1 segundo.';end if;
 d:=s.data::jsonb; initial:=crims_economy.l225_vector(d,r.day);act:=p_action;
 count_days:=greatest(0,least(30,floor(extract(epoch from (tm-r.day_start))/1200)))::int;
 -- Sem relógio do cliente e sem retroagir antes da ativação. Cada dia é apurado uma única vez.
 for j in 1..count_days loop
  r.day:=r.day+1;r.day_start:=r.day_start+interval '1200 seconds';
  b:=crims_economy.l225_vector(d,r.day);
  fi:=(b->>'fii')::numeric;g:=round(fi*.002);
  if g>0 then
   d:=jsonb_set(d,'{bank}',to_jsonb((b->>'bank')::numeric+g));
   d:=jsonb_set(d,'{fii,earned}',to_jsonb(coalesce(crims_economy.safe_num(d#>>'{fii,earned}'),0)+g),true);
   a:=crims_economy.l225_vector(d,r.day);
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,'fii_base_diaria','income',b,a);
  end if;
  if jsonb_typeof(d->'fii')='object' then d:=jsonb_set(d,'{fii,lastPaidDay}',to_jsonb(r.day),true);end if;
  -- CDB: principal devolvido como transferência, juros em lançamento separado.
  for q in select x from jsonb_array_elements(coalesce(d->'cdb','[]'::jsonb)) x loop
   if not coalesce(q->>'maturityDay'~'^[0-9]{1,9}$',false) or (q->>'maturityDay')::int>r.day then continue;end if;
   if not coalesce(q->>'days'~'^(3|7|14|30|60)$',false) then continue;end if;
   term:=(q->>'days')::int;rate:=crims_economy.safe_num(q->>'rate');principal:=crims_economy.safe_num(q->>'principal');
   -- Contratos históricos legítimos mantêm a taxa original conhecida.
   if principal is null or principal<=0 or rate is null or rate not in (crims_economy.l225_rate(term),
       case term when 3 then .0010 when 7 then .0015 when 14 then .0022 when 30 then .0025 when 60 then .0028 end) then continue;end if;
   b:=crims_economy.l225_vector(d,r.day);
   select coalesce(jsonb_agg(x order by i),'[]'::jsonb) into kept from jsonb_array_elements(d->'cdb') with ordinality as t(x,i) where x->>'id' is distinct from q->>'id';
   d:=jsonb_set(d,'{cdb}',kept);d:=jsonb_set(d,'{bank}',to_jsonb((b->>'bank')::numeric+principal));
   a:=crims_economy.l225_vector(d,r.day);
   if (b->>'cdb')::numeric-(a->>'cdb')::numeric<>principal then raise exception 'L225: contrato duplicado, revisão necessária.';end if;
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,'cdb_principal','transfer',b,a);
   g:=round(principal*power(1+rate,term))-principal;
   if g>0 then
    b:=a;d:=jsonb_set(d,'{bank}',to_jsonb((b->>'bank')::numeric+g));a:=crims_economy.l225_vector(d,r.day);
    perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,'cdb_juros','income',b,a);
   end if;
  end loop;
  b:=crims_economy.l225_vector(d,r.day);w:=crims_economy.l225_net(b)+(b->>'loan')::numeric;
  due:=crims_economy.l225_tax(w,greatest(0,crims_economy.l225_net(b)-r.opening_net));
  cash:=(b->>'money')::numeric;bank:=(b->>'bank')::numeric;
  due:=least(due,cash+bank);debit:=least(due,cash);
  if due>0 then
   d:=jsonb_set(d,'{money}',to_jsonb(cash-debit));d:=jsonb_set(d,'{bank}',to_jsonb(bank-(due-debit)));
   a:=crims_economy.l225_vector(d,r.day);
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,'igf_ganho_liquido_diario','tax',b,a);
  end if;
  r.opening_net:=crims_economy.l225_net(crims_economy.l225_vector(d,r.day));
 end loop;
 if tm>=r.day_start+interval '1200 seconds' and act<>'sync' then
  err:='Sincronize os dias pendentes antes de realizar a operação.';act:='sync';
 end if;
 b:=crims_economy.l225_vector(d,r.day);
 cash:=(b->>'money')::numeric;bank:=(b->>'bank')::numeric;fi:=(b->>'fii')::numeric;
 if act in ('deposit','withdraw','fii_apply','fii_redeem','cdb_apply') then n:=(args->>'amount')::numeric;end if;
 if act='deposit' or act='withdraw' then
  if n=0 then n:=case when act='deposit' then cash else bank end;end if;
  if n<=0 or n>(case when act='deposit' then cash else bank end) then err:='Saldo insuficiente.';
  else
   if act='withdraw' then n:=-n;end if;
   d:=jsonb_set(d,'{money}',to_jsonb(cash-n));d:=jsonb_set(d,'{bank}',to_jsonb(bank+n));
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,act,'transfer',b,crims_economy.l225_vector(d,r.day));
  end if;
 elsif act='work' then
  en:=coalesce(crims_economy.safe_num(d->>'en'),0);
  if en<10 or coalesce(crims_economy.safe_num(d->>'jail'),0)>0 or coalesce(crims_economy.safe_num(d->>'hosp'),0)>0 then err:='Trabalho indisponível: energia, prisão ou hospital.';
  elsif r.last_work is not null and tm<r.last_work+interval '10 seconds' then err:='Aguarde o intervalo de trabalho.';
  else
   d:=jsonb_set(d,'{en}',to_jsonb(least(100,en)-10));d:=jsonb_set(d,'{money}',to_jsonb(cash+150));
   r.last_work:=tm;
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,'trabalho_basico','income',b,crims_economy.l225_vector(d,r.day));
  end if;
 elsif act='sleep' then
  if cash<1000 then err:='Dormir custa R$ 1.000 na carteira.';
  elsif r.last_sleep is not null and tm<r.last_sleep+interval '60 seconds' then err:='Aguarde o intervalo de descanso.';
  elsif coalesce(crims_economy.safe_num(d->>'jail'),0)>0 or coalesce(crims_economy.safe_num(d->>'hosp'),0)>0 then err:='Descanso indisponível durante prisão ou hospital.';
  else
   d:=jsonb_set(d,'{money}',to_jsonb(cash-1000));d:=jsonb_set(d,'{en}','100'::jsonb,true);r.last_sleep:=tm;
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,'dormir','expense',b,crims_economy.l225_vector(d,r.day));
  end if;
 elsif act='fii_apply' or act='fii_redeem' then
  if act='fii_apply' and (n<100 or n>bank) then err:='Aplicação mínima R$ 100, limitada ao saldo bancário.';
  elsif act='fii_redeem' and (n<=0 or n>fi or r.day<coalesce(crims_economy.safe_num(d#>>'{fii,lock}'),0)) then err:='Valor indisponível ou Fundo em carência.';
  else
   if jsonb_typeof(d->'fii') is distinct from 'object' then d:=jsonb_set(d,'{fii}',jsonb_build_object('principal',0,'earned',0,'lastPaidDay',r.day),true);end if;
   if act='fii_apply' then d:=jsonb_set(d,'{fii,lock}',to_jsonb(r.day+3),true);else n:=-n;end if;
   d:=jsonb_set(d,'{bank}',to_jsonb(bank-n));d:=jsonb_set(d,'{fii,principal}',to_jsonb(fi+n),true);
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,act,'transfer',b,crims_economy.l225_vector(d,r.day));
  end if;
 elsif act='cdb_apply' then
  term:=(args->>'term')::int;rate:=crims_economy.l225_rate(term);
  if n<100 or n>bank or trunc(n)<>n or jsonb_array_length(coalesce(d->'cdb','[]'::jsonb))>=50 then err:='Aplicação inválida (mínimo R$ 100 inteiros, máximo 50 contratos).';
  else
   d:=jsonb_set(d,'{bank}',to_jsonb(bank-n));
   d:=jsonb_set(d,'{cdb}',coalesce(d->'cdb','[]'::jsonb)||jsonb_build_array(jsonb_build_object('id',p_request::text,'principal',n,'days',term,'rate',rate,'createdDay',r.day,'maturityDay',r.day+term)),true);
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,act,'transfer',b,crims_economy.l225_vector(d,r.day));
  end if;
 elsif act='cdb_redeem' then
  contract_id:=args->>'id';
  select x into q from jsonb_array_elements(coalesce(d->'cdb','[]'::jsonb)) x where x->>'id'=contract_id;
  if not found then err:='Contrato não encontrado.';
  else
   principal:=crims_economy.safe_num(q->>'principal');
   if principal is null or principal<=0 then raise exception 'L225: contrato necessita revisão.';end if;
   select coalesce(jsonb_agg(x order by i),'[]'::jsonb) into kept from jsonb_array_elements(d->'cdb') with ordinality as t(x,i) where x->>'id' is distinct from contract_id;
   d:=jsonb_set(d,'{cdb}',kept);d:=jsonb_set(d,'{bank}',to_jsonb(bank+principal));a:=crims_economy.l225_vector(d,r.day);
   if (b->>'cdb')::numeric-(a->>'cdb')::numeric<>principal then raise exception 'L225: contrato duplicado.';end if;
   perform crims_economy.l225_entries_add(u,sl,p_request,tm,r.day,act,'transfer',b,a);
  end if;
 end if;
 d:=jsonb_set(d-'l224journal','{day}',to_jsonb(r.day),true);
 d:=jsonb_set(d,'{l214ver}','225'::jsonb,true);
 a:=crims_economy.l225_vector(d,r.day);st:=s.stats;
 if crims_economy.safe_num(st->>'nw') is not null then
  st:=jsonb_set(st,'{nw}',to_jsonb((st->>'nw')::numeric+crims_economy.l225_net(a)-crims_economy.l225_net(initial)));
 end if;
 -- Verificação antes da escrita: cada conta deve reconciliar exatamente com lançamentos privados.
 if exists(select 1 from jsonb_each_text(a) as e(k,val)
   where val::numeric-(initial->>k)::numeric is distinct from coalesce((select sum(amount) from crims_economy.l225_entries where user_id=u and slot=sl and request_id=p_request and account=k),0)) then
  raise exception 'L225: divergência contábil; transação revertida.';
 end if;
 result:=jsonb_build_object('request_id',p_request,'ok',err is null,'message',coalesce(err,'Ação processada pelo servidor.'),'day',r.day,'settled_days',count_days,
 'balances',crims_economy.l225_numbers_as_text(a),'verified',true);
 insert into crims_economy.l225_receipts values(u,sl,p_request,tm,p_action,args,r.day,initial,a,result);
 insert into crims_economy.l225_permits values(txid_current(),pg_backend_pid(),u,sl,d,r.day,s.lv,(a->>'money')::double precision,st,'v225');
 update public.saves set data=d::text,day=r.day,money=(a->>'money')::double precision,stats=st,client_ver='v225' where user_id=u and slot=sl;
 if exists(select 1 from crims_economy.l225_permits where tx=txid_current() and pid=pg_backend_pid() and user_id=u and slot=sl) then raise exception 'L225: permissão não consumida.';end if;
 update crims_economy.l225_runtime set day=r.day,day_start=r.day_start,opening_net=r.opening_net,last_work=r.last_work,last_sleep=r.last_sleep,last_action=tm where user_id=u and slot=sl;
 return result;
end $$;
-- Funções privadas: nenhuma chamada direta por jogadores.
revoke all on function crims_economy.l225_vector(jsonb,int),crims_economy.l225_net(jsonb),crims_economy.l225_tax(numeric,numeric),
crims_economy.l225_rate(int),crims_economy.l225_numbers_as_text(jsonb),
crims_economy.l225_entries_add(uuid,smallint,uuid,timestamptz,int,text,text,jsonb,jsonb),
crims_economy.l225_status(),crims_economy.l225_statement(),crims_economy.l225_action(uuid,text,jsonb) from public,anon,authenticated;
-- Wrappers públicos sem SECURITY DEFINER; as funções privadas têm autorização interna.
grant execute on function crims_economy.l225_status() to anon,authenticated;
grant execute on function crims_economy.l225_statement(),crims_economy.l225_action(uuid,text,jsonb) to authenticated;
create function public.l225_status() returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l225_status()$$;
create function public.l225_statement() returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l225_statement()$$;
create function public.l225_action(p_request uuid,p_action text,p_args jsonb default '{}'::jsonb) returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l225_action(p_request,p_action,p_args)$$;
revoke all on function public.l225_status(),public.l225_statement(),public.l225_action(uuid,text,jsonb) from public,anon,authenticated;
grant execute on function public.l225_status() to anon,authenticated;
grant execute on function public.l225_statement(),public.l225_action(uuid,text,jsonb) to authenticated;
