# Lote 225 — economia autoritativa (modo rigoroso)

## Escopo desta etapa
- O jogo deixa de aceitar saves, saldos, relógio, rendimentos e prêmios calculados pelo navegador. As tabelas privadas de autorização, recibos e lançamentos não são graváveis pelos jogadores.
- Cada ação autorizada usa a identidade Auth, bloqueia o save, calcula com NUMERIC, reconcilia cada conta com os lançamentos, permite apenas uma escrita do payload exato e confirma tudo na mesma transação. A mesma requisição não paga duas vezes, mesmo após falha de rede.
- Saldo inicial e progresso são mantidos. Histórico anterior a v225 não é certificado retroativamente.
- Primeiro módulo disponível: transferências carteira/banco (0 = tudo); FII base 0,2% e carência de três dias, sem bônus/penalidades ainda não migrados; CDB com as taxas v140, juros no vencimento e principal separado do rendimento; trabalho básico R$150/10 energia/10 segundos; dormir R$1.000 e 60 segundos de intervalo, restaurando energia sem avanço do relógio financeiro.
- Tempo econômico: 20 minutos reais por dia, a partir da ativação, com apuração no próximo acesso/ação (até 30 dias por chamada, sem descartar os demais). IGF progressivo limitado ao ganho financeiro líquido verificado do dia e à liquidez, não resgata investimentos. Sem cobrança retroativa. O crédito legado de precisão bancária é preservado, mas indisponível para movimentação nesta etapa. CCoin e dívida existentes ficam preservados e sem novos movimentos.
- Trabalho básico não é ainda o sistema CLT completo; fome, sede, hospital, prisão e demais progressões antigas não avançam nessa etapa. Não há pagamento automático de empreendimentos, crimes, prestígio, jogos, aluguel, bônus, penalidades, prêmios ou CCoin enquanto não migrados. Sem criação/exclusão de saves e sem comandos de alteração de saldo antigos. Redefinição de senha permanece disponível.
- O painel v225 substitui temporariamente a interface online. O HTML integral da v224 é mantido como legado (mesmo blob Git), além de seus arquivos e histórico existentes. O painel só disponibiliza o legado enquanto a ativação permanece desligada.
- O livro-razão v224 continua a registrar deltas; o novo extrato v225 contém os comprovantes de origem efetivamente calculados pelo servidor. A classificação antiga não passa a ser comprovante de origem.
- O saldo histórico serve de abertura; sua origem anterior ainda não tem comprovação integral. Rendimentos futuros de aplicações históricas são calculados sobre o capital preservado. Contratos em condições desconhecidas precisam revisão, não são apagados.

## Implantação
1. Executar testes de regressão no PostgreSQL com transação revertida.
2. Instalar `dev/economia225.sql` com modo desligado.
3. Publicar painel e preservar `legado224.html` no mesmo commit.
4. Após autorização administrativa e confirmação da janela, executar `dev/ativar225.sql` como uma transação. Captura os valores atuais, sem escrita nos saves; revoga DML direto e suspende dois triggers administrativos legados para bloquear também alterações indiretas.
5. Conferir configuração, abertura, grants e painel. Não retornar à escrita client-side após a ativação sem revisão e autorização: permitir escrita antiga quebraria a garantia.
