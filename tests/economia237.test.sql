-- Lote 237: reset do mundo em dados sintéticos. Rodar SÓ numa cópia.
-- Sempre termina em ROLLBACK. Nunca executar em produção com COMMIT.
-- Pré-requisito: 01_reset_mundo237.sql aplicado na cópia; L231/L236 ligados como na produção.
begin;

do $$
declare
  adm uuid;
  jog uuid;
  n int;
  prev jsonb;
  users_before bigint;
  nick_before text;
  chat_before bigint;
  carta_before bigint;
  data_after text;
  pres_after int;
  lv_after int;
  gp_after double precision;
begin
  if to_regprocedure('public.admin_reset_mundo_preview()') is null then
    raise exception 'aplicar 01_reset_mundo237.sql antes deste teste';
  end if;

  select user_id into adm from public.adm limit 1;
  if adm is null then raise exception 'precisa de um admin em public.adm na cópia'; end if;
  select user_id into jog from public.profiles where user_id is distinct from adm limit 1;
  if jog is null then jog := adm; end if;

  -- JWT do administrador
  perform set_config('request.jwt.claim.sub', adm::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);

  if not public.is_adm() then raise exception 'jwt de admin não reconhecido'; end if;

  select count(*) into users_before from auth.users;
  select nick into nick_before from public.profiles where user_id = jog;
  select count(*) into chat_before from public.chat_msg;
  select count(*) into carta_before from public.cg_carta;

  -- Sujeira sintética: grava como servidor para os gates não recusarem o UPDATE de teste.
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', 'service_role', true);
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  update public.saves set money = 999999999, lv = 80, day = 40,
    data = json_build_object('money',999999999,'bank',50,'loan',0,'day',40,'lv',80,'xp',10,'pres',12,'l51r', coalesce(data::jsonb->>'l51r','old'))::text,
    stats = '{"nw":999999999,"pres":12,"gp":12345,"gn":"GangAntiga"}'::jsonb
    where user_id = jog;
  insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
    select user_id, slot, 12, 80, 10, 12, 80, clock_timestamp() from public.saves where user_id = jog
    on conflict (user_id,slot) do update set pres=12, lv=80, xp=10, grandfather_pres=12, grandfather_lv=80;
  insert into public.bolsa_pos(user_id,k,qtd,custo)
    select jog, k, 3, 1 from public.bolsa_ativo limit 1
    on conflict do nothing;
  insert into public.mg_gang(nome,dono,ativo) values ('GangReset237', jog, true);
  insert into public.chat_msg(de,de_nick,texto) values (jog, 'teste237', 'nao apagar no padrao');
  insert into public.farm_lote(lote,user_id,nick,d,at) values (99, jog, 'teste237', '{}'::jsonb, now())
    on conflict do nothing;

  perform set_config('request.jwt.claim.sub', adm::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);

  prev := public.admin_reset_mundo_preview();
  if coalesce((prev->>'ok')::boolean,false) is not true then raise exception 'preview falhou'; end if;
  if jsonb_array_length(prev->'tabelas') < 100 then raise exception 'preview incompleta %', jsonb_array_length(prev->'tabelas'); end if;
  if not exists(select 1 from jsonb_array_elements(prev->'tabelas') t where t->>'schema'='cd3_bb195' and t->>'tabela'='matches') then
    raise exception 'preview sem cd3_bb195.matches';
  end if;

  -- Confirmação errada não reseta
  begin
    perform public.admin_reset_mundo('nao');
    raise exception 'confirmação errada passou';
  exception when others then
    if sqlerrm = 'confirmação errada passou' then raise; end if;
  end;

  -- Recoloca JWT de admin: o reset troca para service_role na transação
  perform set_config('request.jwt.claim.sub', adm::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);

  n := public.admin_reset_mundo('RESETAR MUNDO'); -- padrões: keep chat/cartas, apaga gangs
  if n < 1 then raise exception 'reset devolveu %', n; end if;

  if (select count(*) from auth.users) is distinct from users_before then
    raise exception 'auth.users mudou';
  end if;
  if (select nick from public.profiles where user_id = jog) is distinct from nick_before then
    raise exception 'apelido mudou';
  end if;

  select data, lv into data_after, lv_after from public.saves where user_id = jog order by slot limit 1;
  if data_after is null then raise exception 'save sumiu'; end if;
  if (data_after::jsonb->>'money')::numeric is distinct from 5000 then raise exception 'money %', data_after; end if;
  if (data_after::jsonb->>'day')::int is distinct from 1 then raise exception 'day'; end if;
  if (data_after::jsonb->>'l51r') is null then raise exception 'sem l51r'; end if;
  if lv_after is distinct from 1 then raise exception 'lv %', lv_after; end if;

  select pres, lv into pres_after, lv_after from crims_economy.l236_progress where user_id = jog order by slot limit 1;
  if pres_after is distinct from 0 or lv_after is distinct from 1 then
    raise exception 'progresso L236 % %', pres_after, lv_after;
  end if;
  if exists(select 1 from crims_economy.l236_progress where grandfather_pres <> 0 or grandfather_lv <> 1) then
    raise exception 'grandfather antigo permaneceu';
  end if;
  if exists(select 1 from public.bolsa_pos) then raise exception 'bolsa_pos sobrou'; end if;
  if exists(select 1 from public.farm_lote) then raise exception 'farm_lote sobrou'; end if;
  if exists(select 1 from crims_economy.l233_asset) then raise exception 'l233_asset sobrou'; end if;
  if exists(select 1 from crims_economy.ledger224_entries) then raise exception 'ledger sobrou'; end if;
  if exists(select 1 from public.mg_gang) then raise exception 'gang padrão deveria sumir'; end if;
  if (select count(*) from public.chat_msg) < chat_before then raise exception 'chat padrão foi apagado'; end if;
  if (select count(*) from public.cg_carta) is distinct from carta_before then raise exception 'cartas padrão mudaram'; end if;
  if (select tesouro from public.gov where id=1) is distinct from 20000000 then raise exception 'tesouro'; end if;

  select gp into gp_after from public.ranking where user_id = jog;
  if coalesce(gp_after,0) <> 0 then raise exception 'ranking gp %', gp_after; end if;
  if exists(select 1 from public.ranking where pres <> 0 or lv > 1) then
    raise exception 'ranking ainda tem prestígio/nível antigo';
  end if;

  -- Cron-facing reopen: liga pode nascer de novo
  if not exists(select 1 from public.liga_temp where not fim) then
    raise exception 'liga_nova não reabriu temporada';
  end if;
  if not exists(select 1 from public.cg_tor where status='insc' and tipo='of') then
    raise exception 'cg_open(of) não reabriu campeonato oficial';
  end if;
  if not exists(select 1 from public.cg_tor where status='insc' and tipo='au') then
    raise exception 'cg_open(au) não reabriu campeonato autoral';
  end if;
  if to_regclass('cd3_bb195.matches') is not null and exists(select 1 from cd3_bb195.matches) then
    raise exception 'cd3_bb195.matches sobrou';
  end if;
  if to_regclass('cd3_bb195.queue') is not null and exists(select 1 from cd3_bb195.queue) then
    raise exception 'cd3_bb195.queue sobrou';
  end if;
  if to_regclass('cd3_bb204.matches') is not null and exists(select 1 from cd3_bb204.matches) then
    raise exception 'cd3_bb204.matches sobrou';
  end if;
  if to_regclass('cd3_bb204.queue') is not null and exists(select 1 from cd3_bb204.queue) then
    raise exception 'cd3_bb204.queue sobrou';
  end if;
  if to_regclass('cd3_pool208.matches') is not null and exists(select 1 from cd3_pool208.matches) then
    raise exception 'cd3_pool208.matches sobrou';
  end if;
  if to_regclass('cd3_pool208.queue') is not null and exists(select 1 from cd3_pool208.queue) then
    raise exception 'cd3_pool208.queue sobrou';
  end if;
end $$;

rollback;
