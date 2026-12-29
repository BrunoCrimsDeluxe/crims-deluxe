# Lote 237 — Resetar Mundo (temporada nova)
29/12/2026

O botão **Resetar Mundo** passa a zerar o jogo inteiro: saves, economia verificada (L224–L236), ranking, política, ligas, torneios, bolsa, fazenda, mapa, presença e as partidas PvP (`cd3_bb195`, `cd3_bb204`, `cd3_pool208`). Logins (`auth.users`), apelidos (`profiles`) e o papel de administrador (`adm`) permanecem.

Esta pasta **não** deve ser aplicada pela automação. O dono revisa, faz backup, aplica o SQL e só então usa o botão.

## O que o reset novo faz

1. Confere `is_adm()` e o texto exato `RESETAR MUNDO`.
2. Passa a gravar como servidor (`role=service_role` na transação) para os gates L231/L236 não recusarem o save mínimo `l51_reset`. Sem isso, com o L236 ligado, o reset das **outras** contas pode ser recusado como `WRONG_OWNER`.
3. Para cada conta em `auth.users`: grava ordem `l51_reset`, troca o save por `{l51r, day:1, money:5000, l53a}`, apaga histórico, zera época verificada (CDB/FII/ações/fábricas/prestígio) e reconstrói o ranking.
4. Zera o mundo online e reabre Liga/campeonatos para o `pg_cron` continuar.
5. Não mexe em `auth.users`.

O botão antigo continua chamando `admin_reset_mundo` só com `{confirma:"RESETAR MUNDO"}`. Os parâmetros extras têm padrão seguro.

### Padrão das opções

| Parâmetro | Padrão | Efeito |
|---|---|---|
| `apagar_chat` | `false` | Mantém `chat_msg` e `rua_msg` |
| `apagar_cartas` | `false` | Mantém `cg_carta` e `cg_loja` (zera vendas/faturado) |
| `apagar_gangs` | `true` | Apaga gangues, membros e convites |
| `apagar_auditoria` | `false` | Mantém `saves_audit_log`, `l231_rejections`, `l236_rejections` |

Anúncios do mercado (`cg_anuncio`) são sempre apagados: são economia da temporada, não o catálogo das cartas.

## Classificação de todas as tabelas

| Schema | Tabela | Classe | Reset |
|---|---|---|---|
| public | saves | RESET | reescreve save inicial |
| public | saves_hist | RESET | apaga |
| public | ranking | RESET | reconstrói |
| public | profiles | KEEP | apelidos |
| public | adm | KEEP | administradores |
| public | adm_cmd | KEEP | protocolo `l51_reset`; pendências marcadas aplicadas |
| public | el_cand / el_voto / el_res | RESET | apaga |
| public | el_mand | RESET | cargos vagos |
| public | dit_online | RESET | apaga |
| public | pol_lei / pol_voto | RESET | apaga |
| public | gov | RESET | tesouro 20.000.000 e índices 1 |
| public | gov_gasto | RESET | apaga |
| public | lei_dep / lei_dep_voto | RESET | apaga |
| public | gw_war / gw_pts | RESET | apaga |
| public | gg_ataque | RESET | apaga |
| public | liga_temp / liga_time / liga_jogo / liga_premio / liga_div | RESET | apaga e reabre temporada |
| public | fut_liga | RESET | apaga |
| public | cg_tor / cg_insc / cg_match | RESET | apaga e reabre campeonato |
| public | cg_anuncio | RESET | apaga anúncios |
| public | cg_lista / cg_lista_hist / cg_lista_editor | KEEP | lista oficial |
| public | cg_carta / cg_loja | OPTION | manter (padrão) |
| public | fb_tor / fb_insc / fb_match | RESET | apaga e reabre |
| public | cs_copa / cs_insc | RESET | apaga e reabre |
| public | cv_tor / cv_insc / cv_match | RESET | apaga e reabre |
| public | cq_mesa / cq_lugar | RESET | apaga |
| public | hc_heroi / hc_fila / hc_luta | RESET | apaga |
| public | viz_casa / viz_acao | RESET | apaga |
| public | viz_assoc | RESET | fundo e nível 0 |
| public | bolsa_pos / bolsa_trade / bolsa_tick | RESET | apaga |
| public | bolsa_ativo | RESET | preço inicial; nome/ícone/p0 ficam |
| public | farm_lote | RESET | apaga lotes |
| public | mapa_casa / mapa_on | RESET | apaga |
| public | jogador_on | RESET | apaga presença |
| public | chat_msg / rua_msg | OPTION | manter (padrão) |
| public | mg_gang / mg_mem / mg_conv | OPTION | apagar (padrão) |
| public | saves_audit_log | OPTION | manter (padrão) |
| crims_economy | l227_cfg / l227_sistema | KEEP | config/catálogo fiscal |
| crims_economy | l227_conta / l227_limite / l227_registro / l227_sorteio | RESET | apaga |
| crims_economy | l231_config | KEEP | modo estrito |
| crims_economy | l231_visits | RESET | apaga |
| crims_economy | l231_rejections | OPTION | manter (padrão) |
| crims_economy | l232_config | KEEP | `league_since` atualizado no reset |
| crims_economy | l232_cdb / l232_fii / l232_stock / l232_league_claim / l232_lot_round / l232_lot_ticket / l232_permits / l232_receipts | RESET | apaga |
| crims_economy | l233_config / l233_catalog | KEEP | config/catálogo |
| crims_economy | l233_asset / l233_batch / l233_stock / l233_shift / l233_job_xp / l233_dart / l233_quota | RESET | apaga |
| crims_economy | l236_config | KEEP | conferência de prestígio/nível |
| crims_economy | l236_progress | RESET | 0 prestígio, nível 1, XP 0, inclusive grandfather |
| crims_economy | l236_permits / l236_receipts | RESET | apaga |
| crims_economy | l236_rejections | OPTION | manter (padrão) |
| crims_economy | ledger224_batches / ledger224_entries | RESET | apaga |
| crims_economy | save_financial_history | RESET | apaga |
| cd3_bb195 | matches / queue | RESET | apaga basquete PvP (se o schema existir) |
| cd3_bb204 | matches / queue | RESET | apaga basquete arcade (se o schema existir) |
| cd3_pool208 | matches / queue | RESET | apaga sinuca online (se o schema existir) |

