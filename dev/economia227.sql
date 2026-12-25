-- Lote 227: fiscal da economia. O servidor refaz cada ganho por sistema e decide quanto vale.
-- Modos: 'off' (nada), 'observe' (só registra), 'enforce' (corta do save o que passou do limite).
-- Instalado em 'observe'. Não altera saldos ao instalar.
create table crims_economy.l227_cfg(id int primary key default 1 check(id=1),modo text not null default 'observe' check(modo in ('off','observe','enforce')),desde timestamptz not null default now());
insert into crims_economy.l227_cfg default values;
-- Um sistema do jogo por linha. Valores por dia de jogo (20 min reais):
-- limite/dia = base + por_lv*nível(máx 300) + por_patr*investido + por_fin*dinheiro. "folga" = quantos dias podem acumular.
create table crims_economy.l227_sistema(f text primary key,nome text not null,base numeric not null,por_lv numeric not null default 0,
 por_patr numeric not null default 0,por_fin numeric not null default 0,folga numeric not null default 4,base_cc numeric not null default 0);
insert into crims_economy.l227_sistema(f,nome,base,por_lv,por_patr,por_fin,folga,base_cc) values
 ('renda','Renda passiva',0,0,0,0,40,0),
 ('banco','Banco, CDB e fundo imobiliário',0,0,0,0,40,0),
 ('corridas','Corridas e garagem',1500000,5000,.02,0,4,0),
 ('futebol','Futebol e campeonatos',15000000,100000,.02,0,4,0),
 ('basquete','Basquete',300000,2000,.02,0,4,0),
 ('rpg','Templo e RPG',3000000,50000,.01,0,4,0),
 ('hexen','HeXeN e cartas',30000000,0,.02,0,4,0),
 ('cassino','Cassino, bar e jogos',10000000,0,0,.003,5,0),
 ('loteria','Loteria',100000,0,0,0,2,0),
 ('imoveis','Imóveis e aluguéis',3000000,20000,.08,0,5,0),
 ('bolsa','Bolsa de valores',1000000,0,.05,.001,5,0),
 ('espaco','Programa espacial e mineração',60000000,200000,.10,0,5,0),
 ('cambio','Câmbio de CCoin',0,0,0,0,20,5),
 ('politica','Política e leis',5000000,20000,.02,0,5,0),
 ('guerra','Guerras e patentes',15000000,20000,.02,0,5,0),
 ('gangue','Gangue, território e morro',15000000,50000,.05,0,5,0),
 ('vizinhos','Vizinhos',200000,0,0,0,5,0),
 ('crime','Crimes, roubos e mercado ilegal',2000000,30000,.03,0,5,0),
 ('trabalho','Trabalho e profissões',2000000,10000,0,0,5,0),
 ('industria','Fábricas e distribuição',3000000,30000,.08,0,5,0),
 ('boate','Boates e eventos',5000000,20000,.08,0,5,0),
 ('aeroporto','Aeroporto e companhia aérea',10000000,20000,.08,0,5,0),
 ('mapa','Mapa, missões e polícia',2000000,20000,0,.0005,5,0),
 ('fazenda','Zona Rural',1000000,5000,.10,0,5,0),
 ('historia','História, metas e prestígio',20000000,50000,0,0,10,0),
 ('vida','Casa, saúde e loja',200000,1000,.02,0,5,0),
 ('admin','Ajustes do administrador',0,0,0,0,1,0),
 ('geral','Sem origem identificada',500000,10000,0,0,3,0);
create table crims_economy.l227_conta(user_id uuid,slot smallint,em timestamptz not null default clock_timestamp(),
 aberto timestamptz not null default clock_timestamp(),saldos jsonb not null,patr numeric not null default 0,renda_ref numeric not null default 0,
 gastos numeric not null default 0,provas jsonb not null default '{}',corte jsonb,primary key(user_id,slot));
create table crims_economy.l227_limite(user_id uuid,slot smallint,f text references crims_economy.l227_sistema(f),
 tempo numeric not null default 0,lastro numeric not null default 0,tempo_cc numeric not null default 0,lastro_cc numeric not null default 0,primary key(user_id,slot,f));
create table crims_economy.l227_registro(id bigint generated always as identity primary key,em timestamptz not null default clock_timestamp(),
 user_id uuid not null,slot smallint not null,dia int,f text not null,moeda text not null check(moeda in ('BRL','CCOIN')),
 ganho numeric not null,aceito numeric not null,limite_dia numeric,origens text[],modo text not null);
