-- Lote 226: instalação consolidada inativa do modo rigoroso (v225 + módulos v226).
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
 stats jsonb, client_ver text not null, op text not null default 'UPDATE' check(op in ('UPDATE','INSERT')), primary key(tx,pid,user_id,slot)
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
 if tg_op='DELETE' then raise exception 'L226: exclusão de saves suspensa durante migração.' using errcode='42501'; end if;
 if tg_op='UPDATE' and (new.user_id is distinct from old.user_id or new.slot is distinct from old.slot) then raise exception 'L225: identidade imutável.' using errcode='42501';end if;
 select * into p from crims_economy.l225_permits where tx=txid_current() and pid=pg_backend_pid() and user_id=new.user_id and slot=new.slot;
 if not found or p.op<>tg_op or new.data::jsonb is distinct from p.data or new.day is distinct from p.day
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
-- Lote 226: módulo servidor, inserido antes da função de ações da v225.
-- Os saldos de abertura e os ativos históricos continuam explicitamente não certificados.
alter table crims_economy.l225_receipts add column evidence jsonb not null default '{}'::jsonb;
alter table crims_economy.l225_entries drop constraint l225_entries_kind_check;
alter table crims_economy.l225_entries add constraint l225_entries_kind_check check(kind in ('income','expense','transfer','prize','tax','refund','reset','conversion'));
create table crims_economy.l226_archive(
 user_id uuid not null,slot smallint not null,request_id uuid not null,at timestamptz not null,
 reason text not null,data jsonb not null,primary key(user_id,slot,request_id)
);
create table crims_economy.l226_blackjack(
 user_id uuid not null,slot smallint not null,hand_id uuid not null,stake numeric not null check(stake>=100),
 player int[] not null,dealer int[] not null,done boolean not null default false,
 message text not null default '',mult numeric,primary key(user_id,slot)
);
alter table crims_economy.l226_archive enable row level security;
alter table crims_economy.l226_blackjack enable row level security;
revoke all on crims_economy.l226_archive,crims_economy.l226_blackjack from public,anon,authenticated;

create table crims_economy.l226_lottery(
 user_id uuid not null,slot smallint not null,draw_at timestamptz not null,jackpot numeric not null,
 tickets int[] not null,drawn int,settled_at timestamptz,primary key(user_id,slot,draw_at)
);
alter table crims_economy.l226_lottery enable row level security;
revoke all on crims_economy.l226_lottery from public,anon,authenticated;

create table crims_economy.l226_factory_jobs(
 user_id uuid not null,slot smallint not null,factory text not null,job_id uuid not null,product text not null,
 units numeric not null check(units>0),due_at timestamptz not null,primary key(user_id,slot,factory)
);
alter table crims_economy.l226_factory_jobs enable row level security;
revoke all on crims_economy.l226_factory_jobs from public,anon,authenticated;

-- Constantes fixas do código v224. Não consulta catálogo do navegador.
create function crims_economy.l226_crimes() returns table(id int,name text,energy int,fail numeric,lo int,hi int,heat int,level int,prestige int)
language sql immutable set search_path='' as $$
 values (0,'Furtar carteira',8,.25,70,140,3,1,0),
 (1,'Assaltar loja',15,.4,290,580,8,2,0),
 (2,'Roubar carro',20,.5,720,1440,12,4,2),
 (3,'Assalto a banco',35,.65,3000,6000,25,8,2),
 (4,'Pichar muro de gangue rival',6,.18,40,110,2,1,2),
 (5,'Golpe do bilhete premiado',12,.35,220,500,6,2,3),
 (6,'Contrabando de cigarros',18,.42,540,1150,9,3,3),
 (7,'Assaltar posto de gasolina',22,.5,900,1870,12,5,3),
 (8,'Clonar cartões',25,.45,1200,2550,10,6,3),
 (9,'Sequestro relâmpago',30,.6,2100,4500,20,7,3),
 (10,'Roubar joalheria',40,.68,4500,9600,28,10,3),
 (11,'Assaltar carro-forte',50,.75,9600,19500,35,14,3)
$$;
create function crims_economy.l226_resources() returns table(id text,name text,units int,rate numeric)
language sql immutable set search_path='' as $$
 values ('sci','Ciência',10000,1::numeric),('fe','Ferro',100,.000008),('si','Silício',100,.0000001),
 ('mg','Magnésio',100,.0000003),('ag','Prata',100,.0000111),('pt','Platina',100,.0000222),
 ('ni','Níquel',100,.0000002),('au','Ouro',100,.0000555)
$$;
create function crims_economy.l226_products() returns table(id text,name text,factory text,price int,cost int,seconds int,factory_base int)
language sql immutable set search_path='' as $$
 values ('lag','Cerveja Lager','br',220,1500,30,20000),('ipa','Cerveja IPA','br',480,3000,45,20000),
 ('sto','Cerveja Stout','br',850,5000,60,20000),('whi','Whisky','whi',1500,10000,90,60000),('vod','Vodka','vod',900,5000,60,25000),
 ('rum','Rum','rum',1100,6500,70,35000),('vin','Vinho','vin',1800,12000,100,45000),
 ('pao','Pão','ff',120,800,25,30000),('mas','Massas','ff',260,2000,40,30000),('car','Carne processada','ff',520,4000,60,30000),('sob','Sobremesas','ff',400,3000,45,30000)
$$;
create function crims_economy.l226_businesses() returns table(id text,name text,price int,base int,idx int)
language sql immutable set search_path='' as $$
 values ('bar','Bar',15000,1200,0),('club','Boate',40000,3800,1),('cas','Cassino',90000,9000,2),
 ('lav','Lavanderia',150000,14000,3),('pad','Padaria',8000,700,4),('res','Restaurante',30000,2800,5),
 ('pos','Posto de gasolina',70000,6000,6),('hot','Hotel',120000,11000,7)
$$;
create function crims_economy.l226_n(v text, fallback numeric default 0) returns numeric language sql immutable set search_path='' as $$
 select coalesce(crims_economy.safe_num(v),fallback)
$$;
create function crims_economy.l226_perk(d jsonb,k text) returns numeric language sql immutable set search_path='' as $$
 select least(greatest(0,crims_economy.l226_n(d->>'pres')),count(*)) from
 jsonb_array_elements_text(case when jsonb_typeof(d->'prk')='array' then d->'prk' else '[]'::jsonb end) v where v=k
$$;
create function crims_economy.l226_ccset(d jsonb,n numeric) returns jsonb language plpgsql immutable set search_path='' as $$
begin
 if n<0 or n<>round(n,12) then raise exception 'L226: CCoin inválida.';end if;
 if jsonb_typeof(d->'l82') is distinct from 'object' then d:=jsonb_set(d,'{l82}','{}'::jsonb,true);end if;
 d:=jsonb_set(d,'{l82,cc}',to_jsonb(n),true);
 return jsonb_set(d,'{l82,ccu}',to_jsonb(trunc(n*1000000000000)::text),true);
