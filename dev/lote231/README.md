# Crims Deluxe · Lote 231 (28/12/2026)
Base Git: eba6925ab7de2a12658a9735148c019cd099de21 (v230).
Backup integral do repositório: branch backup/pre-lote231.
## Arquivos e execução
- `atividade231.sql`: criação independente de visitas, heartbeat e consulta administrativa.
- `economia231_prepare.sql`: tabelas privadas, valores exatos, regras sem gatilho.
- `economia231_observe.sql`: função de gatilho (somente observe inicialmente).
- `economia231_install.sql`: instalação do gatilho, após testes isolados.
- `precisao231.sql`: correção de multiplicação decimal em funções anteriores.
- `permissoes231.sql`: restrição de permissões específicas. Não revoga em massa.
- `economia231_activate.sql`: mudança isolada de modo, após publicar o v231 e testar.
- `lote231.js`, `lote231.css`, `build231.cjs`: fonte e gerador do index.
- `../../tests/lote231.test.cjs` e `../../tests/economia231.test.sql`: testes locais e do banco. O teste SQL usa transação revertida; não execute como migração.
## Escopo
O bloqueio não é uma migração de cada minigame. Ele impede aumento líquido de BRL, de CCoin e de dívidas/juros não comprovados vindos de saves autenticados. Transferência entre contas sem aumento líquido é permitida. Créditos administrativos continuam processados pela função administrativa do servidor. O saldo histórico não é alterado. Economia em modo rigoroso significa pagamentos locais suspensos; não se deve anunciar validação integral de propriedade, inventário, partidas ou patrimônio. Contratos CDB ficam em espera, conversão e loteria bloqueados. Dados enviados por versões antigas também passam pelo gatilho; nenhuma cópia de usuário é substituída se rejeitada.
Visitas: horário do servidor, heartbeat a cada 45s, saída explícita (best effort) ou estimada por 120s sem sinal; fechamento por inatividade é materializado ao próximo heartbeat do jogador/consulta administrativa. Não há histórico retroativo de entradas sem registros.
