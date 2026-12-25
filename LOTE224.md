# Crims Deluxe 3 · Lote 224 — Contabilidade centralizada (25/12/2026)

## Livro-razão e integridade
- Tabelas privadas append-only de lotes e lançamentos no Supabase, com trigger AFTER INSERT/UPDATE/DELETE em saves: o commit de saldo e de lançamentos é atômico. O save atual e seu histórico continuam intactos.
- Saldo de abertura dos saves existentes, separado de ganhos. Os históricos anteriores não são inventados.
- Para carteira, banco, FII, capital CDB, dívida, juros a creditar e CCoin, o diário local registra cada mutação discreta efetiva, com identificador, grupo, fonte técnica, dia, instante informado, valores antes/depois e contagem (acumulação contínua de renda passiva).
- O servidor concilia a sequência inteira de uma conta com as revisões anterior e atual, calcula diferenças em NUMERIC, rejeita detalhe inválido/repetido da contabilidade (sem retirar dinheiro), evita duplas contagens e não aceita o diário associado a uma revisão antiga. Cada lacuna gera um delta observado e uma flag. Replays não são lançados como prêmios.
- Transferências internas de dois lados com conservação exata são classificadas como transferências; empréstimos conciliados e vencimentos de CDB são discriminados. A view de grupos mostra o resultado líquido por moeda, sem somar BRL com CCoin nem considerar dívida como renda.
- Alertas privados sobre grandes créditos individuais, CCoin, lacunas, repetição e transbordamento de fila, além das proteções do Lote 223. Alertas não implicam fraude.
- Restrições RLS: jogadores só leem o próprio extrato; não têm acesso geral à auditoria nem podem alterar lançamentos. RPC de extrato é somente leitura, com paginação e decimais em texto para não perder precisão.
- Banco > Extrato contábil: valores confirmados, conta, moeda, classificação, saldo anterior e posterior, origem (declarada/observada), dia e data no servidor. A fila local só é removida após confirmação da nuvem.
- A compatibilidade da v223 é preservada durante a publicação. Operações feitas diretamente por RPCs antigas ou saves sem diário ficam registradas como deltas observados, sem origem detalhada.

## Limites importantes
O navegador ainda calcula parte da economia. A conciliação prova que os valores do relato fecham com as mudanças de saldo aceitas, mas não prova que um jogador fez a atividade declarada. Não é um motor econômico totalmente autoritativo. Jogadas antes de sincronizar ainda não estão no servidor. Ao criar o primeiro save, o saldo existente é abertura; sem revisão anterior não há como comprovar os eventos históricos. Renda passiva contínua é agrupada em intervalos e uma fila local de 512 eventos limita uso de armazenamento. Se houver estouro ou manipulação, o delta é preservado e marcado para revisão, sem inventar operações. Não há ajustes retroativos nem punições. Valores de BRL legados ainda usam Number no cliente; o servidor registra números exatos como recebidos, não recupera precisão já perdida.

## Validação
- testes JS existentes + tests/lote224.test.cjs: ganho, despesa, transferência, CDB/FII, CCoin, reset, fila, precisão, sincronização e regressão.
- tests/economia224.test.sql: tabela temporária isolada, reconciliação individual, transferência neutra, prêmio, despesa, CCoin, identificação de replay, delta legado, rollback atômico, RLS e identidade. Testar em transação revertida, sem gravação em saves dos jogadores.
- SQL de produção: dev/economia224.sql. Deve ser instalado antes de liberar o frontend para não deixar o extrato indisponível. Todas as alterações estão no mesmo commit; abertura não atualiza public.saves.