end $$;
create function crims_economy.l226_stock(d jsonb,k text) returns numeric language sql immutable set search_path='' as $$
 select greatest(0,trunc(case when k='sci' then case when d#>>'{l40,sp,on}' in ('1','true') then crims_economy.l226_n(d#>>'{l40,sp,sci}') else 0 end else crims_economy.l226_n(d#>>array['l75','wh',k]) end))
$$;
create function crims_economy.l226_xp(d jsonb,x numeric) returns jsonb language plpgsql immutable set search_path='' as $$
declare lv int:=greatest(1,least(999999,crims_economy.l226_n(d->>'lv')))::int; xp numeric:=greatest(0,crims_economy.l226_n(d->>'xp'))+x*(1+.2*crims_economy.l226_perk(d,'xp')); oldlv int:=lv; loops int:=0;
begin
 while xp>=lv*100::numeric and lv<999999 and loops<1000 loop xp:=xp-lv*100::numeric;lv:=lv+1;loops:=loops+1;end loop;
 d:=jsonb_set(d,'{xp}',to_jsonb(xp),true);d:=jsonb_set(d,'{lv}',to_jsonb(lv),true);
 return jsonb_set(d,'{res}',to_jsonb(greatest(0,crims_economy.l226_n(d->>'res'))+10*(lv-oldlv)),true);
end $$;
create function crims_economy.l226_counter(d jsonb,k text,inc int) returns jsonb language plpgsql immutable set search_path='' as $$
begin
 if jsonb_typeof(d->'st') is distinct from 'object' then d:=jsonb_set(d,'{st}','{}'::jsonb,true);end if;
 return jsonb_set(d,array['st',k],to_jsonb(greatest(0,crims_economy.l226_n(d#>>array['st',k]))+inc),true);
end $$;
create function crims_economy.l226_bj_total(hand int[]) returns int language plpgsql immutable set search_path='' as $$
declare n int; t int:=0; ac int:=0;
begin
 foreach n in array hand loop if n=1 then t:=t+11;ac:=ac+1;else t:=t+least(10,n);end if;end loop;
 while t>21 and ac>0 loop t:=t-10;ac:=ac-1;end loop;return t;
end $$;
-- Randomness from PostgreSQL cryptographic UUID generator, not the client or session seed.
create function crims_economy.l226_random() returns numeric language sql volatile set search_path='' as $$
 select (('x'||substr(replace(gen_random_uuid()::text,'-',''),1,8))::bit(32)::bigint)::numeric/4294967296
$$;
create function crims_economy.l226_card() returns int language sql volatile set search_path='' as $$select 1+floor(crims_economy.l226_random()*13)::int$$;
create function crims_economy.l226_pres_mul(p numeric) returns numeric language sql immutable set search_path='' as $$
 select 1+.25*least(greatest(p,0),10)+.05*greatest(0,p-10)
$$;
create function crims_economy.l226_level(d jsonb,k text) returns numeric language sql immutable set search_path='' as $$select greatest(0,trunc(crims_economy.l226_n(d#>>array['biz',k])))$$;
create function crims_economy.l226_biz_base(d jsonb,k text) returns numeric language sql immutable set search_path='' as $$
 select case when n>0 then base*1.5*least(n,20)*power(1.12::numeric,least(n,20))*(1+.03*greatest(0,n-20))*.15 else 0 end
 from crims_economy.l226_businesses() b cross join lateral (select crims_economy.l226_level(d,k) n) x where b.id=k
$$;
create function crims_economy.l226_biz_multiplier(d jsonb,k text,dy int) returns numeric language plpgsql immutable set search_path='' as $$
declare m numeric:=1; i int; hi int:=(dy::bigint*7+3)%8; lo int:=(dy::bigint*5+1)%8; sy record;
begin
 select idx into i from crims_economy.l226_businesses() where id=k;
 if lo=hi then lo:=(lo+1)%8;end if;
 if coalesce(d#>>array['l33','bz','mgr',k],'0') not in ('0','false','null','') then m:=m*1.25;end if;
 if i=hi then m:=m*1.4;end if;if i=lo then m:=m*.8;end if;
 if crims_economy.l226_n(d#>>array['l33','bz','mk',k])>=dy then m:=m*1.5;end if;
 for sy in select * from (values (array['bar','club','cas'],.15::numeric),(array['pad','res','hot'],.15),(array['lav','pos','cas'],.12)) z(ids,bonus) loop
  if k=any(sy.ids) and not exists(select 1 from unnest(sy.ids) a where crims_economy.l226_level(d,a)<=0) then m:=m*(1+sy.bonus);end if;
 end loop;
 return m*(1+.2*crims_economy.l226_perk(d,'biz'));
end $$;
create function crims_economy.l226_income_tax(g numeric) returns numeric language sql immutable set search_path='' as $$
 select greatest(0,case when g<=2428.80 then 0 when g<=2826.65 then g*.075-182.16 when g<=3751.05 then g*.15-394.16 when g<=4664.68 then g*.225-675.49 else g*.275-908.73 end)
$$;
create function crims_economy.l226_flevel(d jsonb,k text) returns numeric language sql immutable set search_path='' as $$
 select greatest(0,trunc(crims_economy.l226_n(case when k in ('br','ff') then d#>>array[k,'l'] else d#>>array['fb',k,'l'] end)))
$$;
create function crims_economy.l226_fset(d jsonb,k text,n numeric) returns jsonb language plpgsql immutable set search_path='' as $$
begin
 if k in ('br','ff') then
  if jsonb_typeof(d->k) is distinct from 'object' then d:=jsonb_set(d,array[k],'{}'::jsonb,true);end if;
  return jsonb_set(d,array[k,'l'],to_jsonb(n),true);
 end if;
 if jsonb_typeof(d->'fb') is distinct from 'object' then d:=jsonb_set(d,'{fb}','{}'::jsonb,true);end if;
 if jsonb_typeof(d#>array['fb',k]) is distinct from 'object' then d:=jsonb_set(d,array['fb',k],'{}'::jsonb,true);end if;
 return jsonb_set(d,array['fb',k,'l'],to_jsonb(n),true);
end $$;
create function crims_economy.l226_capacity(d jsonb) returns numeric language sql immutable set search_path='' as $$
 select 500+250*least(20,greatest(0,trunc(crims_economy.l226_n(d->>'warehouseLevel'))))
$$;
create function crims_economy.l226_factory_settle(d jsonb,u uuid,sl smallint,tm timestamptz) returns jsonb
language plpgsql set search_path='' as $$
declare j crims_economy.l226_factory_jobs%rowtype; stock numeric;
begin
 for j in select * from crims_economy.l226_factory_jobs where user_id=u and slot=sl and due_at<=tm for update loop
  stock:=greatest(0,trunc(crims_economy.l226_n(d#>>array['di',j.product])));
  if stock+j.units>crims_economy.l226_capacity(d) then continue;end if;
  if jsonb_typeof(d->'di') is distinct from 'object' then d:=jsonb_set(d,'{di}','{}'::jsonb,true);end if;
  d:=jsonb_set(d,array['di',j.product],to_jsonb(stock+j.units),true);
  delete from crims_economy.l226_factory_jobs where user_id=u and slot=sl and factory=j.factory;
 end loop;return d;
end $$;
create function crims_economy.l226_lottery_settle(d jsonb,u uuid,sl smallint,r uuid,tm timestamptz,dy int,limit_time timestamptz) returns jsonb
language plpgsql set search_path='' as $$
declare x crims_economy.l226_lottery%rowtype; num int; draw int; g numeric; b jsonb;
begin
 for x in select * from crims_economy.l226_lottery where user_id=u and slot=sl and settled_at is null and draw_at<=limit_time order by draw_at for update loop
  draw:=1+floor(crims_economy.l226_random()*2000)::int;
  foreach num in array x.tickets loop
   g:=case when num=draw then x.jackpot when abs(num-draw)<=10 then 10000 else 0 end;
   if g>0 then b:=crims_economy.l225_vector(d,dy);d:=jsonb_set(d,'{money}',to_jsonb((b->>'money')::numeric+g));perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'loteria_premio','prize',b,crims_economy.l225_vector(d,dy));end if;
  end loop;
  update crims_economy.l226_lottery set drawn=draw,settled_at=tm where user_id=u and slot=sl and draw_at=x.draw_at;
 end loop;
 return d;
end $$;

-- 4 períodos de 300 s em 1200 s; regras de base finais v224, sem multiplicadores externos ainda não migrados.
create function crims_economy.l226_daily(d jsonb,u uuid,sl smallint,r uuid,tm timestamptz,dy int) returns jsonb
language plpgsql set search_path='' as $$
declare br record; b jsonb; a jsonb; gain numeric; gross numeric:=0; total numeric:=0; tax numeric; mult numeric;
begin
 mult:=crims_economy.l226_pres_mul(crims_economy.l226_n(d->>'pres'))*(1+.15*crims_economy.l226_perk(d,'inc'))*(1+least(40,greatest(0,2*crims_economy.l226_n(d->>'ch')))/100);
 -- Negócios apurados individualmente, sem depósitos ou vendas do cliente.
 for br in select * from crims_economy.l226_businesses() loop
  gain:=round(crims_economy.l226_biz_base(d,br.id)*crims_economy.l226_biz_multiplier(d,br.id,dy)*mult*.3*4);
  if gain>0 then
   b:=crims_economy.l225_vector(d,dy);d:=jsonb_set(d,'{money}',to_jsonb((b->>'money')::numeric+gain));a:=crims_economy.l225_vector(d,dy);
   perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'negocio_'||br.id,'income',b,a);total:=total+gain;
  end if;
 end loop;
 -- Territórios, gangues e casas noturnas especiais não entram nesta versão do cálculo.
 tax:=round(crims_economy.l226_income_tax(total/1.2)*1.2);
 if tax>0 then
  b:=crims_economy.l225_vector(d,dy);tax:=least(tax,(b->>'money')::numeric);
  d:=jsonb_set(d,'{money}',to_jsonb((b->>'money')::numeric-tax));
  perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'ir_negocios','tax',b,crims_economy.l225_vector(d,dy));
 end if;
 b:=crims_economy.l225_vector(d,dy);
 select coalesce(sum(least(5,greatest(0,trunc(crims_economy.l226_n(d#>>array['staff',k]))))*150),0) into gain from unnest(array['br','ff','vod','rum','whi','vin']) k;
 gain:=least(gain,(b->>'money')::numeric);
 if gain>0 then d:=jsonb_set(d,'{money}',to_jsonb((b->>'money')::numeric-gain));perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'folha_industrial','expense',b,crims_economy.l225_vector(d,dy));end if;
 b:=crims_economy.l225_vector(d,dy);
 if (b->>'loan')::numeric>0 then
  gain:=least(ceil((b->>'loan')::numeric*1.008),greatest((b->>'loan')::numeric,crims_economy.l226_n(d->>'lv')*40000));
  d:=jsonb_set(d,'{loan}',to_jsonb(gain));perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'juros_divida','expense',b,crims_economy.l225_vector(d,dy));
 end if;
 return d;
end $$;

-- Uma cópia exata do def() original. Gerada localmente a partir do código-fonte.
create function crims_economy.l226_starter(dy int,tm timestamptz) returns jsonb language sql immutable set search_path='' as $$
 select jsonb_set(jsonb_set(jsonb_set('{"money":2000,"bank":0,"stamina":100,"staminaLevel":0,"factoryTab":"production","heatKits":0,"cdb":[],"fii":{"principal":0,"earned":0,"lastPaidDay":1},"loan":0,"warehouseLevel":0,"raw":100,"staff":{"br":0,"ff":0,"vod":0,"rum":0,"whi":0,"vin":0},"contracts":[],"hp":100,"en":100,"hu":100,"th":100,"xp":0,"lv":1,"day":1,"res":0,"heat":0,"jail":0,"hosp":0,"cd":0,"biz":{"bar":0,"club":0,"cas":0,"lav":0,"pad":0,"res":0,"pos":0,"hot":0},"inv":{},"pr":{"doc":1200,"ele":2500,"art":6000,"rel":9000},"w":[],"ew":"","v":[],"ev":"","org":null,"ter":{"cen":1},"mult":1,"pres":0,"stk":{"CrimeTech":{"sh":0,"p":100,"tr":0,"h":[100]},"CasinoCorp":{"sh":0,"p":200,"tr":0,"h":[200]},"BlackMarket":{"sh":0,"p":60,"tr":0,"h":[60]}},"sel":"CrimeTech","st":{"cr":0,"wk":0,"bj":0,"fw":0,"tr":0},"ach":{},"ch":0,"fp":0,"gm":0,"race":null,"raceGarage":{"owned":["Fusca Turbo"],"active":"Fusca Turbo","upgrades":{},"condition":{}},"raceHistory":[],"raceChamp":null,"raceChampHistory":[],"raceTab":"race","raceTeam":{"name":"Equipe Bruno Motorsport","created":false,"drivers":[]},"raceSeasonHistory":[],"underground":{"active":false,"season":0,"startDay":0,"round":0,"total":5,"bet":0,"betOn":"","entries":[],"points":{},"results":[],"finished":false,"champion":""},"raceMgmt":{"drivers":[],"mechanics":0,"facility":0,"sponsor":null,"totalRaces":0,"usedCars":[],"usedMarketDay":0,"adDeal":null,"rivalry":{"team":"","wins":0,"losses":0,"points":0}},"cb":1000,"cm":"","lt":300,"lot":{"pz":1000000,"t":[],"h":[]},"br":{"l":0,"job":null},"fb":{"vod":{"l":0,"job":null},"rum":{"l":0,"job":null},"whi":{"l":0,"job":null},"vin":{"l":0,"job":null}},"di":{},"dp":{"lag":220,"ipa":480,"sto":850,"whi":1500,"vod":900,"rum":1100,"vin":1800,"pao":120,"mas":260,"car":520,"sob":400},"ff":{"l":0,"job":null},"nc":[],"oc":[],"ncd":0,"fs":1000,"ht":{},"clubTeam":null,"darts":{"round":null,"last":null},"bj":null,"football":{"season":1,"events":[],"cups":[],"lastMatch":null,"pendingCup":null,"worldCup":null,"worldCupHistory":[],"clubLeague":null,"cupCd":{},"brCd":0,"mday":{"d":0,"n":0}},"log":["Bem-vindo ao Crims Deluxe 3."],"last":0,"t":0,"tm":0,"tn":0,"news":"Sem notícias."}'::jsonb,'{day}',to_jsonb(dy)),'{last}',to_jsonb(floor(extract(epoch from tm)*1000))),'{fii,lastPaidDay}',to_jsonb(dy))
$$;
-- Evidência econômica não monetária: a origem e consumo de estoques ficam vinculados ao comprovante.
create function crims_economy.l226_evidence(d jsonb) returns jsonb language plpgsql immutable set search_path='' as $$
declare resources jsonb; products jsonb; business jsonb; factories jsonb;
begin
 select jsonb_object_agg(id,crims_economy.l226_stock(d,id)::text) into resources from crims_economy.l226_resources();
 select jsonb_object_agg(id,crims_economy.l226_n(d#>>array['di',id])::text) into products from crims_economy.l226_products();
 select jsonb_object_agg(id,crims_economy.l226_level(d,id)::text) into business from crims_economy.l226_businesses();
 select jsonb_object_agg(k,crims_economy.l226_flevel(d,k)::text) into factories from unnest(array['br','ff','vod','rum','whi','vin']) k;
 return jsonb_build_object('resources',resources,'products',products,'businesses',business,'factories',factories,'raw',coalesce(d->>'raw','0'),
 'lv',coalesce(d->>'lv','1'),'prestige',coalesce(d->>'pres','0'),'energy',coalesce(d->>'en','0'),'stats',coalesce(d->'st','{}'::jsonb),
 'ach',coalesce(d->'ach','{}'::jsonb),'ch',coalesce(d->>'ch','0'),'perks',coalesce(d->'prk','[]'::jsonb));
end $$;
create function crims_economy.l226_game_status(d jsonb,u uuid,sl smallint,dy int) returns jsonb language plpgsql stable set search_path='' as $$
declare h crims_economy.l226_blackjack%rowtype; b jsonb; res jsonb; biz jsonb; cc jsonb; ach jsonb; lottery jsonb; products jsonb; jobs jsonb;
begin
 select * into h from crims_economy.l226_blackjack where user_id=u and slot=sl;
 if found then b:=jsonb_build_object('active',not h.done,'player',h.player,'dealer',case when h.done then to_jsonb(h.dealer) else jsonb_build_array(h.dealer[1]) end,'stake',h.stake::text,'message',h.message);else b:=jsonb_build_object('active',false);end if;
 select jsonb_agg(jsonb_build_object('id',id,'name',name,'stock',crims_economy.l226_stock(d,id)::text,'units',units,'rate',rate::text) order by id) into res from crims_economy.l226_resources();
 select jsonb_agg(jsonb_build_object('id',id,'name',name,'level',crims_economy.l226_level(d,id)::text,'next_cost',
 case when crims_economy.l226_level(d,id)<20 then floor(price*power(1.7::numeric,crims_economy.l226_level(d,id))*.65)::text else greatest(10,(crims_economy.l226_level(d,id)-18)*5)::text end,'currency',case when crims_economy.l226_level(d,id)<20 then 'BRL' else 'CCOIN' end) order by idx) into biz from crims_economy.l226_businesses();
 select jsonb_build_object('draw_at',draw_at,'jackpot',jackpot::text,'tickets',tickets,'drawn',drawn,'settled_at',settled_at) into lottery from crims_economy.l226_lottery where user_id=u and slot=sl order by draw_at desc limit 1;
 select jsonb_agg(jsonb_build_object('id',id,'name',name,'factory',factory,'price',price,'stock',crims_economy.l226_n(d#>>array['di',id])::text,'level',crims_economy.l226_flevel(d,factory)::text,'cost',cost) order by id) into products from crims_economy.l226_products();
 select coalesce(jsonb_agg(jsonb_build_object('factory',factory,'product',product,'units',units::text,'due_at',due_at)),'[]') into jobs from crims_economy.l226_factory_jobs where user_id=u and slot=sl;
 return jsonb_build_object('products',products,'factory_jobs',jobs,'raw',coalesce(d->>'raw','0'),'capacity',crims_economy.l226_capacity(d)::text,'lottery',lottery,'prestige',coalesce(d->>'pres','0'),'respect',coalesce(d->>'res','0'),'jail',coalesce(d->>'jail','0'),'hospital',coalesce(d->>'hosp','0'),'hunger',coalesce(d->>'hu','0'),'thirst',coalesce(d->>'th','0'),
 'heat',coalesce(d->>'heat','0'),'crimes',(select jsonb_agg(to_jsonb(x) order by id) from crims_economy.l226_crimes() x),
 'resources',res,'businesses',biz,'blackjack',b,'perks',coalesce(d->'prk','[]'::jsonb),'perk_options',coalesce(d#>'{l8,prkPend}','[]'::jsonb),
 'ach',coalesce(d->'ach','{}'::jsonb),'story',coalesce(d->>'ch','0'),'stats',coalesce(d->'st','{}'::jsonb));
end $$;

create function crims_economy.l226_dispatch(d jsonb,u uuid,sl smallint,r uuid,tm timestamptz,dy int,act text,args jsonb) returns jsonb
language plpgsql set search_path='' as $$
declare b jsonb:=crims_economy.l225_vector(d,dy); a jsonb; old jsonb; err text; msg text:='Ação processada pelo servidor.';
 cash numeric:=(b->>'money')::numeric; cc numeric:=(b->>'ccoin')::numeric; en numeric:=crims_economy.l226_n(d->>'en'); p numeric:=crims_economy.l226_n(d->>'pres');
 c record; k text; n numeric; stock numeric; q numeric; gain numeric; fee numeric; level numeric; hp numeric; probability numeric; heat numeric; v numeric; src text; typ text; countcar numeric; bet numeric; h crims_economy.l226_blackjack%rowtype;
 lot crims_economy.l226_lottery%rowtype; drawtime timestamptz; paymult numeric; pt int; dt int; cards jsonb; options jsonb; kept jsonb; idx int; prize numeric; req boolean; perm text; job crims_economy.l226_factory_jobs%rowtype;
begin
 case act
 when 'crime' then
  select * into c from crims_economy.l226_crimes() where id=(args->>'id')::int;
  if not found then err:='Crime indisponível.';
  elsif crims_economy.l226_n(d->>'lv')<c.level or p<c.prestige then err:='Nível ou prestígio insuficiente.';
  elsif en<c.energy or crims_economy.l226_n(d->>'jail')>0 or crims_economy.l226_n(d->>'hosp')>0 or crims_economy.l226_n(d->>'hu')<=0 or crims_economy.l226_n(d->>'th')<=0 then err:='Energia, saúde, fome ou sede insuficiente.';
  elsif d#>>'{l26,car}'='cop' or coalesce(d#>>'{l23,cop,on}','0') in ('1','true') or coalesce(d#>>'{l23,mil,on}','0') in ('1','true') then err:='Carreira de polícia/exército bloqueia crimes.';
  else
   countcar:=case when crims_economy.l226_n(d#>>'{l226car,day}')=dy then crims_economy.l226_n(d#>>'{l226car,count}') else 0 end;
   -- Considerar também roubos anteriores no dia de abertura.
   if crims_economy.l226_n(d#>>'{l38,rc,d}')=dy then countcar:=greatest(countcar,crims_economy.l226_n(d#>>'{l38,rc,n}'));end if;
   if c.id=2 and countcar>=10 then err:='Limite diário de 10 roubos de carro.';
   else
    if c.id=2 then d:=jsonb_set(d,'{l226car}',jsonb_build_object('day',dy,'count',countcar+1),true);end if;
    d:=jsonb_set(d,'{en}',to_jsonb(en-c.energy));d:=crims_economy.l226_counter(d,'cr',1);
    v:=least(25,floor(sqrt(greatest(0,crims_economy.l226_n(d->>'fp'))/5)))*2+greatest(0,crims_economy.l226_n(d->>'res'))/10+greatest(1,crims_economy.l226_n(d->>'lv'))*2;
    probability:=least(.92,greatest(0,1-c.fail+v/300));
    heat:=greatest(0,least(100,crims_economy.l226_n(d->>'heat')));
    if crims_economy.l226_random()<probability then
      n:=1+least(10,greatest(0,crims_economy.l226_n(d#>>'{l7,combo}')));
      if jsonb_typeof(d->'l7') is distinct from 'object' then d:=jsonb_set(d,'{l7}','{}'::jsonb,true);end if;
      d:=jsonb_set(d,'{l7,combo}',to_jsonb(n),true);
      gain:=round((c.lo+floor(crims_economy.l226_random()*(c.hi-c.lo+1)))*(1+.1*(n-1))*(1+.15*crims_economy.l226_perk(d,'crime')));
      d:=jsonb_set(d,'{money}',to_jsonb(cash+gain));d:=jsonb_set(d,'{heat}',to_jsonb(least(100,heat+c.heat*.4)));
      d:=jsonb_set(d,'{res}',to_jsonb(greatest(0,crims_economy.l226_n(d->>'res'))+2));
      d:=crims_economy.l226_xp(d,c.energy*2);src:='crime_'||c.id;typ:='income';msg:='Crime bem-sucedido: R$ '||gain::text;
    else
      heat:=least(100,heat+c.heat*.2);d:=jsonb_set(d,'{heat}',to_jsonb(heat));
      if jsonb_typeof(d->'l7')='object' then d:=jsonb_set(d,'{l7,combo}','0'::jsonb,true);end if;
      if crims_economy.l226_random()<.3+heat/150 then
       fee:=least(cash,500+heat*30);d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));d:=jsonb_set(d,'{jail}',to_jsonb(15+heat*.5));
       src:='crime_multa';typ:='expense';msg:='Preso. Multa de R$ '||fee::text;
      else hp:=greatest(0,crims_economy.l226_n(d->>'hp')-(15+floor(crims_economy.l226_random()*21)));
       d:=jsonb_set(d,'{hp}',to_jsonb(hp));if hp<=0 then d:=jsonb_set(d,'{hosp}','60'::jsonb,true);end if;msg:='Crime falhou.';
      end if;
    end if;
   end if;
  end if;
 when 'eat' then
  k:=args->>'id';fee:=case k when 'food' then 50 when 'water' then 20 when 'drink' then 100 else null end;
  if fee is null or cash<fee then err:='Saldo insuficiente ou item inválido.';
  else perm:=case k when 'food' then 'hu' when 'water' then 'th' else 'en' end;d:=jsonb_set(d,array[perm],to_jsonb(least(100,crims_economy.l226_n(d->>perm)+case when k='drink' then 10 else 30 end)),true);d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));src:='consumo_'||k;typ:='expense';end if;
 when 'heal' then
  if cash<1000 then err:='Saldo insuficiente para atendimento.';
  else d:=jsonb_set(d,'{money}',to_jsonb(cash-1000));d:=jsonb_set(d,'{hp}',to_jsonb(least(100,crims_economy.l226_n(d->>'hp')+50)));src:='atendimento';typ:='expense';end if;
 when 'bail' then
  n:=crims_economy.l226_n(d->>'jail');fee:=ceil(n)*60;
  if n<=0 or cash<fee then err:='Não está preso ou saldo insuficiente.';
  else d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));d:=jsonb_set(d,'{jail}','0'::jsonb);d:=jsonb_set(d,'{heat}',to_jsonb(crims_economy.l226_n(d->>'heat')*.7));src:='fianca';typ:='expense';end if;
 when 'cc_exchange' then
  k:=args->>'id';select * into c from crims_economy.l226_resources() where id=k;
  if not found then err:='Recurso inválido.';
  else
   stock:=crims_economy.l226_stock(d,k);n:=case when args->>'lots'='max' then floor(stock/c.units) else (args->>'lots')::numeric end;
   if n<1 or stock<n*c.units then err:='Estoque insuficiente.';
   -- Limite por requisição, não muda cotação nem descarta estoque. Valores excepcionais exigem fracionamento.
   elsif n>10000 then err:='Limite de 10.000 lotes por operação; selecione uma quantidade menor.';
   else
    q:=n*c.units;gain:=n*c.rate;
    if k='sci' then d:=jsonb_set(d,'{l40,sp,sci}',to_jsonb(stock-q));else d:=jsonb_set(d,array['l75','wh',k],to_jsonb(stock-q));end if;
    d:=crims_economy.l226_ccset(d,cc+gain);
    d:=jsonb_set(d,'{l82,tot}',to_jsonb(crims_economy.l226_n(d#>>'{l82,tot}')+gain),true);
    d:=jsonb_set(d,'{l82,last}',jsonb_build_object('k',k,'q',q,'cc',gain,'t',dy),true);
    src:='cambio_'||k;typ:='conversion';msg:='Recursos debitados. CCoin creditada: '||gain::text;
   end if;
  end if;
 when 'biz_up' then
  k:=args->>'id';select * into c from crims_economy.l226_businesses() where id=k;
  if not found then err:='Negócio inválido.';
  else level:=crims_economy.l226_level(d,k);
   if level>=10000 then err:='Nível máximo de segurança atingido.';
   elsif level<20 then
    fee:=floor(c.price*power(1.7::numeric,level)*.65);
    if cash<fee then err:='Saldo insuficiente.';else d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));src:='melhoria_'||k;typ:='expense';end if;
   else
    fee:=greatest(10,(level-18)*5);
    if cc<fee then err:='CCoin insuficiente.';else d:=crims_economy.l226_ccset(d,cc-fee);src:='melhoria_vip_'||k;typ:='expense';end if;
   end if;
   if err is null then if jsonb_typeof(d->'biz') is distinct from 'object' then d:=jsonb_set(d,'{biz}','{}'::jsonb,true);end if;d:=jsonb_set(d,array['biz',k],to_jsonb(level+1),true);end if;
  end if;
 when 'factory_build','factory_start','dist_buy','dist_sell' then
  k:=args->>'id';select * into c from crims_economy.l226_products() where id=k;
  if not found then err:='Produto inválido.';
  elsif p<3 then err:='Fábricas e distribuição liberam com 3 prestígios.';
  else
   stock:=greatest(0,trunc(crims_economy.l226_n(d#>>array['di',k])));level:=crims_economy.l226_flevel(d,c.factory);
   if act='factory_build' then
    if level>=10000 then err:='Nível máximo de segurança.';
    elsif level<20 then fee:=round(c.factory_base*.6*power(1.45::numeric,level));
     if cash<fee then err:='Saldo insuficiente.';else d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));src:='fabrica_melhoria_'||c.factory;typ:='expense';end if;
    else fee:=greatest(10,(level-18)*5);
     if cc<fee then err:='CCoin insuficiente.';else d:=crims_economy.l226_ccset(d,cc-fee);src:='fabrica_vip_'||c.factory;typ:='expense';end if;
    end if;
    if err is null then d:=crims_economy.l226_fset(d,c.factory,level+1);end if;
   elsif act='factory_start' then
    if level<1 then err:='Construa a fábrica primeiro.';
    elsif exists(select 1 from crims_economy.l226_factory_jobs where user_id=u and slot=sl and factory=c.factory) then err:='Já existe lote em produção.';
    elsif stock+10*level>crims_economy.l226_capacity(d) then err:='Armazém sem capacidade.';
    elsif crims_economy.l226_n(d->>'raw')<level or cash<c.cost then err:='Matéria-prima ou dinheiro insuficiente.';
    else
     d:=jsonb_set(d,'{money}',to_jsonb(cash-c.cost));d:=jsonb_set(d,'{raw}',to_jsonb(crims_economy.l226_n(d->>'raw')-level),true);
     n:=greatest(10,round(c.seconds/(1+.08*(level-1))/(1+.05*least(5,greatest(0,crims_economy.l226_n(d#>>array['staff',c.factory]))))));
     insert into crims_economy.l226_factory_jobs values(u,sl,c.factory,r,k,10*level,tm+n*interval '1 second');src:='fabrica_producao_'||k;typ:='expense';msg:='Lote de '||(10*level)::text||' unidades iniciado no servidor.';
    end if;
   elsif act='dist_buy' or act='dist_sell' then
    n:=case when args->>'quantity'='all' then case when act='dist_sell' then stock else greatest(0,least(floor(cash/c.price),crims_economy.l226_capacity(d)-stock)) end else (args->>'quantity')::numeric end;
    if n<1 then err:='Quantidade indisponível.';
    elsif act='dist_buy' and (stock+n>crims_economy.l226_capacity(d) or cash<n*c.price) then err:='Saldo ou capacidade insuficiente.';
    elsif act='dist_sell' and (stock<n or stock>crims_economy.l226_capacity(d)) then err:='Estoque insuficiente ou acima da capacidade; solicite auditoria.';
    else
     if jsonb_typeof(d->'di') is distinct from 'object' then d:=jsonb_set(d,'{di}','{}'::jsonb,true);end if;
     if act='dist_buy' then d:=jsonb_set(d,'{money}',to_jsonb(cash-n*c.price));d:=jsonb_set(d,array['di',k],to_jsonb(stock+n),true);src:='distribuidora_compra_'||k;typ:='expense';
     else gain:=round(round(c.price*.85)*n*(1+.15*crims_economy.l226_perk(d,'fab')));d:=jsonb_set(d,'{money}',to_jsonb(cash+gain));d:=jsonb_set(d,array['di',k],to_jsonb(stock-n),true);src:='distribuidora_venda_'||k;typ:='income';end if;
    end if;
   end if;
  end if;
 when 'factory_raw' then
  if p<3 or cash<1000 or crims_economy.l226_n(d->>'raw')+20>1000000 then err:='Compra de insumos indisponível.';
  else d:=jsonb_set(d,'{money}',to_jsonb(cash-1000));d:=jsonb_set(d,'{raw}',to_jsonb(crims_economy.l226_n(d->>'raw')+20),true);src:='compra_insumos';typ:='expense';end if;
 when 'warehouse_up' then
  level:=greatest(0,trunc(crims_economy.l226_n(d->>'warehouseLevel')));fee:=round(25000*power(1.7::numeric,least(20,level)));
  if p<3 or level>=20 or cash<fee then err:='Armazém no limite ou saldo insuficiente.';
  else d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));d:=jsonb_set(d,'{warehouseLevel}',to_jsonb(level+1),true);src:='armazem_melhoria';typ:='expense';end if;
 when 'bank_loan' then
  n:=(b->>'loan')::numeric;
  if n+10000>crims_economy.l226_n(d->>'lv')*20000 then err:='Limite de crédito atingido.';
  else d:=jsonb_set(d,'{money}',to_jsonb(cash+10000));d:=jsonb_set(d,'{loan}',to_jsonb(n+10000),true);src:='emprestimo_principal';typ:='transfer';end if;
 when 'bank_repay' then
  n:=(b->>'loan')::numeric;stock:=(b->>'bank')::numeric;fee:=least(n,cash);q:=least(n-fee,stock);
  if fee+q<=0 then err:='Não há saldo ou dívida para pagar.';
  else d:=jsonb_set(d,'{money}',to_jsonb(cash-fee));d:=jsonb_set(d,'{bank}',to_jsonb(stock-q));d:=jsonb_set(d,'{loan}',to_jsonb(n-fee-q));src:='amortizacao_divida';typ:='transfer';end if;
 when 'lottery_buy' then
  drawtime:=to_timestamp((floor(extract(epoch from tm)/300)+1)*300);
  select * into lot from crims_economy.l226_lottery where user_id=u and slot=sl and draw_at=drawtime for update;
  if not found then lot.user_id:=u;lot.slot:=sl;lot.draw_at:=drawtime;lot.tickets:='{}'::int[];
    lot.jackpot:=least((1+floor(crims_economy.l226_random()*10))*1000000,least(10000000,greatest(500000,crims_economy.l226_n(d->>'lv')*200000)));
  end if;
  if cash<5000 then err:='Bilhete custa R$ 5.000.';
  elsif cardinality(lot.tickets)>=10 then err:='Máximo de 10 bilhetes por sorteio.';
  else
   if args->>'id'='random' then
    select num into idx from generate_series(1,2000) num where not num=any(lot.tickets) order by crims_economy.l226_random() limit 1;
   else idx:=(args->>'id')::int;end if;
   if idx not between 1 and 2000 or idx=any(lot.tickets) then err:='Número inválido ou repetido.';
   else
    lot.tickets:=array_append(lot.tickets,idx);
    insert into crims_economy.l226_lottery(user_id,slot,draw_at,jackpot,tickets) values(u,sl,drawtime,lot.jackpot,lot.tickets)
     on conflict(user_id,slot,draw_at) do update set tickets=excluded.tickets;
    d:=jsonb_set(d,'{money}',to_jsonb(cash-5000));src:='loteria_bilhete';typ:='expense';msg:='Bilhete de número '||idx||' adquirido.';
   end if;
  end if;
 when 'bj_start','bj_hit','bj_stand','bj_double' then
  select * into h from crims_economy.l226_blackjack where user_id=u and slot=sl for update;
  if act='bj_start' then
   bet:=(args->>'amount')::numeric;
   if found and not h.done then err:='Já existe mão em andamento.';
   elsif bet<100 or bet>cash or bet>1000000 or trunc(bet)<>bet then err:='Aposta entre R$ 100 e R$ 1.000.000 inteiros, limitada à carteira.';
   else
    d:=jsonb_set(d,'{money}',to_jsonb(cash-bet));
    perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'blackjack_aposta','expense',b,crims_economy.l225_vector(d,dy));b:=crims_economy.l225_vector(d,dy);
    h.user_id:=u;h.slot:=sl;h.hand_id:=r;h.stake:=bet;h.player:=array[crims_economy.l226_card(),crims_economy.l226_card()];h.dealer:=array[crims_economy.l226_card(),crims_economy.l226_card()];h.done:=false;h.message:='Mão iniciada.';h.mult:=null;
    if crims_economy.l226_bj_total(h.player)=21 then act:='bj_stand';end if;
   end if;
  elsif not found or h.done then err:='Não existe mão em andamento.';
  elsif act='bj_double' then
   if cardinality(h.player)<>2 or cash<h.stake or h.stake>500000 then err:='Não é possível dobrar.';
   else d:=jsonb_set(d,'{money}',to_jsonb(cash-h.stake));
    perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'blackjack_dobrar','expense',b,crims_economy.l225_vector(d,dy));b:=crims_economy.l225_vector(d,dy);
    h.stake:=h.stake*2;h.player:=array_append(h.player,crims_economy.l226_card());act:='bj_stand';end if;
  elsif act='bj_hit' then h.player:=array_append(h.player,crims_economy.l226_card());
  end if;
  if err is null then
   pt:=crims_economy.l226_bj_total(h.player);
   if pt>21 then paymult:=0;
   elsif act='bj_stand' then
    while crims_economy.l226_bj_total(h.dealer)<17 loop h.dealer:=array_append(h.dealer,crims_economy.l226_card());end loop;
    dt:=crims_economy.l226_bj_total(h.dealer);
    paymult:=case when dt>21 or pt>dt then case when pt=21 and cardinality(h.player)=2 then 2.5 else 2 end when pt=dt then 1 else 0 end;
   end if;
   if paymult is not null then
    h.done:=true;h.mult:=paymult;
    if paymult>=1 then
     d:=jsonb_set(d,'{money}',to_jsonb((b->>'money')::numeric+h.stake));
     perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'blackjack_devolucao','refund',b,crims_economy.l225_vector(d,dy));b:=crims_economy.l225_vector(d,dy);
    end if;
    if paymult>1 then gain:=h.stake*(paymult-1);d:=jsonb_set(d,'{money}',to_jsonb((b->>'money')::numeric+gain));
     perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'blackjack_premio','prize',b,crims_economy.l225_vector(d,dy));b:=crims_economy.l225_vector(d,dy);
     d:=crims_economy.l226_counter(d,'bj',1);h.message:='Vitória. Prêmio líquido: R$ '||gain::text;
    elsif paymult=1 then h.message:='Empate. Aposta devolvida.';else h.message:='Aposta perdida.';end if;
   else h.message:='Mão em andamento.';end if;
   insert into crims_economy.l226_blackjack values(h.user_id,h.slot,h.hand_id,h.stake,h.player,h.dealer,h.done,h.message,h.mult)
   on conflict(user_id,slot) do update set hand_id=excluded.hand_id,stake=excluded.stake,player=excluded.player,dealer=excluded.dealer,done=excluded.done,message=excluded.message,mult=excluded.mult;
   msg:=h.message;
  end if;
 when 'achievement' then
  idx:=(args->>'id')::int;
  -- Índices originais de ACH. Outros índices ficam suspensos até verificar suas próprias mecânicas.
  req:=case idx when 0 then crims_economy.l226_n(d#>>'{st,cr}')>=1 and exists(select 1 from crims_economy.l225_receipts where user_id=u and slot=sl and action='crime' and result->>'ok'='true')
  when 1 then crims_economy.l226_n(d#>>'{st,cr}')>=25 and (select count(*) from crims_economy.l225_receipts where user_id=u and slot=sl and action='crime' and result->>'ok'='true')>=25
  when 2 then crims_economy.l226_n(d->>'lv')>=5 and exists(select 1 from crims_economy.l225_receipts where user_id=u and slot=sl and crims_economy.l226_n(result->>'lv_before')<5 and crims_economy.l226_n(result->>'lv_after')>=5)
  when 3 then crims_economy.l226_n(d->>'lv')>=10 and exists(select 1 from crims_economy.l225_receipts where user_id=u and slot=sl and crims_economy.l226_n(result->>'lv_before')<10 and crims_economy.l226_n(result->>'lv_after')>=10)
  when 4 then crims_economy.l226_level(d,'bar')>=1 when 8 then crims_economy.l225_net(b)>=1000000
  when 9 then crims_economy.l226_n(d#>>'{st,bj}')>=5 and (select count(*) from crims_economy.l225_entries where user_id=u and slot=sl and source='blackjack_premio')>=5 else false end;
  prize:=case idx when 0 then 300 when 1 then 3000 when 2 then 1500 when 3 then 7500 when 4 then 0 when 8 then 0 when 9 then 1500 else null end;
  if not req or prize is null or coalesce(d#>>array['ach',idx::text],'0') not in ('0','false','') then err:='Meta indisponível ou já recebida.';
  else
   if jsonb_typeof(d->'ach') is distinct from 'object' then d:=jsonb_set(d,'{ach}','{}'::jsonb,true);end if;
   d:=jsonb_set(d,array['ach',idx::text],'1'::jsonb,true);d:=jsonb_set(d,'{money}',to_jsonb(cash+prize));d:=jsonb_set(d,'{res}',to_jsonb(crims_economy.l226_n(d->>'res')+20));src:='meta_'||idx;typ:='prize';
  end if;
 when 'story_claim' then
  idx:=crims_economy.l226_n(d->>'ch')::int;
  -- A história é progressiva; o jogador não escolhe um capítulo nem o valor.
  req:=case idx when 0 then crims_economy.l226_n(d#>>'{st,wk}')>=3 and (select count(*) from crims_economy.l225_receipts where user_id=u and slot=sl and action='work' and result->>'ok'='true')>=3
  when 1 then crims_economy.l226_n(d#>>'{st,cr}')>=5 and (select count(*) from crims_economy.l225_receipts where user_id=u and slot=sl and action='crime' and result->>'ok'='true')>=5
  when 2 then crims_economy.l226_n(d->>'lv')>=4 and exists(select 1 from crims_economy.l225_receipts where user_id=u and slot=sl and crims_economy.l226_n(result->>'lv_before')<4 and crims_economy.l226_n(result->>'lv_after')>=4)
  when 3 then crims_economy.l226_level(d,'bar')>=1 and exists(select 1 from crims_economy.l225_entries where user_id=u and slot=sl and source in ('melhoria_bar','melhoria_vip_bar'))
  else false end;
  prize:=case idx when 0 then 5000 when 1 then 10000 when 2 then 20000 when 3 then 50000 else null end;
  if not req or prize is null then err:='Capítulo não cumprido ou ainda em migração.';
  else d:=jsonb_set(d,'{ch}',to_jsonb(idx+1));d:=jsonb_set(d,'{money}',to_jsonb(cash+prize));d:=jsonb_set(d,'{res}',to_jsonb(crims_economy.l226_n(d->>'res')+25+10*idx));
   d:=crims_economy.l226_xp(d,round(crims_economy.l226_n(d->>'lv')*100*(.5+.1*idx)));d:=jsonb_set(d,'{hp}','100'::jsonb);d:=jsonb_set(d,'{en}','100'::jsonb);src:='historia_'||idx;typ:='prize';end if;
 when 'prestige' then
  if args->>'confirm'<>'PRESTIGIO' then err:='Confirmação obrigatória.';
  elsif crims_economy.l225_net(b)<1000000 then err:='Patrimônio financeiro mínimo: R$ 1 milhão.';
  elsif (b->>'loan')::numeric>0 then err:='Quite sua dívida antes de dar prestígio.';
  elsif exists(select 1 from crims_economy.l226_blackjack where user_id=u and slot=sl and not done) then err:='Finalize a mão de blackjack primeiro.';
  elsif exists(select 1 from crims_economy.l226_lottery where user_id=u and slot=sl and settled_at is null) then err:='Aguarde o sorteio da loteria antes do prestígio.';
  elsif exists(select 1 from crims_economy.l226_factory_jobs where user_id=u and slot=sl) then err:='Conclua os lotes industriais antes do prestígio.';
  else
   old:=d;insert into crims_economy.l226_archive values(u,sl,r,tm,'prestigio',old);
   d:=crims_economy.l226_starter(dy,tm);d:=jsonb_set(d,'{money}','0'::jsonb);
   foreach perm in array array['ch','fp','mult','ach','prk','l82','rpg','relics','oasis','l53a','l51r','l86z','l59u','l168c','l226car'] loop
    if old?perm then d:=jsonb_set(d,array[perm],old->perm,true);end if;
   end loop;
   -- Recibos que não podem reaparecer após novo prestígio.
   if jsonb_typeof(old#>'{l48,ap}')='array' then d:=jsonb_set(d,'{l48}',jsonb_build_object('ap',old#>'{l48,ap}','news','[]'::jsonb,'unseen',0),true);end if;
   if old#>'{l39,ma,l71}' is not null then d:=jsonb_set(d,'{l39}',jsonb_build_object('ma',jsonb_build_object('l71',jsonb_build_object('got',coalesce(old#>'{l39,ma,l71,got}','{}'::jsonb),'paid',coalesce(old#>'{l39,ma,l71,paid}','{}'::jsonb)))),true);end if;
   d:=jsonb_set(d,'{pres}',to_jsonb(p+1));d:=jsonb_set(d,'{mult}',coalesce(old->'mult','1'::jsonb));
   select jsonb_agg(x) into options from (select x from unnest(array['inc','xp','crime','fab','en','gang','biz','fii','imv','club']) x order by crims_economy.l226_random() limit 3) q;
   d:=jsonb_set(d,'{l8}',jsonb_build_object('prkPend',options),true);
   -- O reset e a verba inicial são movimentos distintos. Nunca bônus em dinheiro por prestígio anterior.
   perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'prestigio_reset','reset',b,crims_economy.l225_vector(d,dy));b:=crims_economy.l225_vector(d,dy);
   d:=jsonb_set(d,'{money}','2000'::jsonb);
   perform crims_economy.l225_entries_add(u,sl,r,tm,dy,'prestigio_abertura','reset',b,crims_economy.l225_vector(d,dy));b:=crims_economy.l225_vector(d,dy);
   msg:='Prestígio concluído. R$ 2.000 iniciais; nenhuma recompensa monetária adicional.';
  end if;
 when 'perk_pick' then
  k:=args->>'id';
  if k not in ('inc','xp','crime','fab','en','gang','biz','fii','imv','club') or jsonb_typeof(d#>'{l8,prkPend}') is distinct from 'array' or not (d#>'{l8,prkPend}' ? k) then err:='Bônus inválido ou já escolhido.';
  else d:=jsonb_set(d,'{prk}',coalesce(d->'prk','[]'::jsonb)||to_jsonb(k),true);d:=jsonb_set(d,'{l8,prkPend}','[]'::jsonb);end if;
 else err:='Módulo ainda não migrado.';
 end case;
 if src is not null then perform crims_economy.l225_entries_add(u,sl,r,tm,dy,src,typ,b,crims_economy.l225_vector(d,dy));end if;
 return jsonb_build_object('data',d,'error',err,'message',msg);
end $$;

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
  'activated_at',c->>'activated_at','game',crims_economy.l226_game_status(d,s.user_id,s.slot,r.day));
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
 contract_id text; report jsonb; detail_msg text; elapsed numeric; newlv int; count_days int; j int; en numeric; err text; principal numeric; cdb_total numeric; vday int;
begin
 if u is null or p_request is null then raise exception 'L225: autenticação e identificador obrigatórios.' using errcode='42501';end if;
 if not (select enabled from crims_economy.l225_config where id) then raise exception 'L225: ainda não ativado.';end if;
 if p_action is null or p_action not in ('sync','deposit','withdraw','work','sleep','fii_apply','fii_redeem','cdb_apply','cdb_redeem','crime','eat','heal','bail','cc_exchange','biz_up','bj_start','bj_hit','bj_stand','bj_double','achievement','story_claim','prestige','perk_pick','bank_loan','bank_repay','lottery_buy','factory_build','factory_start','factory_raw','warehouse_up','dist_buy','dist_sell') or jsonb_typeof(args)<>'object' or octet_length(args::text)>512 then raise exception 'L225: ação indisponível.';end if;
 if (p_action in ('sync','work','sleep','heal','bail','bj_hit','bj_stand','bj_double','story_claim','bank_loan','bank_repay','factory_raw','warehouse_up') and args<>'{}'::jsonb)
 or (p_action in ('crime','eat','biz_up','achievement','perk_pick','lottery_buy','factory_build','factory_start') and (not args?'id' or args-'id'<>'{}'::jsonb))
 or (p_action in ('dist_buy','dist_sell') and (not args?'id' or not args?'quantity' or args-'id'-'quantity'<>'{}'::jsonb))
 or (p_action='cc_exchange' and (not args?'id' or not args?'lots' or args-'id'-'lots'<>'{}'::jsonb))
 or (p_action='prestige' and (not args?'confirm' or args-'confirm'<>'{}'::jsonb))
 or (p_action='bj_start' and (not args?'amount' or args-'amount'<>'{}'::jsonb))
 or (p_action in ('deposit','withdraw','fii_apply','fii_redeem') and (not args?'amount' or args-'amount'<>'{}'::jsonb))
 or (p_action='cdb_apply' and (not args?'amount' or not args?'term' or args-'amount'-'term'<>'{}'::jsonb))
 or (p_action='cdb_redeem' and (not args?'id' or args-'id'<>'{}'::jsonb)) then raise exception 'L225: parâmetros não autorizados.';end if;
 if args?'amount' and not coalesce(args->>'amount'~'^[0-9]{1,100}(\.[0-9]{1,2})?$',false) then raise exception 'L225: valor inválido.';end if;
 if p_action in ('crime','achievement') and not coalesce(args->>'id'~'^[0-9]{1,2}$',false) then raise exception 'L226: identificador inválido.';end if;
 if p_action in ('dist_buy','dist_sell') and not coalesce(args->>'quantity'~'^(all|[1-9][0-9]{0,6})$',false) then raise exception 'L226: quantidade inválida.';end if;
 if p_action='lottery_buy' and not coalesce(args->>'id'~'^(random|[0-9]{1,4})$',false) then raise exception 'L226: número inválido.';end if;
 if p_action='cc_exchange' and not coalesce(args->>'lots'~'^(max|[1-9][0-9]{0,3}|10000)$',false) then raise exception 'L226: quantidade inválida.';end if;
 if p_action='prestige' and args->>'confirm' is distinct from 'PRESTIGIO' then raise exception 'L226: confirmação obrigatória.';end if;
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
 elapsed:=greatest(0,extract(epoch from tm-coalesce(r.last_action,(select activated_at from crims_economy.l225_config where id),tm)));
 if d?'jail' then d:=jsonb_set(d,'{jail}',to_jsonb(greatest(0,crims_economy.l226_n(d->>'jail')-elapsed)));end if;
 if d?'hosp' then d:=jsonb_set(d,'{hosp}',to_jsonb(greatest(0,crims_economy.l226_n(d->>'hosp')-elapsed)));end if;
 count_days:=greatest(0,least(30,floor(extract(epoch from (tm-r.day_start))/1200)))::int;
 -- Sem relógio do cliente e sem retroagir antes da ativação. Cada dia é apurado uma única vez.
 for j in 1..count_days loop
  r.day:=r.day+1;r.day_start:=r.day_start+interval '1200 seconds';
  d:=crims_economy.l226_lottery_settle(d,u,sl,p_request,tm,r.day,r.day_start);
  d:=crims_economy.l226_daily(d,u,sl,p_request,tm,r.day);
  b:=crims_economy.l225_vector(d,r.day);
  fi:=(b->>'fii')::numeric;g:=round(fi*.002);g:=g+round(g*.2*crims_economy.l226_perk(d,'fii'));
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
 if tm<r.day_start+interval '1200 seconds' then d:=crims_economy.l226_lottery_settle(d,u,sl,p_request,tm,r.day,tm);d:=crims_economy.l226_factory_settle(d,u,sl,tm);end if;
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
   r.last_work:=tm;d:=crims_economy.l226_counter(d,'wk',1);d:=crims_economy.l226_xp(d,10);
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
 elsif act<>'sync' then
  report:=crims_economy.l226_dispatch(d,u,sl,p_request,tm,r.day,act,args);
  d:=report->'data';err:=report->>'error';detail_msg:=report->>'message';
  if act='prestige' and err is null then r.opening_net:=crims_economy.l225_net(crims_economy.l225_vector(d,r.day));end if;
 end if;
 d:=jsonb_set(d-'l224journal','{day}',to_jsonb(r.day),true);
 d:=jsonb_set(d,'{l214ver}','226'::jsonb,true);
 a:=crims_economy.l225_vector(d,r.day);newlv:=greatest(1,least(999999,crims_economy.l226_n(d->>'lv',s.lv)))::int;st:=coalesce(s.stats,'{}'::jsonb);
 if act='prestige' and err is null then st:=jsonb_build_object('nw',crims_economy.l225_net(a),'nwx',true,'pres',d->'pres','res',d->'res');end if;
 if not (act='prestige' and err is null) and crims_economy.safe_num(st->>'nw') is not null then
  st:=jsonb_set(st,'{nw}',to_jsonb((st->>'nw')::numeric+crims_economy.l225_net(a)-crims_economy.l225_net(initial)));
 end if;
 if act in ('biz_up','prestige') or (act='story_claim' and err is null) then st:=jsonb_set(st,'{nwx}','true'::jsonb,true);end if;
 st:=jsonb_set(st,'{pres}',coalesce(d->'pres','0'::jsonb),true);
 st:=jsonb_set(st,'{res}',coalesce(d->'res','0'::jsonb),true);
 -- Verificação antes da escrita: cada conta deve reconciliar exatamente com lançamentos privados.
 if exists(select 1 from jsonb_each_text(a) as e(k,val)
   where val::numeric-(initial->>k)::numeric is distinct from coalesce((select sum(amount) from crims_economy.l225_entries where user_id=u and slot=sl and request_id=p_request and account=k),0)) then
  raise exception 'L225: divergência contábil; transação revertida.';
 end if;
 result:=jsonb_build_object('request_id',p_request,'ok',err is null,'message',coalesce(err,detail_msg,'Ação processada pelo servidor.'),'lv_before',s.lv,'lv_after',newlv,'day',r.day,'settled_days',count_days,
 'balances',crims_economy.l225_numbers_as_text(a),'verified',true);
 insert into crims_economy.l225_receipts values(u,sl,p_request,tm,p_action,args,r.day,initial,a,result,jsonb_build_object('before',crims_economy.l226_evidence(s.data::jsonb),'after',crims_economy.l226_evidence(d)));
 insert into crims_economy.l225_permits values(txid_current(),pg_backend_pid(),u,sl,d,r.day,newlv,(a->>'money')::double precision,st,'v226','UPDATE');
 update public.saves set data=d::text,day=r.day,lv=newlv,money=(a->>'money')::double precision,stats=st,client_ver='v226' where user_id=u and slot=sl;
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

-- Novos saves: somente o servidor, uma abertura por identidade. Nenhuma entrada arbitrária.
create function crims_economy.l226_create_save(p_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); sl smallint:=1; tm timestamptz:=clock_timestamp(); d jsonb; b jsonb; a jsonb; st jsonb; result jsonb;
begin
 if u is null or p_request is null then raise exception 'L226: autenticação obrigatória.' using errcode='42501';end if;
 if not (select enabled from crims_economy.l225_config where id) then raise exception 'L226: modo não ativado.';end if;
 if not exists(select 1 from auth.users where id=u and email_confirmed_at is not null and not is_anonymous) then raise exception 'L226: confirme a conta primeiro.' using errcode='42501';end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 if exists(select 1 from public.saves where user_id=u) or exists(select 1 from crims_economy.l225_runtime where user_id=u) then
   return jsonb_build_object('verified',true,'created',false,'message','Save já existente; nenhum saldo foi creditado.');
 end if;
 d:=crims_economy.l226_starter(1,tm);d:=jsonb_set(d,'{l214ver}','226'::jsonb,true);
 a:=crims_economy.l225_vector(d,1);b:=crims_economy.l225_vector(jsonb_set(d,'{money}','0'::jsonb),1);
 st:=jsonb_build_object('nw',crims_economy.l225_net(a),'nwx',true,'pres',0,'res',0);
 result:=jsonb_build_object('verified',true,'created',true,'request_id',p_request,'message','Save inicial criado pelo servidor.');
 insert into crims_economy.l225_receipts values(u,sl,p_request,tm,'new_save','{}',1,b,a,result,jsonb_build_object('after',crims_economy.l226_evidence(d)));
 perform crims_economy.l225_entries_add(u,sl,p_request,tm,1,'abertura_nova_conta','reset',b,a);
 insert into crims_economy.l225_runtime(user_id,slot,day,day_start,opening_net,opening_vector,last_action) values(u,sl,1,tm,crims_economy.l225_net(a),b,tm);
 insert into crims_economy.l225_permits values(txid_current(),pg_backend_pid(),u,sl,d,1,1,(a->>'money')::double precision,st,'v226','INSERT');
 insert into public.saves(user_id,slot,data,day,lv,money,stats,client_ver) values(u,sl,d::text,1,1,(a->>'money')::double precision,st,'v226');
 if exists(select 1 from crims_economy.l225_permits where tx=txid_current() and pid=pg_backend_pid() and user_id=u and slot=sl) then raise exception 'L226: permissão não consumida.';end if;
 return result;
end $$;
-- Nenhuma função auxiliar ou dados da banca acessíveis diretamente aos jogadores.
do $$
declare f record;
begin
 for f in select p.oid::regprocedure as name from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='crims_economy' and p.proname like 'l226_%' loop
  execute format('revoke all on function %s from public,anon,authenticated',f.name);
 end loop;
end $$;
grant execute on function crims_economy.l226_create_save(uuid) to authenticated;
create function public.l226_create_save(p_request uuid) returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l226_create_save(p_request)$$;
revoke all on function public.l226_create_save(uuid) from public,anon,authenticated;
grant execute on function public.l226_create_save(uuid) to authenticated;

-- Comprovante individual com acesso estritamente vinculado ao dono.
create function crims_economy.l226_proof(p_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare r crims_economy.l225_receipts%rowtype;
begin
 if auth.uid() is null then return null;end if;
 select * into r from crims_economy.l225_receipts where user_id=auth.uid() and slot=1 and request_id=p_request;
 if not found then return null;end if;
 return jsonb_build_object('request_id',r.request_id,'at',r.at,'action',r.action,'args',r.args,'day',r.day,
  'before',crims_economy.l225_numbers_as_text(r.before_state),'after',crims_economy.l225_numbers_as_text(r.after_state),
  'assets',r.evidence,'result',r.result,'origin','server_calculated');
end $$;
revoke all on function crims_economy.l226_proof(uuid) from public,anon,authenticated;
grant execute on function crims_economy.l226_proof(uuid) to authenticated;
create function public.l226_proof(p_request uuid) returns jsonb language sql security invoker set search_path='' as $$select crims_economy.l226_proof(p_request)$$;
revoke all on function public.l226_proof(uuid) from public,anon,authenticated;
grant execute on function public.l226_proof(uuid) to authenticated;