create index l227_registro_idx on crims_economy.l227_registro(user_id,slot,id desc);
create table crims_economy.l227_sorteio(id bigint generated always as identity primary key,em timestamptz not null default clock_timestamp(),
 user_id uuid not null,bilhetes int[] not null,numero int not null,premio_cc numeric not null,ganhou_cc numeric not null);
create index l227_sorteio_idx on crims_economy.l227_sorteio(user_id,em desc);
alter table crims_economy.l227_cfg enable row level security;alter table crims_economy.l227_sistema enable row level security;
alter table crims_economy.l227_conta enable row level security;alter table crims_economy.l227_limite enable row level security;
alter table crims_economy.l227_registro enable row level security;alter table crims_economy.l227_sorteio enable row level security;
revoke all on crims_economy.l227_cfg,crims_economy.l227_sistema,crims_economy.l227_conta,crims_economy.l227_limite,crims_economy.l227_registro,crims_economy.l227_sorteio from public,anon,authenticated;
revoke all on sequence crims_economy.l227_registro_id_seq,crims_economy.l227_sorteio_id_seq from public,anon,authenticated;

create function crims_economy.l227_n(v text) returns numeric language sql immutable set search_path='' as $$select coalesce(crims_economy.safe_num(v),0)$$;

-- Teto da renda passiva por dia de jogo, calculado pelo que o jogador possui (fórmula do jogo v224, antes do IR).
create function crims_economy.l227_renda(d jsonb) returns numeric language plpgsql immutable set search_path='' as $$
declare a numeric:=0; p numeric; inc numeric; bz numeric; r record;
begin
 p:=greatest(0,crims_economy.l227_n(d->>'pres'));
 select count(*) filter(where v='inc'),count(*) filter(where v='biz') into inc,bz
  from jsonb_array_elements_text(case when jsonb_typeof(d->'prk')='array' then d->'prk' else '[]' end) v;
 inc:=least(inc,p);bz:=least(bz,p);
 for r in select x.k,x.b,least(1000,greatest(0,trunc(crims_economy.l227_n(d#>>array['biz',x.k])))) n from (values('bar',1200),('club',3800),('cas',9000),('lav',14000),('pad',700),('res',2800),('pos',6000),('hot',11000)) x(k,b) loop
  if r.n>0 then a:=a+r.b*1.5*least(r.n,20)*power(1.12::numeric,least(r.n,20))*(1+.03*greatest(0,r.n-20))*.15*2*(1+.2*bz);end if;
 end loop;
 select a+coalesce(sum(x.v),0) into a from (values('cen',350),('doc',900),('com',1700),('vel',2600),('ind',4300),('col',6500),('aer',9500),('cas',14000),('por',20000)) x(k,v) where coalesce(d#>>array['ter',x.k],'0') not in ('0','false','null');
 a:=a+(greatest(0,crims_economy.l227_n(d#>>'{org,m}'))*350+greatest(0,crims_economy.l227_n(d#>>'{org,l}'))*500)*2;
 if jsonb_typeof(d->'oc')='array' then
  select a+coalesce(sum(crims_economy.l227_n(c->>'p')*(.022+.003*least(50,crims_economy.l227_n(c->>'level')))*(1+least(30,crims_economy.l227_n(c#>>'{dj,s}'))*.1)
   *(1+.05*least(20,case when jsonb_typeof(c->'dancers')='array' then jsonb_array_length(c->'dancers') else 0 end))*1.6),0) into a from (select c from jsonb_array_elements(d->'oc') c limit 20) q;
 end if;
 return a*.3*4*least(100,greatest(1,crims_economy.l227_n(d->>'mult')))*(1+.25*least(p,10)+.05*greatest(0,p-10))*(1+.15*inc)*1.5
  *(case when crims_economy.l227_n(d#>>'{l30,dit,on}')>0 then 2.2 else 1 end);
end $$;

-- Pagamentos que nasceram no próprio servidor (partidas, vendas e ordens). Totais acumulados por sistema.
create function crims_economy.l227_provas(u uuid) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object(
 'futebol',jsonb_build_array((select coalesce(sum(valor),0) from public.liga_premio where user_id=u)
   +(select coalesce(sum(case when campeao=u then fee*n*.7+bonus else fee*n*.3+bonus*.25 end),0) from public.fb_tor where u in (campeao,vice)),0),
 'hexen',jsonb_build_array((select coalesce(sum(case when campeao=u then fee*n*.7+bonus else fee*n*.3+bonus*.25 end),0) from public.cg_tor where u in (campeao,vice))
   +(select coalesce(sum(preco),0) from public.cg_anuncio where vendedor=u and vendido_at is not null and coalesce(moeda,'brl')<>'cc'),
   (select coalesce(sum(preco),0) from public.cg_anuncio where vendedor=u and vendido_at is not null and moeda='cc')),
 'cassino',jsonb_build_array((select coalesce(sum(case when p1=u then fee*n*.5+bonus when p2=u then fee*n*.3+bonus/4 else fee*n*.2+bonus/10 end),0) from public.cs_copa where ended_at is not null and u in (p1,p2,p3))
   +(select coalesce(sum(bonus),0) from public.cv_tor where campeao=u)+(select coalesce(sum(bonus),0) from public.cq_mesa where venc=u),
   (select coalesce(sum(fee*n*case when campeao=u then .7 else .3 end),0) from public.cv_tor where u in (campeao,vice))
   +(select coalesce(sum(m.fee*(select count(*) from public.cq_lugar l where l.mesa_id=m.id)),0) from public.cq_mesa m where m.venc=u)),
 'gangue',jsonb_build_array((select coalesce(sum(saque),0) from public.gg_ataque where atacante=u and venceu),0),
 'vizinhos',jsonb_build_array((select coalesce(sum(valor),0) from public.viz_acao where (para=u and tipo in ('emprestimo','devolver')) or (de=u and tipo='roubo' and venceu)),0),
 'bolsa',jsonb_build_array(0,(select coalesce(sum(total),0) from public.bolsa_trade where user_id=u and lado='v')),
 'loteria',jsonb_build_array(0,(select coalesce(sum(ganhou_cc),0) from crims_economy.l227_sorteio where user_id=u)),
 'admin',jsonb_build_array((select coalesce(sum(greatest(0,crims_economy.l227_n(v#>>'{}'))),0) from public.adm_cmd where alvo=u and path in ('money','bank','fii.principal')),
   (select coalesce(sum(greatest(0,crims_economy.l227_n(v#>>'{}'))),0) from public.adm_cmd where alvo=u and path='l82.cc')))
$$;

create function crims_economy.l227_liquido(v jsonb) returns numeric language sql immutable set search_path='' as $$
 select crims_economy.l227_n(v->>'money')+crims_economy.l227_n(v->>'bank')+crims_economy.l227_n(v->>'fii')+crims_economy.l227_n(v->>'cdb')+crims_economy.l227_n(v->>'carry')-crims_economy.l227_n(v->>'loan')
$$;

-- O sistema vem no começo da origem ("futebol__clubMatch"). Origens antigas da v224 têm nomes próprios.
create function crims_economy.l227_familia(o text) returns text language sql immutable set search_path='' as $$
 select case when o like '%\_\_%' then split_part(o,'__',1) when o like 'renda_passiva%' then 'renda'
  when o in ('settleCDB','settleFII') or o like 'transfer%' or o like 'l214%' then 'banco' else 'geral' end
$$;

create function crims_economy.l227_fiscal() returns trigger language plpgsql security definer set search_path='' as $$
declare md text; d jsonb; o jsonb; j jsonb; b jsonb; a jsonb; c crims_economy.l227_conta%rowtype; tm timestamptz:=clock_timestamp();
 dias numeric; s record; r record; pv jsonb; pf jsonb; lim numeric; cap numeric; lvl numeric; fin numeric; rmax numeric; nova boolean;
 tot numeric:=0; tot_cc numeric:=0; dif numeric; ok numeric; x numeric; y numeric; neg numeric:=0; neg_cc numeric:=0; g jsonb:='[]'; pat numeric; gst numeric; m numeric; k numeric; cc numeric;
begin
 select modo into md from crims_economy.l227_cfg;
 if md is null or md='off' or (select auth.uid()) is distinct from new.user_id then return new; end if;
 -- o jogo envia com upsert: o gatilho de INSERT dispara antes do de UPDATE. Se o save existe, só o UPDATE conta.
 if tg_op='INSERT' and exists(select 1 from public.saves where user_id=new.user_id and slot=new.slot) then return new; end if;
 begin
  d:=new.data::jsonb; a:=crims_economy.l224_vector(new.data,new.stats,new.day,new.client_ver);
  if a is null then return new; end if;
  select * into c from crims_economy.l227_conta where user_id=new.user_id and slot=new.slot for update;
  nova:=not found;
  if tg_op='UPDATE' then o:=old.data::jsonb;b:=crims_economy.l224_vector(old.data,old.stats,old.day,old.client_ver);
  elsif not nova then b:=c.saldos;o:=d; else o:=d;b:='{"money":2000,"bank":0,"fii":0,"cdb":0,"loan":0,"carry":0,"ccoin":0}';end if;
  if b is null then b:=a;end if;
  fin:=greatest(0,crims_economy.l227_liquido(b));lvl:=least(300,greatest(1,crims_economy.l227_n(o->>'lv')));
  pv:=crims_economy.l227_provas(new.user_id);
  if nova then
   c.user_id:=new.user_id;c.slot:=new.slot;c.em:=case when tg_op='UPDATE' then old.updated_at else tm end;c.aberto:=tm;c.gastos:=0;c.provas:=pv;
   c.patr:=case when tg_op='UPDATE' then greatest(0,least(1e13,crims_economy.l227_n(old.stats->>'nw')-fin)) else 0 end;
   c.renda_ref:=crims_economy.l227_renda(o);
  end if;
  -- relógio do servidor: 1 dia = 20 min; +50% porque dormir adianta o dia.
  dias:=greatest(0,extract(epoch from tm-c.em))/1200*1.5;
  rmax:=least(crims_economy.l227_renda(o),c.renda_ref*1.5+c.gastos*.5+1000000);
  pat:=c.patr;gst:=c.gastos;
  for s in select * from crims_economy.l227_sistema loop
   lim:=s.base+s.por_lv*lvl+s.por_patr*pat+s.por_fin*fin;
   if s.f='renda' then lim:=rmax;
   elsif s.f='banco' then
    k:=(select count(*) from jsonb_array_elements_text(case when jsonb_typeof(o->'prk')='array' then o->'prk' else '[]' end) q where q='fii');
    lim:=crims_economy.l227_n(b->>'fii')*.002*2.5*(1+.2*least(k,20))+crims_economy.l227_n(b->>'cdb')*.0018*1.2+1000;
   end if;
   cap:=lim*s.folga;pf:=coalesce(pv->s.f,'[0,0]');
   insert into crims_economy.l227_limite as q(user_id,slot,f,tempo,tempo_cc) values(new.user_id,new.slot,s.f,cap,s.base_cc*s.folga)
   on conflict(user_id,slot,f) do update set tempo=least(greatest(cap,0),q.tempo+lim*dias),tempo_cc=least(s.base_cc*s.folga,q.tempo_cc+s.base_cc*dias),
    lastro=q.lastro+greatest(0,(pf->>0)::numeric-crims_economy.l227_n(c.provas#>>array[s.f,'0'])),
    lastro_cc=q.lastro_cc+greatest(0,(pf->>1)::numeric-crims_economy.l227_n(c.provas#>>array[s.f,'1']));
  end loop;
  j:=d#>'{l224journal,events}';
  if jsonb_typeof(j) is distinct from 'array' or jsonb_array_length(j)>512 or (tg_op='UPDATE' and (d#>>'{l224journal,base}')::timestamptz is distinct from old.updated_at) then j:='[]';end if;
  -- cada ação (grupo) conta pelo resultado líquido: transferência e empréstimo dão zero.
  for r in select min(i) i,crims_economy.l227_familia(min(e->>'source')) f,min(left(e->>'source',80)) src,
     sum(case when e->>'account'='ccoin' then 0 when e->>'account'='loan' then -v else v end) brl,sum(case when e->>'account'='ccoin' then v else 0 end) ccv
    from (select e,i,crims_economy.l227_n(e->>'after')-crims_economy.l227_n(e->>'before') v from jsonb_array_elements(j) with ordinality z(e,i)) z group by e->>'group' order by 1 loop
   tot:=tot+r.brl;tot_cc:=tot_cc+r.ccv;g:=g||jsonb_build_array(jsonb_build_object('f',r.f,'s',r.src,'b',r.brl,'c',r.ccv));
  end loop;
  -- diferença entre o saldo enviado e o que o diário explica
  dif:=crims_economy.l227_liquido(a)-crims_economy.l227_liquido(b)-tot;
  cc:=crims_economy.l227_n(a->>'ccoin')-crims_economy.l227_n(b->>'ccoin')-tot_cc;
  if abs(dif)>.01+greatest(fin,abs(crims_economy.l227_liquido(a)))*1e-12 or abs(cc)>1e-6 then g:=g||jsonb_build_array(jsonb_build_object('f','geral','s','diferenca_sem_diario','b',dif,'c',cc));end if;
  -- gastos primeiro: viram lastro (o que saiu de um sistema pode voltar para ele)
  for r in select case when exists(select 1 from crims_economy.l227_sistema q where q.f=e->>'f') then e->>'f' else 'geral' end f,
     sum(least(0,(e->>'b')::numeric)) sb,sum(least(0,(e->>'c')::numeric)) sc,sum(greatest(0,(e->>'b')::numeric)) gb,sum(greatest(0,(e->>'c')::numeric)) gc,
     (array_agg(distinct e->>'s') filter(where (e->>'b')::numeric>0 or (e->>'c')::numeric>0))[1:12] src
    from jsonb_array_elements(g) e group by 1 loop
   update crims_economy.l227_limite set lastro=lastro+case when f in ('geral','banco','renda','admin') then 0 else -r.sb end,lastro_cc=lastro_cc+case when f in ('geral','banco','admin') then 0 else -r.sc end
    where user_id=new.user_id and slot=new.slot and f=r.f returning tempo,lastro into x,y;
   if r.f not in ('geral','banco','admin') then pat:=pat-r.sb*.9;gst:=gst-r.sb;end if;
   if r.gb>0 then
    ok:=least(r.gb,greatest(0,x)+greatest(0,y));m:=least(ok,greatest(0,x));
    update crims_economy.l227_limite set tempo=tempo-m,lastro=lastro-(ok-m) where user_id=new.user_id and slot=new.slot and f=r.f;
    pat:=greatest(0,pat-(ok-m)*.9);neg:=neg+r.gb-ok;
    insert into crims_economy.l227_registro(user_id,slot,dia,f,moeda,ganho,aceito,limite_dia,origens,modo) values(new.user_id,new.slot,new.day,r.f,'BRL',r.gb,ok,x+y,r.src,md);
   end if;
   if r.gc>0 then
    select tempo_cc,lastro_cc into x,y from crims_economy.l227_limite where user_id=new.user_id and slot=new.slot and f=r.f;
    ok:=least(r.gc,greatest(0,x)+greatest(0,y));m:=least(ok,greatest(0,x));
    update crims_economy.l227_limite set tempo_cc=tempo_cc-m,lastro_cc=lastro_cc-(ok-m) where user_id=new.user_id and slot=new.slot and f=r.f;
    neg_cc:=neg_cc+r.gc-ok;
    insert into crims_economy.l227_registro(user_id,slot,dia,f,moeda,ganho,aceito,limite_dia,origens,modo) values(new.user_id,new.slot,new.day,r.f,'CCOIN',r.gc,ok,x+y,r.src,md);
   end if;
  end loop;
  neg:=ceil(neg);if neg<=1 then neg:=0;end if;if neg_cc<=1e-6 then neg_cc:=0;end if;
  if md='enforce' and (neg>0 or neg_cc>0) then
   x:=least(neg,greatest(0,crims_economy.l227_n(a->>'money')));y:=least(neg-x,greatest(0,crims_economy.l227_n(a->>'bank')));m:=least(neg-x-y,greatest(0,crims_economy.l227_n(a->>'fii')));
   k:=least(neg_cc,greatest(0,crims_economy.l227_n(a->>'ccoin')));
   d:=jsonb_set(jsonb_set(d,'{money}',to_jsonb(crims_economy.l227_n(a->>'money')-x)),'{bank}',to_jsonb(crims_economy.l227_n(a->>'bank')-y));
   if m>0 then d:=jsonb_set(d,'{fii,principal}',to_jsonb(crims_economy.l227_n(a->>'fii')-m));end if;
   if k>0 then cc:=trunc((crims_economy.l227_n(a->>'ccoin')-k)*1000000000000);d:=jsonb_set(jsonb_set(d,'{l82,ccu}',to_jsonb(cc::text)),'{l82,cc}',to_jsonb(cc/1000000000000));end if;
   new.data:=d::text;new.money:=(d->>'money')::double precision;
   if jsonb_typeof(new.stats)='object' and new.stats ? 'nw' then new.stats:=jsonb_set(new.stats,'{nw}',to_jsonb(round(crims_economy.l227_n(new.stats->>'nw')-x-y-m)));end if;
   c.corte:=jsonb_build_object('rev',new.updated_at,'money',x::text,'bank',y::text,'fii',m::text,'cc',k::text);
   a:=crims_economy.l224_vector(new.data,new.stats,new.day,new.client_ver);
  end if;
  insert into crims_economy.l227_conta(user_id,slot,em,aberto,saldos,patr,renda_ref,gastos,provas,corte)
   values(new.user_id,new.slot,tm,c.aberto,a,least(1e18,pat),c.renda_ref,least(1e18,gst),pv,c.corte)
  on conflict(user_id,slot) do update set em=excluded.em,saldos=excluded.saldos,patr=excluded.patr,gastos=excluded.gastos,provas=excluded.provas,corte=excluded.corte;
  return new;
 exception when others then
  -- observando, um erro do fiscal nunca impede o jogador de salvar.
  if md='observe' then raise log 'CD3_L227_FISCAL %',sqlerrm;return new;end if;
  raise;
 end;
end $$;

-- Recibo do último envio: o jogo ajusta o saldo local pelo que o servidor cortou nesta revisão.
create function public.l227_recibo(p_slot smallint,p_rev timestamptz) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('modo',(select modo from crims_economy.l227_cfg),
  'corte',(select corte from crims_economy.l227_conta where user_id=(select auth.uid()) and slot=p_slot and (corte->>'rev')::timestamptz=p_rev))
$$;
-- Sorteio da loteria no servidor: número secreto até o sorteio, um a cada 45 min reais.
create function public.l227_loteria(p_bilhetes int[],p_premio numeric) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=(select auth.uid());n int;p numeric;t int[];g numeric;
begin
 if u is null then raise exception 'Entre na conta.' using errcode='42501';end if;
 if coalesce(cardinality(p_bilhetes),0)>10 or exists(select 1 from unnest(p_bilhetes) q where q is null or q<1 or q>2000) then raise exception 'Bilhetes inválidos.' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended('l227_loteria'||u::text,0));
 if exists(select 1 from crims_economy.l227_sorteio where user_id=u and em>clock_timestamp()-interval '45 minutes') then return jsonb_build_object('espera',true);end if;
 t:=coalesce(p_bilhetes,'{}');p:=least(1000000,greatest(200000,round(coalesce(p_premio,200000))));
 n:=1+(('x'||substr(replace(gen_random_uuid()::text,'-',''),1,7))::bit(28)::int%2000);
 g:=p*(select count(*) from unnest(t) q where q=n);
 insert into crims_economy.l227_sorteio(user_id,bilhetes,numero,premio_cc,ganhou_cc) values(u,t,n,p,g);
 return jsonb_build_object('numero',n,'premio',p);
end $$;
revoke all on function crims_economy.l227_n(text),crims_economy.l227_renda(jsonb),crims_economy.l227_provas(uuid),crims_economy.l227_liquido(jsonb),crims_economy.l227_familia(text),crims_economy.l227_fiscal() from public,anon,authenticated;
revoke all on function public.l227_recibo(smallint,timestamptz),public.l227_loteria(int[],numeric) from public,anon;
grant execute on function public.l227_recibo(smallint,timestamptz),public.l227_loteria(int[],numeric) to authenticated;
-- Resumo para calibrar os limites antes de ligar o bloqueio.
create view crims_economy.l227_resumo with(security_invoker=true) as
 select user_id,f,moeda,count(*) envios,sum(ganho) ganho,sum(ganho-aceito) cortaria,count(*) filter(where aceito<ganho) vezes,max(ganho) maior,
  (select array_agg(distinct q) from crims_economy.l227_registro z,unnest(z.origens) q where z.user_id=r.user_id and z.f=r.f and z.moeda=r.moeda and z.aceito<z.ganho) origens
 from crims_economy.l227_registro r group by user_id,f,moeda;
revoke all on crims_economy.l227_resumo from public,anon,authenticated;
create trigger saves_l227_fiscal before insert or update on public.saves for each row execute function crims_economy.l227_fiscal();
