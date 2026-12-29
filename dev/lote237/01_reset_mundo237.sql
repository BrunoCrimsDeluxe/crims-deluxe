-- Lote 237: Resetar Mundo de verdade (temporada nova).
-- Aplicar só depois da revisão do dono. NÃO executar o reset a partir desta migration.
-- Ordem: backup → preview → este SQL → publicar v237 → só então o botão.
-- Não altera auth.users. Não desliga L231/L232/L233/L236.

-- ---------------------------------------------------------------------------
-- Classificação (public + crims_economy + PvP cd3_bb195/cd3_bb204/cd3_pool208). Views não entram.
-- DELETE/UPDATE de tabela inteira usam WHERE TRUE: o safeupdate do authenticator recusa comando sem WHERE.
-- RESET  = progresso de jogador ou estado do mundo
-- KEEP   = contas, apelidos, papéis, catálogo/config, protocolo de reset
-- OPTION = chat, cartas autorais, gangues, auditoria
-- ---------------------------------------------------------------------------

create or replace function crims_economy.l237_class()
returns table(schema_name text, table_name text, classe text, acao text, padrao text)
language sql immutable set search_path='' as $$
 values
  ('public','saves','RESET','reescrever save inicial','sempre'),
  ('public','saves_hist','RESET','apagar histórico de saves','sempre'),
  ('public','ranking','RESET','reconstruir ranking limpo','sempre'),
  ('public','el_cand','RESET','apagar candidaturas','sempre'),
  ('public','el_voto','RESET','apagar votos','sempre'),
  ('public','el_res','RESET','apagar resultados','sempre'),
  ('public','el_mand','RESET','esvaziar cargos','sempre'),
  ('public','dit_online','RESET','apagar ditaduras online','sempre'),
  ('public','pol_lei','RESET','apagar leis em votação/histórico político de leis','sempre'),
  ('public','pol_voto','RESET','apagar votos de lei','sempre'),
  ('public','gov','RESET','tesouro e índices iniciais','sempre'),
  ('public','gov_gasto','RESET','apagar gastos do governo','sempre'),
  ('public','lei_dep','RESET','apagar leis dos deputados','sempre'),
  ('public','lei_dep_voto','RESET','apagar votos de deputados','sempre'),
  ('public','gw_war','RESET','apagar guerras','sempre'),
  ('public','gw_pts','RESET','apagar pontos de guerra','sempre'),
  ('public','gg_ataque','RESET','apagar ataques de gangue','sempre'),
  ('public','liga_temp','RESET','encerrar e reabrir temporada','sempre'),
  ('public','liga_time','RESET','apagar times da liga','sempre'),
  ('public','liga_jogo','RESET','apagar jogos da liga','sempre'),
  ('public','liga_premio','RESET','apagar prêmios da liga','sempre'),
  ('public','liga_div','RESET','apagar divisões','sempre'),
  ('public','fut_liga','RESET','apagar tabela de futliga','sempre'),
  ('public','cg_tor','RESET','apagar campeonatos arcanos','sempre'),
  ('public','cg_insc','RESET','apagar inscrições arcanas','sempre'),
  ('public','cg_match','RESET','apagar partidas arcanas','sempre'),
  ('public','cg_anuncio','RESET','apagar anúncios do mercado de cartas','sempre'),
  ('public','fb_tor','RESET','apagar torneios de futebol','sempre'),
  ('public','fb_insc','RESET','apagar inscrições de futebol','sempre'),
  ('public','fb_match','RESET','apagar partidas de futebol','sempre'),
  ('public','cs_copa','RESET','apagar copas de sinuca','sempre'),
  ('public','cs_insc','RESET','apagar inscrições de sinuca','sempre'),
  ('public','cv_tor','RESET','apagar torneios de truco/uno','sempre'),
  ('public','cv_insc','RESET','apagar inscrições de truco/uno','sempre'),
  ('public','cv_match','RESET','apagar partidas de truco/uno','sempre'),
  ('public','cq_mesa','RESET','apagar mesas','sempre'),
  ('public','cq_lugar','RESET','apagar lugares','sempre'),
  ('public','hc_heroi','RESET','apagar heróis','sempre'),
  ('public','hc_fila','RESET','apagar fila','sempre'),
  ('public','hc_luta','RESET','apagar lutas','sempre'),
  ('public','viz_casa','RESET','apagar casas dos vizinhos','sempre'),
  ('public','viz_assoc','RESET','zerar fundo/nível da associação','sempre'),
  ('public','viz_acao','RESET','apagar ações dos vizinhos','sempre'),
  ('public','bolsa_pos','RESET','apagar posições','sempre'),
  ('public','bolsa_trade','RESET','apagar negócios','sempre'),
  ('public','bolsa_tick','RESET','apagar ticks de preço','sempre'),
  ('public','bolsa_ativo','RESET','repor preço inicial; definições ficam','sempre'),
  ('public','farm_lote','RESET','apagar lotes ocupados','sempre'),
  ('public','mapa_casa','RESET','apagar casas do mapa','sempre'),
  ('public','mapa_on','RESET','apagar presença no mapa','sempre'),
  ('public','jogador_on','RESET','apagar presença online','sempre'),
  ('public','profiles','KEEP','manter apelidos','sempre'),
  ('public','adm','KEEP','manter administradores','sempre'),
  ('public','adm_cmd','KEEP','manter protocolo l51_reset; marca pendências como aplicadas','sempre'),
  ('public','cg_lista','KEEP','lista oficial de cartas','sempre'),
  ('public','cg_lista_hist','KEEP','histórico da lista oficial','sempre'),
  ('public','cg_lista_editor','KEEP','editores da lista','sempre'),
  ('public','chat_msg','OPTION','histórico do chat','manter'),
  ('public','rua_msg','OPTION','mensagens da rua','manter'),
  ('public','cg_carta','OPTION','cartas criadas por jogadores','manter'),
  ('public','cg_loja','OPTION','lojas de cartas; zera vendas se mantidas','manter'),
  ('public','mg_gang','OPTION','gangues','apagar'),
  ('public','mg_mem','OPTION','membros de gangue','apagar'),
  ('public','mg_conv','OPTION','convites de gangue','apagar'),
  ('public','saves_audit_log','OPTION','auditoria de saves','manter'),
  ('crims_economy','l227_cfg','KEEP','modo fiscal','sempre'),
  ('crims_economy','l227_sistema','KEEP','catálogo de limites fiscais','sempre'),
  ('crims_economy','l227_conta','RESET','apagar contas fiscais','sempre'),
  ('crims_economy','l227_limite','RESET','apagar limites por jogador','sempre'),
  ('crims_economy','l227_registro','RESET','apagar registros fiscais','sempre'),
  ('crims_economy','l227_sorteio','RESET','apagar sorteios da loteria antiga','sempre'),
  ('crims_economy','l231_config','KEEP','modo estrito L231','sempre'),
  ('crims_economy','l231_visits','RESET','apagar visitas','sempre'),
  ('crims_economy','l231_rejections','OPTION','recusas L231','manter'),
  ('crims_economy','l232_config','KEEP','liga L232; league_since atualizado no reset','sempre'),
  ('crims_economy','l232_cdb','RESET','apagar CDB','sempre'),
  ('crims_economy','l232_fii','RESET','apagar FII','sempre'),
  ('crims_economy','l232_stock','RESET','apagar estoque verificado da bolsa','sempre'),
  ('crims_economy','l232_league_claim','RESET','apagar resgates da liga','sempre'),
  ('crims_economy','l232_lot_ticket','RESET','apagar bilhetes','sempre'),
  ('crims_economy','l232_lot_round','RESET','apagar rodadas de loteria','sempre'),
  ('crims_economy','l232_permits','RESET','apagar permissões pendentes','sempre'),
  ('crims_economy','l232_receipts','RESET','apagar recibos L232','sempre'),
  ('crims_economy','l233_config','KEEP','liga L233','sempre'),
  ('crims_economy','l233_catalog','KEEP','catálogo de negócios/fábricas/empregos','sempre'),
  ('crims_economy','l233_asset','RESET','apagar ativos da época anterior','sempre'),
  ('crims_economy','l233_batch','RESET','apagar lotes de fábrica','sempre'),
  ('crims_economy','l233_stock','RESET','apagar estoque produtivo','sempre'),
  ('crims_economy','l233_shift','RESET','apagar turnos','sempre'),
  ('crims_economy','l233_job_xp','RESET','apagar XP de emprego','sempre'),
  ('crims_economy','l233_dart','RESET','apagar dardos','sempre'),
  ('crims_economy','l233_quota','RESET','apagar cotas','sempre'),
  ('crims_economy','l236_config','KEEP','liga L236','sempre'),
  ('crims_economy','l236_progress','RESET','prestígio/nível conferidos voltam a 0/1','sempre'),
  ('crims_economy','l236_permits','RESET','apagar permissões de prestígio','sempre'),
  ('crims_economy','l236_receipts','RESET','apagar recibos L236','sempre'),
  ('crims_economy','l236_rejections','OPTION','recusas L236','manter'),
  ('crims_economy','ledger224_batches','RESET','apagar lotes do livro-caixa','sempre'),
  ('crims_economy','ledger224_entries','RESET','apagar lançamentos do livro-caixa','sempre'),
  ('crims_economy','save_financial_history','RESET','apagar histórico financeiro','sempre'),
  ('cd3_bb195','matches','RESET','apagar partidas de basquete PvP','sempre'),
  ('cd3_bb195','queue','RESET','apagar fila de basquete PvP','sempre'),
  ('cd3_bb204','matches','RESET','apagar partidas de basquete arcade','sempre'),
  ('cd3_bb204','queue','RESET','apagar fila de basquete arcade','sempre'),
  ('cd3_pool208','matches','RESET','apagar partidas de sinuca online','sempre'),
  ('cd3_pool208','queue','RESET','apagar fila de sinuca online','sempre')