`auth.users` nunca entra no reset.

Todo `DELETE`/`UPDATE` de tabela inteira usa `WHERE TRUE`, porque o `safeupdate` do authenticator no Supabase recusa comando sem `WHERE`, inclusive dentro de RPC `SECURITY DEFINER`.

Views (`viz_lista`, `l227_resumo`, `ledger224_*`, `review223`) acompanham as tabelas-base.

## Backup antes de apertar o botão

Faça isto **antes** do reset. O reset não tem desfazer.

1. No painel do Supabase: **Database → Backups**. Confirme que existe backup recente (PITR se o plano tiver). Anote o horário.
2. Exporte um dump lógico (máquina sua, nunca cole a senha no chat):

```bash
# Schema + dados de public e crims_economy. Não inclui senhas de auth, mas inclui saves.
pg_dump "$DATABASE_URL" --schema=public --schema=crims_economy --schema=cd3_bb195 --schema=cd3_bb204 --schema=cd3_pool208 --format=custom --file="crims-antes-reset-$(date +%Y%m%d-%H%M).dump"

# Contas (sem isto não dá para religar saves aos logins)
pg_dump "$DATABASE_URL" --schema=auth --table=auth.users --table=auth.identities --format=custom --file="crims-auth-antes-reset-$(date +%Y%m%d-%H%M).dump"
```

3. Confira se o arquivo abre: `pg_restore --list crims-antes-reset-….dump | head`
4. Guarde também a prévia (JSON) do passo seguinte.

### Restaurar se o reset foi um erro

1. Pause o jogo (não publique outra versão no meio).
2. Restaure o dump **numa cópia/projeto de ensaio** primeiro, se puder.
3. Em produção, só com o backup em mãos:

```bash
pg_restore --clean --if-exists --no-owner --dbname="$DATABASE_URL" crims-antes-reset-….dump
```

4. Se os logins também precisarem voltar, restaure o dump de `auth` **antes** dos saves.
5. Confira `select count(*) from public.saves;` e um login de teste.
6. Não rode o reset de novo para “corrigir” um restore pela metade.

O backup automático do Supabase (Dashboard → Restore) é o caminho mais seguro se o dump falhar.

## Prévia (só leitura)

No SQL Editor, autenticado como o administrador **não** funciona: use o jogo ou a API com o token do admin.

No jogo v237: Sistema → **Prévia do reset**.

Na API (admin logado):

```http
POST /rest/v1/rpc/admin_reset_mundo_preview
```

A prévia devolve contagem por tabela, classe RESET/KEEP/OPTION e o padrão das opções. Não apaga nada.

SQL equivalente, só leitura, no editor (não chama o reset):

```sql
select * from crims_economy.l237_class() order by 1,2;
select count(*) from public.saves;
select count(*) from auth.users;
```

`l237_class` só existe depois de aplicar `01_reset_mundo237.sql`.

## Ordem de deploy

1. Backup (acima).
2. Aplicar `dev/lote237/01_reset_mundo237.sql` no SQL Editor. Isso **não** reseta o mundo; só troca as funções.
3. Rodar `tests/economia237.test.sql` **numa cópia**, dentro de `BEGIN … ROLLBACK`. Nunca na produção com `COMMIT`.
4. Publicar o cliente v237 (GitHub Pages).
5. No jogo: Prévia do reset. Conferir contagens.
6. Só então **Resetar Mundo**, digitando `RESETAR MUNDO`.
7. Pedir para os jogadores recarregarem. Cada aparelho vê `l51_reset` e começa do zero.

Se o SQL entrar antes do Pages, o botão antigo ainda chama só `confirma` e o reset novo já vale. A prévia só aparece no v237.

## Testes

- `node tests/lote237.test.cjs`
- `node tests/lote236.test.cjs` (continua válido em v237)
- `tests/economia237.test.sql` em cópia, sempre `ROLLBACK`
- Não executar `admin_reset_mundo` em produção para testar
