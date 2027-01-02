# CRIMS SENTINEL — Lote 250 (candidato, ainda não publicado)

02/01/2027 · Base de produção confirmada: Lote 249, commit
`b542d26b1f2cf4928df8d3e62ce716fa6b54a2cc`.
Ponto de restauração GitHub: `backup-lote249-sentinel`.
`index.html` mantido byte a byte (Git blob `baae843957a2ee5e3622b6972a1ff4e5b3abb70c`).
Não foi migrada a economia nem alterado o fluxo de salvamento, nenhum bloqueio foi aplicado.

## Arquitetura
- `sentinel.html`: painel independente, autenticação via sessão já existente no jogo (sem solicitar senha ou renovar token), acesso restringido no banco à função administrativa existente `public.is_adm()`. Caixa de alertas persistente e atualização a cada minuto enquanto visível. Sem envio de e-mail/push; acesso pelo endereço da página após publicação.
- `migration250.sql`: somente novos objetos; sem triggers em saves, sem alterações nas tabelas, funções ou jobs anteriores. Leitura dos registros de auditoria, ledger, comprovantes, patrimônio líquido financeiro (saldo, banco, CDB, FII menos empréstimo), CCoin e instantâneos dos saves. Exclusão de lotes com prova integral/admin na soma dos ganhos sem prova; alertas históricos são indícios. Ordens administrativas do período são exibidas para auxiliar análise.
- `enable250.sql`: habilitação separada (um job pg_cron, minuto 17 de cada hora, analisa janelas horárias fechadas; recupera até 24 horas). Auditoria da última semana civil completa de Brasília, uma vez por semana. Instantâneo inicial é referência, não reconstituição histórica. Sem varredura síncrona durante o jogo.
- Crescimento de dinheiro/CCoin, saltos de nível/prestígio/poder, crescimento de contagem de boates/imóveis e IDs repetidos de imóveis são sinais de triagem, jamais prova de fraude. A política de alerta inicial é conservadora e precisa de calibração com dados reais. Estoque/item individual, fraudes lentas, operações nunca sincronizadas, ativos fora dos campos conhecidos e ganhos encobertos por gastos não têm cobertura integral.
- RLS e privilégios explícitos: jogador comum não vê alertas; decisões somente para administrador reconhecido pelo servidor. Justificativa obrigatória, estado persistido, confirmação textual e confirmação visual para solicitação de bloqueio. **Solicitação não executa um bloqueio.** A ação efetiva, se decidida por Bruno, é manual no painel oficial Supabase Auth. Nenhum código do Sentinel escreve em auth.users, saves, ledger ou ranking.
- O projeto é público; regras de triagem não devem ser tratadas como segredo ou mecanismo à prova de adulteração.

## Validação isolada
Com Node 24: dentro de dev/lote250, `npm ci` e `npm test`.
- PostgreSQL local embutido (PGlite), tabelas sintéticas com nomes/colunas conferidos no Supabase. Provas integrais e administrativas, alertas semanais/horários, persistência, duplicatas, save inválido, controles de acesso, decisão do administrador, cron simulado e rollback: PASS.
- DOM simulado (JSDOM): sessão admin/autenticação negada, conteúdo não confiável escapado, confirmação, troca de sessão: PASS.
- Regressão L249 `node dev/lote249/test249.cjs`: PASS.
- Não executado: navegador visual real, job pg_cron real, migração/endpoint no Supabase ativo. Não criadas contas de teste em produção.
- Dependências de teste apenas, não usadas pelo cliente publicado.

## Publicação após aprovação
1. Conferir HEAD atual, hash da versão 249 e backup; revisar o PR. Não sobrescrever alterações posteriores.
2. Aplicar migration250.sql no Supabase (como migration), verificar objetos, grants, RLS, admin e jogador comum, verificar advisors. Não habilitar o job até validação. Testar consulta/permissão sem modificar contas reais.
3. Publicar a página independente, verificar acesso com sessão administrativa. Manter index.html sem alteração.
4. Habilitar enable250.sql; conferir cron.job e execução/latência em cron.job_run_details. Monitorar custo e alertas falsos em beta; ajustar a triagem sem alterar a economia.
5. O painel é uma caixa de mensagens administrativas interna, não notificação externa.

## Retorno — comando do Bruno: "Voltar a versão 249"
1. Rodar rollback250.sql: desagenda exclusivamente o job Sentinel e revoga acesso às tabelas/RPC novas; preserva os registros de auditoria e decisões.
2. Reverter apenas o commit de publicação do Sentinel (se publicado), mantendo o histórico e quaisquer mudanças legítimas posteriores; conferir hash de index da versão 249. Branch backup acima contém a referência imutável anterior.
3. Conferir que os jobs antigos e saves continuam ativos, sem restaurar saldos, contas ou progresso de snapshots antigos. Uma sanção manual anterior do administrador não é desfeita automaticamente.
4. Se ainda não publicado/ativado, não há alteração na produção para reverter; basta abandonar o candidato.