$$;

revoke all on function crims_economy.l237_class() from public, anon, authenticated;

create or replace function crims_economy.l237_as_server()
returns void language plpgsql set search_path='' as $$
begin
  -- Gates L231/L236 deixam passar quando não há JWT de jogador (auth.uid nulo e role fora de anon/authenticated).
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', 'service_role', true);
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
end $$;

revoke all on function crims_economy.l237_as_server() from public, anon, authenticated;

create or replace function crims_economy.l237_seq(p_schema text, p_table text, p_col text)
returns void language plpgsql set search_path='' as $$
declare seq text; mx bigint;
begin
  if to_regclass(format('%I.%I', p_schema, p_table)) is null then return; end if;
  seq := pg_get_serial_sequence(format('%I.%I', p_schema, p_table), p_col);
  if seq is null then return; end if;
  execute format('select coalesce(max(%I),0) from %I.%I', p_col, p_schema, p_table) into mx;
  if mx < 1 then perform setval(seq::regclass, 1, false);
  else perform setval(seq::regclass, mx, true);
  end if;
end $$;

revoke all on function crims_economy.l237_seq(text,text,text) from public, anon, authenticated;

create or replace function crims_economy.l237_reset_conta(p_alvo uuid, p_por uuid)
returns void language plpgsql security definer set search_path='' as $$
declare r text := to_jsonb(clock_timestamp()) #>> '{}'; novo text; mx bigint; sl smallint;
begin
  if p_alvo is null then raise exception 'Conta não encontrada.'; end if;
  if not exists (select 1 from auth.users u where u.id = p_alvo) then raise exception 'Conta não encontrada.'; end if;
  update public.adm_cmd set aplicado_at = now(), srv_at = coalesce(srv_at, now())
   where alvo = p_alvo and aplicado_at is null;
  insert into public.adm_cmd (alvo, op, path, v, por) values (p_alvo, 'set', 'l51_reset', to_jsonb(r), p_por);
  select coalesce(max(id), 0) into mx from public.adm_cmd where alvo = p_alvo;
  novo := json_build_object('l51r', r, 'day', 1, 'money', 5000, 'l53a', mx)::text;
  update public.saves set data = novo, day = 1, lv = 1, money = 5000, stats = null where user_id = p_alvo;
  delete from public.saves_hist where user_id = p_alvo;
  -- Época verificada: l232_reset_at lê o último l51_reset. Apagar o progresso antigo evita herança.
  delete from crims_economy.l227_conta where user_id = p_alvo;
  delete from crims_economy.l227_limite where user_id = p_alvo;
  delete from crims_economy.l227_registro where user_id = p_alvo;
  delete from crims_economy.l227_sorteio where user_id = p_alvo;
  delete from crims_economy.l232_cdb where user_id = p_alvo;
  delete from crims_economy.l232_fii where user_id = p_alvo;
  delete from crims_economy.l232_stock where user_id = p_alvo;
  delete from crims_economy.l232_league_claim where user_id = p_alvo;
  delete from crims_economy.l232_lot_ticket where user_id = p_alvo;
  delete from crims_economy.l232_permits where user_id = p_alvo;
  delete from crims_economy.l232_receipts where user_id = p_alvo;
  delete from crims_economy.l233_asset where user_id = p_alvo;
  delete from crims_economy.l233_batch where user_id = p_alvo;
  delete from crims_economy.l233_stock where user_id = p_alvo;
  delete from crims_economy.l233_shift where user_id = p_alvo;
  delete from crims_economy.l233_job_xp where user_id = p_alvo;
  delete from crims_economy.l233_dart where user_id = p_alvo;
  delete from crims_economy.l233_quota where user_id = p_alvo;
  delete from crims_economy.l236_permits where user_id = p_alvo;
  delete from crims_economy.l236_receipts where user_id = p_alvo;
  delete from public.bolsa_pos where user_id = p_alvo;
  for sl in select s.slot from public.saves s where s.user_id = p_alvo loop
    insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
    values (p_alvo, sl, 0, 1, 0, 0, 1, clock_timestamp())
    on conflict (user_id, slot) do update
      set pres=0, lv=1, xp=0, grandfather_pres=0, grandfather_lv=1, seen_at=clock_timestamp();
  end loop;
  -- Saves de slots que sumiram não devem deixar prestígio antigo no ranking.
  delete from crims_economy.l236_progress p
   where p.user_id = p_alvo
     and not exists (select 1 from public.saves s where s.user_id=p_alvo and s.slot=p.slot);
  perform public.rk_refresh(p_alvo);
