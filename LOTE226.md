# Lote 226 — ampliação da economia autoritativa

**Estado:** preparado em branch, não publicado nem ativado. A produção permanece na v224. Instalação consolidada, substitui a instalação inativa v225 (não executar as duas definições sobre o mesmo banco).

## Ganhos e despesas migrados

| Módulo | Ações autorizadas | Regra / evidência |
|---|---|---|
| Banco/CDB/FII | depósito, saque, aplicação, resgate, vencimento, juros, imposto | Mantidos do modo rigoroso v225, mais bônus FII de prestígio autorizado pelo servidor. |
| Crédito bancário comum | empréstimo e amortização | R$ 10 mil por operação, limite do nível, juros 0,8%/dia e limite da dívida; sem crédito presidencial/ditatorial. |
| Trabalho e cuidado | trabalho, dormir, comida, água, bebida, hospital, fiança | Regras e custos definidos no servidor; prisão/hospital descontados pelo relógio do servidor. Dormir não antecipa o dia. |
| Crimes | 12 crimes do catálogo | Custo de energia, nível/prestígio, restrições de carreira, limite diário de automóvel, resultado aleatório seguro, multa, experiência e respeito; escala de rendas final v224. Apenas parte dos bônus de equipamentos, política, noite e condições especiais está implementada. |
| CCoin | câmbio de ciência e 7 minérios; pagamento de upgrades VIP de negócios e fábricas | Cotação fixa original, débito de recurso, precisão de 12 casas, comprovante dos estoques antes/depois. Limite de 10.000 lotes por chamada, com estoque mantido. Mineração e bolsa de minérios não migradas. |
| Prestígio | reinício explícito, seleção de benefícios permanentes | Exige R$ 1 milhão de patrimônio financeiro, sem dívida ou jogo/lote pendente. Arquiva save, preserva CCoin, conquistas, capítulos, força, recibos antigos e progresso permanente selecionado; R$ 2.000 iniciais e nenhum bônus monetário de prestígios anteriores. Relógio econômico continua monotônico. Patrimônio não financeiro não é aceito como prova nesta etapa. |
| Blackjack | início, pedir carta, parar, dobrar, liquidação | Cartas secretas em tabela privada, RNG criptográfico, prêmio e devolução do principal separados. Apostas R$ 100–1 milhão, sem pagamentos por mãos antigas. |
| Loteria | compra de bilhete, sorteio a cada 5 min reais, apuração | Até 10 bilhetes por sorteio, R$ 5 mil, número 1–2.000, prêmio com teto por nível e aproximação de 10 números conforme jogo. Sorteios privados por conta, realizados quando o servidor apura. |
| Negócios | oito negócios do catálogo, melhoria e receita diária | Fórmula de base v168/v221, demanda, sinergias, bônus conhecidos, prestígio em escala final; IR sobre essa base migrada e IGF sobre ganhos líquidos. Outros efeitos globais, território, política e boates especiais não entram. Gerência/marketing já registrados são considerados, novas contratações dessas funções pendentes. |
| Indústria/distribuição | melhorias, produção, compra de insumos, ampliação de armazém, compra e venda de 11 produtos | Receita e custo fixos do catálogo v224; quantidade, insumos, tempo, limite de estoque e pagamento validados e registrados. Estoque histórico acima da capacidade fica em revisão. Preços flutuantes, contratos e empregos industriais novos pendentes. Um lote de produção anterior estava em aberto no diagnóstico: preservado, sem crédito automático não comprovado. |
| Metas/história | 7 metas com índices originais e 4 capítulos iniciais | Ganhos por ações verificadas desde a ativação; marcadores anteriores preservados; metas já pagas não repetem. Os demais eventos e capítulos dependem de sistemas ainda pendentes. |
| Novas contas | criação única de save após autenticação/confirmar e-mail | Starter original de R$ 2 mil criado pelo servidor, com registro e proteção contra duplicação. |

A contabilização de receitas futuras usa como abertura os dados históricos presentes no servidor. Não prova a origem de valores/ativos anteriores. Não há estorno, reset administrativo ou publicação automática.

## Segurança

- public.saves: escritas diretas revogadas quando ativado. Triggers exigem uma autorização transacional privada que vincula o payload, tipo de operação, identidade, slot, nível, dia, saldo e versão. Rejeita inclusive RPCs legados privilegiados.
- Ações aceitam apenas identificadores e valores de operação (ex. principal/aposta/quantidade). Nenhuma ação aceita prêmio, resultado, saldo, relógio, cartas ou preço do cliente.
- UUID por ação, lock por save, reconciliamento exato dos saldos com lançamentos, comprovantes com antes/depois dos recursos e estoques. Receitas, prêmios, devoluções, taxas, câmbio e reinício distintos. Tabelas privadas com RLS e revogações.
- O jogador só lê o próprio extrato e comprovante. As cartas ocultas nunca são escritas no save visível.
- Sorteios e recompensas são apurados no acesso/ação; até 30 dias por chamada, sem descartar o backlog.
- Dados anteriores permanecem congelados nos módulos não migrados. O HTML integral da v224 continua em legado224.html e no histórico Git.

## Ainda não migrado integralmente — não liberar pagamentos antigos

- Corridas/autódromo, garagem, rachas, equipes, temporadas, futebol, basquete, copa, apostas esportivas e todos os torneios PvP.
- Hero Combat/Templo, RPG, cartas, missões, caça, combate, reinos, conquistas especiais, minijogos de habilidade, pôquer, dardos, sinuca etc.
- Imóveis/aluguel, boates especiais, política/guerra, gangues/territórios, bolsa, mineração/produção espacial, contratos industriais, mercado negro, vizinhos e transferências entre jogadores, loja VIP geral, recompensas ainda não mapeadas.
- Gestão administrativa, recuperação de backups e reset genérico: nenhuma rota antiga pode escrever no save. Prestígio e criação de save já têm rotas novas.

O modo rigoroso deve continuar bloqueando os pagamentos dessas áreas até que seus estados, resultados e critérios sejam simulados ou verificados no servidor. Não confundir este lote com migração completa de todas as mecânicas.

## Implantação e testes

1. Em banco de testes ou transação revertida, executar dev/economia226.sql seguido de um dos testes SQL, substituindo o marcador ACTIVATION_PLACEHOLDER pelo conteúdo de dev/ativar226.sql. Os testes criam somente identidades sintéticas e devem terminar em ROLLBACK.
2. Rodar node tests/lote226.test.cjs (simulação JS/DOM/rede; não é teste E2E em navegador real).
3. Após autorização, aplicar a migração consolidada inativa, publicar o painel e, por último, ativar em uma transação com abertura exata dos saves e revogação dos acessos de escrita antigos.
4. Conferir o saldo inicial e os privilégios após ativar. Nunca reativar pagamentos legados simplesmente removendo os triggers.

Arquivos de desenvolvimento: dev/modulos226.sql, dev/novo226.sql, dev/build226.py, dev/starter226.json. O build recompõe dev/economia226.sql usando dev/economia225.sql original da branch v225.
