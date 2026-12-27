-- Lote 227, 1ª calibragem (27/12) com dois dias de jogo real. Continua no modo que estiver em l227_cfg.
-- Corrige: troca temporária carteira/banco contada como gasto, casas decimais sem fim, caixa do Mercado Ilegal e
-- ganhos cujo diário se perdeu (só tinham o limite pequeno de "geral").
create or replace function crims_economy.l227_fiscal() returns trigger language plpgsql security definer set search_path='' as $$
declare md text; d jsonb; o jsonb; j jsonb; b jsonb; a jsonb; c crims_economy.l227_conta%rowtype; tm timestamptz:=clock_timestamp();
 dias numeric; s record; r record; pv jsonb; pf jsonb; lim numeric; cap numeric; lvl numeric; fin numeric; rmax numeric; nova boolean;
 tot numeric:=0; tot_cc numeric:=0; dif numeric; ok numeric; x numeric; y numeric; fg numeric; neg numeric:=0; neg_cc numeric:=0; g jsonb:='[]'; pat numeric; gst numeric; m numeric; k numeric; cc numeric;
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
   fg:=s.folga;
   if s.f='renda' then lim:=rmax;
   elsif s.f='banco' then
    k:=(select count(*) from jsonb_array_elements_text(case when jsonb_typeof(o->'prk')='array' then o->'prk' else '[]' end) q where q='fii');
    lim:=crims_economy.l227_n(b->>'fii')*.002*2.5*(1+.2*least(k,20))+crims_economy.l227_n(b->>'cdb')*.0018*1.2+1000;
   elsif s.f='crime' and crims_economy.l227_n(o#>>'{l164,mk,tot}')>0 then
    -- Mercado Ilegal: o caixa junta por muitos dias e sai de uma vez. Venda máxima por noite = 18 mi x (1 + nível/5).
    lim:=lim+18000000*(1+least(1000,greatest(1,crims_economy.l227_n(o->>'lv')))/5);fg:=40;
   end if;
   lim:=round(lim,2);cap:=lim*fg;pf:=coalesce(pv->s.f,'[0,0]');
   insert into crims_economy.l227_limite as q(user_id,slot,f,tempo,tempo_cc) values(new.user_id,new.slot,s.f,cap,s.base_cc*s.folga)
   on conflict(user_id,slot,f) do update set tempo=round(least(greatest(cap,0),q.tempo+lim*dias),2),tempo_cc=least(s.base_cc*s.folga,q.tempo_cc+s.base_cc*dias),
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
  -- cada sistema conta pelo líquido do envio: o jogo às vezes troca carteira e banco por um instante.
  -- o gasto líquido vira lastro (o que saiu de um sistema pode voltar para ele). "geral" fica por último.
  for r in select case when exists(select 1 from crims_economy.l227_sistema q where q.f=e->>'f') then e->>'f' else 'geral' end f,
     round(least(0,sum((e->>'b')::numeric)),6) sb,least(0,sum((e->>'c')::numeric)) sc,round(greatest(0,sum((e->>'b')::numeric)),6) gb,greatest(0,sum((e->>'c')::numeric)) gc,
     (array_agg(distinct e->>'s') filter(where (e->>'b')::numeric>0 or (e->>'c')::numeric>0))[1:12] src
    from jsonb_array_elements(g) e group by 1 order by max(case when e->>'f'<>'geral' and exists(select 1 from crims_economy.l227_sistema q where q.f=e->>'f') then 0 else 1 end),1 loop
   update crims_economy.l227_limite set lastro=lastro+case when f in ('geral','banco','renda','admin') then 0 else -r.sb end,lastro_cc=lastro_cc+case when f in ('geral','banco','admin') then 0 else -r.sc end
    where user_id=new.user_id and slot=new.slot and f=r.f returning tempo,lastro into x,y;
   if r.f not in ('geral','banco','admin') then pat:=pat-r.sb*.9;gst:=gst-r.sb;end if;
   if r.gb>0 then
    ok:=least(r.gb,greatest(0,x)+greatest(0,y));m:=least(ok,greatest(0,x));
    update crims_economy.l227_limite set tempo=tempo-m,lastro=lastro-(ok-m) where user_id=new.user_id and slot=new.slot and f=r.f;
    pat:=greatest(0,pat-(ok-m)*.9);
    if r.f='geral' and ok<r.gb then
     -- diário perdido (muitos dias de uma vez ou versão antiga): usa a folga que sobrou nos outros sistemas.
     for s in select q.f,q.tempo t,q.lastro l from crims_economy.l227_limite q where q.user_id=new.user_id and q.slot=new.slot and q.f<>'geral' and q.tempo+q.lastro>0 order by q.f in ('renda','banco') desc,q.tempo desc loop
      exit when ok>=r.gb;
      k:=least(r.gb-ok,greatest(0,s.t));update crims_economy.l227_limite set tempo=tempo-k where user_id=new.user_id and slot=new.slot and f=s.f;ok:=ok+k;
      k:=least(r.gb-ok,greatest(0,s.l));update crims_economy.l227_limite set lastro=lastro-k where user_id=new.user_id and slot=new.slot and f=s.f;ok:=ok+k;
     end loop;
    end if;
    neg:=neg+r.gb-ok;
    insert into crims_economy.l227_registro(user_id,slot,dia,f,moeda,ganho,aceito,limite_dia,origens,modo) values(new.user_id,new.slot,new.day,r.f,'BRL',r.gb,ok,x+y,r.src,md);
   end if;
   if r.gc>0 then
    select tempo_cc,lastro_cc into x,y from crims_economy.l227_limite where user_id=new.user_id and slot=new.slot and f=r.f;
    ok:=least(r.gc,greatest(0,x)+greatest(0,y));m:=least(ok,greatest(0,x));
    update crims_economy.l227_limite set tempo_cc=tempo_cc-m,lastro_cc=lastro_cc-(ok-m) where user_id=new.user_id and slot=new.slot and f=r.f;
    if r.f='geral' and ok<r.gc then
     -- diário perdido (muitos dias de uma vez ou versão antiga): usa a folga que sobrou nos outros sistemas.
     for s in select q.f,q.tempo_cc t,q.lastro_cc l from crims_economy.l227_limite q where q.user_id=new.user_id and q.slot=new.slot and q.f<>'geral' and q.tempo_cc+q.lastro_cc>0 order by q.f in ('renda','banco') desc,q.tempo_cc desc loop
      exit when ok>=r.gc;
      k:=least(r.gc-ok,greatest(0,s.t));update crims_economy.l227_limite set tempo_cc=tempo_cc-k where user_id=new.user_id and slot=new.slot and f=s.f;ok:=ok+k;
      k:=least(r.gc-ok,greatest(0,s.l));update crims_economy.l227_limite set lastro_cc=lastro_cc-k where user_id=new.user_id and slot=new.slot and f=s.f;ok:=ok+k;
     end loop;
    end if;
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
   values(new.user_id,new.slot,tm,c.aberto,a,round(least(1e18,pat),2),c.renda_ref,round(least(1e18,gst),2),pv,c.corte)
  on conflict(user_id,slot) do update set em=excluded.em,saldos=excluded.saldos,patr=excluded.patr,gastos=excluded.gastos,provas=excluded.provas,corte=excluded.corte;
  return new;
 exception when others then
  -- observando, um erro do fiscal nunca impede o jogador de salvar.
  if md='observe' then raise log 'CD3_L227_FISCAL %',sqlerrm;return new;end if;
  raise;
 end;
end $$;
-- zera o que a troca temporária inflou
update crims_economy.l227_conta set gastos=case when gastos>1e11 then 0 else round(gastos,2) end,patr=round(patr,2);
update crims_economy.l227_limite set tempo=round(tempo,2),lastro=round(lastro,2);
-- quem já tinha caixa parado no Mercado Ilegal pode resgatar
update crims_economy.l227_limite q set tempo=greatest(q.tempo,round(1.2*crims_economy.l227_n(s.data::jsonb#>>'{l164,mk,cash}'),2)) from public.saves s where s.user_id=q.user_id and s.slot=q.slot and q.f='crime';