end $$;

revoke all on function crims_economy.l237_reset_conta(uuid,uuid) from public, anon, authenticated;

create or replace function public.admin_reset(alvo uuid)
returns text language plpgsql security definer set search_path='' as $$
declare por uuid := auth.uid(); r text;
begin
  if not public.is_adm() then raise exception 'Só o administrador pode resetar contas.'; end if;
  if not exists (select 1 from auth.users where id = alvo) then raise exception 'Conta não encontrada.'; end if;
  perform crims_economy.l237_as_server();
  perform crims_economy.l237_reset_conta(alvo, por);
  select c.v #>> '{}' into r from public.adm_cmd c
   where c.alvo = admin_reset.alvo and c.path = 'l51_reset' order by c.id desc limit 1;
  return r;
end $$;

revoke all on function public.admin_reset(uuid) from public, anon;
grant execute on function public.admin_reset(uuid) to authenticated;

create or replace function public.admin_reset_mundo_preview()
returns jsonb language plpgsql security definer set search_path='' as $$
declare rec record; n bigint; itens jsonb := '[]'::jsonb; contas bigint; saves bigint;
begin
  if not public.is_adm() then raise exception 'Só o administrador pode ver a prévia do reset.'; end if;
  select count(*) into contas from auth.users;
  select count(*) into saves from public.saves;
  for rec in select * from crims_economy.l237_class() order by schema_name, table_name loop
    if to_regclass(format('%I.%I', rec.schema_name, rec.table_name)) is null then n := 0;
    else execute format('select count(*) from %I.%I', rec.schema_name, rec.table_name) into n;
    end if;
    itens := itens || jsonb_build_array(jsonb_build_object(
      'schema', rec.schema_name,
      'tabela', rec.table_name,
      'classe', rec.classe,
      'acao', rec.acao,
      'padrao', rec.padrao,
      'linhas', n
    ));
  end loop;
  return jsonb_build_object(
    'ok', true,
    'contas', contas,
    'saves', saves,
    'auth_users_inalterados', true,
    'padrao', jsonb_build_object(
      'apagar_chat', false,
      'apagar_cartas', false,
      'apagar_gangs', true,
      'apagar_auditoria', false
    ),
    'tabelas', itens
  );
end $$;

revoke all on function public.admin_reset_mundo_preview() from public, anon;
grant execute on function public.admin_reset_mundo_preview() to authenticated;

drop function if exists public.admin_reset_mundo(text);

create or replace function public.admin_reset_mundo(
  confirma text,
  apagar_chat boolean default false,
  apagar_cartas boolean default false,
  apagar_gangs boolean default true,
  apagar_auditoria boolean default false
) returns integer
language plpgsql security definer set search_path='' as $$
declare u record; n integer := 0; por uuid := auth.uid(); atual integer;
begin
  if not public.is_adm() then raise exception 'Só o administrador pode resetar o mundo.'; end if;
  if confirma is distinct from 'RESETAR MUNDO' then raise exception 'Confirmação errada.'; end if;

  -- A partir daqui as escritas passam pelos gates como operação de servidor.
  perform crims_economy.l237_as_server();
  atual := public.el_ciclo();

  for u in select id from auth.users loop
    perform crims_economy.l237_reset_conta(u.id, por);
    n := n + 1;
  end loop;

  -- Mundo online
  update public.gov set tax = 1, juros = 1, seg = 1, sal = 1, ind = 1, mil = 1, ext = 1, laws = '{}', proj = '{}', tesouro = 20000000,
    por = null, admin_on = false, admin_uid = null, admin_nick = null, el_auto = false, mundo_at = now(), updated_at = now(), arrec_at = now()
    where id = 1;
  delete from public.el_voto where true;
  delete from public.el_cand where true;
  delete from public.el_res where true;
  update public.el_mand set user_id = null, nick = 'Vago', decreto = null, votos = 0 where true;
  delete from public.dit_online where true;
  delete from public.pol_voto where true;
  delete from public.pol_lei where true;
  delete from public.gov_gasto where true;
  delete from public.lei_dep_voto where true;
  delete from public.lei_dep where true;
  delete from public.gw_pts where true;
  delete from public.gw_war where true;
  delete from public.gg_ataque where true;
  delete from public.liga_premio where true;
  delete from public.liga_jogo where true;
  delete from public.liga_time where true;
  delete from public.liga_div where true;
  delete from public.liga_temp where true;
  delete from public.fut_liga where true;
  delete from public.cg_match where true;
  delete from public.cg_insc where true;
  delete from public.cg_tor where true;
  delete from public.cg_anuncio where true;
  delete from public.fb_match where true;
  delete from public.fb_insc where true;
  delete from public.fb_tor where true;
  delete from public.cs_insc where true;
  delete from public.cs_copa where true;
  delete from public.cv_match where true;
  delete from public.cv_insc where true;
  delete from public.cv_tor where true;
  delete from public.cq_lugar where true;
  delete from public.cq_mesa where true;
  delete from public.hc_luta where true;
  delete from public.hc_fila where true;
  delete from public.hc_heroi where true;
  delete from public.viz_acao where true;
  delete from public.viz_casa where true;
  update public.viz_assoc set fundo = 0, nivel = 0, updated_at = now() where true;
  delete from public.bolsa_trade where true;
  delete from public.bolsa_pos where true;
  delete from public.bolsa_tick where true;
  update public.bolsa_ativo set q = 100000, r = round(100000 * p0, 10), vol = 0, n = 0, tn = 0, updated_at = now() where p0 is not null;
  delete from public.farm_lote where true;
  delete from public.mapa_casa where true;
  delete from public.mapa_on where true;
  delete from public.jogador_on where true;

  -- Economia verificada restante (recibos/épocas globais)
  delete from crims_economy.ledger224_entries where true;
  delete from crims_economy.ledger224_batches where true;
  delete from crims_economy.save_financial_history where true;
  delete from crims_economy.l227_registro where true;
  delete from crims_economy.l227_sorteio where true;
  delete from crims_economy.l227_limite where true;
  delete from crims_economy.l227_conta where true;
  delete from crims_economy.l231_visits where true;
  delete from crims_economy.l232_lot_ticket where true;
  delete from crims_economy.l232_lot_round where true;
  delete from crims_economy.l232_permits where true;
  delete from crims_economy.l232_receipts where true;
  delete from crims_economy.l232_cdb where true;
  delete from crims_economy.l232_fii where true;
  delete from crims_economy.l232_stock where true;
  delete from crims_economy.l232_league_claim where true;
  delete from crims_economy.l233_batch where true;
  delete from crims_economy.l233_stock where true;
  delete from crims_economy.l233_asset where true;
  delete from crims_economy.l233_shift where true;
  delete from crims_economy.l233_job_xp where true;
  delete from crims_economy.l233_dart where true;
  delete from crims_economy.l233_quota where true;
  delete from crims_economy.l236_permits where true;
  delete from crims_economy.l236_receipts where true;
  update crims_economy.l232_config set league_since = clock_timestamp() where id = 1;

  if coalesce(apagar_chat, false) then
    delete from public.chat_msg where true;
    delete from public.rua_msg where true;
  end if;
  if coalesce(apagar_cartas, false) then
    delete from public.cg_carta where true;
    delete from public.cg_loja where true;
  else
    update public.cg_loja set vendas = 0, faturado = 0 where true;
  end if;
  if coalesce(apagar_gangs, true) then
    delete from public.mg_conv where true;
    delete from public.mg_mem where true;
    delete from public.mg_gang where true;
  end if;
  if coalesce(apagar_auditoria, false) then
    delete from public.saves_audit_log where true;
    delete from crims_economy.l231_rejections where true;
    delete from crims_economy.l236_rejections where true;
  end if;

  -- PvP em schemas próprios: some se o schema ainda não existir nesta cópia.
  if to_regclass('cd3_bb195.matches') is not null then delete from cd3_bb195.matches where true; end if;
  if to_regclass('cd3_bb195.queue') is not null then delete from cd3_bb195.queue where true; end if;
  if to_regclass('cd3_bb204.matches') is not null then delete from cd3_bb204.matches where true; end if;
  if to_regclass('cd3_bb204.queue') is not null then delete from cd3_bb204.queue where true; end if;
  if to_regclass('cd3_pool208.matches') is not null then delete from cd3_pool208.matches where true; end if;
  if to_regclass('cd3_pool208.queue') is not null then delete from cd3_pool208.queue where true; end if;

  -- Ranking limpo: gp/gang já saem do save zerado; reconstrói todo mundo.
  update public.ranking set gp = 0, gang = null, gp_at = null, lv = 1, day = 1, nw = 5000, res = 0, pw = 0, pres = 0 where true;
  for u in select user_id from public.profiles loop
    perform public.rk_refresh(u.user_id);
  end loop;

  -- Sequências: tabelas esvaziadas voltam a 1; adm_cmd e o que ficou continuam.
  perform crims_economy.l237_seq('public','saves_hist','id');
  perform crims_economy.l237_seq('public','bolsa_trade','id');
  perform crims_economy.l237_seq('public','cg_anuncio','id');
  perform crims_economy.l237_seq('public','cg_match','id');
  perform crims_economy.l237_seq('public','cg_tor','id');
  perform crims_economy.l237_seq('public','cq_mesa','id');
  perform crims_economy.l237_seq('public','cs_copa','id');
  perform crims_economy.l237_seq('public','cv_match','id');
  perform crims_economy.l237_seq('public','cv_tor','id');
  perform crims_economy.l237_seq('public','fb_match','id');
  perform crims_economy.l237_seq('public','fb_tor','id');
  perform crims_economy.l237_seq('public','gg_ataque','id');
  perform crims_economy.l237_seq('public','gov_gasto','id');
  perform crims_economy.l237_seq('public','gw_war','id');
  perform crims_economy.l237_seq('public','hc_luta','id');
  perform crims_economy.l237_seq('public','lei_dep','id');
  perform crims_economy.l237_seq('public','liga_premio','id');
  perform crims_economy.l237_seq('public','liga_temp','id');
  perform crims_economy.l237_seq('public','pol_lei','id');
  perform crims_economy.l237_seq('public','viz_acao','id');
  perform crims_economy.l237_seq('crims_economy','l227_registro','id');
  perform crims_economy.l237_seq('crims_economy','l227_sorteio','id');
  perform crims_economy.l237_seq('crims_economy','l231_visits','id');
  perform crims_economy.l237_seq('crims_economy','l236_receipts','id');
  perform crims_economy.l237_seq('crims_economy','ledger224_batches','id');
  perform crims_economy.l237_seq('crims_economy','ledger224_entries','id');
  perform crims_economy.l237_seq('crims_economy','save_financial_history','id');
  perform crims_economy.l237_seq('cd3_bb195','matches','id');
  perform crims_economy.l237_seq('cd3_bb195','queue','uid');
  perform crims_economy.l237_seq('cd3_bb204','matches','id');
  perform crims_economy.l237_seq('cd3_bb204','queue','uid');
  perform crims_economy.l237_seq('cd3_pool208','matches','id');
  perform crims_economy.l237_seq('cd3_pool208','queue','uid');
  if coalesce(apagar_chat, false) then
    perform crims_economy.l237_seq('public','chat_msg','id');
    perform crims_economy.l237_seq('public','rua_msg','id');
  end if;
  if coalesce(apagar_cartas, false) then
    perform crims_economy.l237_seq('public','cg_carta','num');
  end if;
  if coalesce(apagar_gangs, true) then
    perform crims_economy.l237_seq('public','mg_conv','id');
    perform crims_economy.l237_seq('public','mg_gang','id');
  end if;
  if coalesce(apagar_auditoria, false) then
    perform crims_economy.l237_seq('public','saves_audit_log','id');
    perform crims_economy.l237_seq('crims_economy','l231_rejections','id');
    perform crims_economy.l237_seq('crims_economy','l236_rejections','id');
  end if;

  -- Reabre temporada/torneios. liga_nova exige jwt.claims vazio (cron).
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);
  perform set_config('request.jwt.claims', '', true);
  begin perform public.liga_nova(); exception when others then null; end;
  begin perform public.cg_open('of'); exception when others then null; end;
  begin perform public.cg_open('au'); exception when others then null; end;
  begin perform public.fb_open(); exception when others then null; end;
  begin perform public.cs_open(); exception when others then null; end;
  begin perform public.cv_open(); exception when others then null; end;

  -- silencia aviso de variável só de documentação do ciclo eleitoral
  perform atual;
  return n;
end $$;

revoke all on function public.admin_reset_mundo(text,boolean,boolean,boolean,boolean) from public, anon;
grant execute on function public.admin_reset_mundo(text,boolean,boolean,boolean,boolean) to authenticated;

comment on function public.admin_reset_mundo(text,boolean,boolean,boolean,boolean) is
  'Lote 237: reset atômico do mundo. Padrão: mantém chat e cartas autorais; apaga gangues; mantém auditoria. Confirmação RESETAR MUNDO.';
comment on function public.admin_reset_mundo_preview() is
  'Lote 237: prévia só leitura, só admin, com contagem por tabela.';
