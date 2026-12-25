# Crims Deluxe · Lote 223 — 25/12/2026

## Integridade econômica
- O servidor aceita gravações diretas a partir de v223, com versão compatível, carimbo do save íntegro e revisão de nuvem esperada. A comparação com a revisão ocorre atomicamente no PostgreSQL. Não há mais sobrescrita automática de conflitos com base no dia/prestígio. A própria cópia é preservada na recuperação.
- A proteção do servidor rejeita o padrão de nova duplicação de banco: banco anterior acima de R$ 1 trilhão, próximo entre 1,98× e 2,02×, e aumento simultâneo do patrimônio financeiro de pelo menos metade do banco anterior. Transferências carteira/banco/FII/CDB não são barradas simplesmente por dobrar o saldo bancário. Uma operação legítima excepcional que se enquadre na regra também exige análise.
- A auditoria existente continua append-only. Novas flags dão visibilidade a crescimento financeiro de 50%/R$ 1 milhão, crescimento absoluto de R$ 1 trilhão, duplicação bancária e entrada/saída de CCoin superior a 1.000. A view privada review223 reavalia registros antigos sem alterá-los.
- Cópias locais com carimbo divergente são guardadas. Se não houver cópia íntegra, o jogo pausa progresso e envio local até recuperação (nuvem ou backup válido). A recuperação de cópia mais antiga requer escolha explícita antes de sobrescrever a nuvem.
- Revogação de EXECUTE nos cinco triggers de salvamento/auditoria antigos, sem retirar os triggers e sem alterar RPCs de gameplay.

## Interface e cálculos
- A função de renda diária está no script principal antes do primeiro render; usa o dia de 20 minutos.
- Negócios: projeção marginal do próximo nível usa inc() antes/depois (imposto, sinergia, multiplicadores). Distribuição da renda líquida conjunta por cartão é uma estimativa proporcional.
- IR e salário mínimo exibem o dia completo; simulação CDB de 30 dias a 0,15% = R$ 10.460 para R$ 10.000, antes de bônus políticos. Corrigido texto de duração de dia e cálculo FII sem substituição global por valor monetário. Taxas de contratos antigos mantidas.

## Auditoria do incidente (nenhum estorno)
- Gean Beck: 24/12 às 10h02 (Brasília), banco R$ 889.928.371.164.432.900 -> R$ 1.779.858.145.903.185.400, v214 -> v215, patrimônio financeiro também subiu. Posterior aumento bancário foi transferência de dinheiro em mãos quase integral. Causa do novo episódio não conclusivamente demonstrada; assinatura bloqueada no servidor.
- Huguinho: dez saltos em v215/v216; um aumento de R$ 26,66 bilhões entre dias 10 e 21. Conta possui 60 prestígios e negócios de níveis 40–60; ausência de registro de crédito administrativo de CCoin para essa conta não prova origem indevida. As flags indicam revisão, não punição. Nenhuma conta ou valor foi ajustado por este lote.

## Limites
- Guarda de versão e revisão não é uma prova anti-cheat; o navegador ainda calcula a maior parte da economia. RPCs privilegiadas existentes não passam pela guarda de gravação direta. Proteção conservadora não bloqueia todas as anomalias possíveis. Rejeições não gravam a tentativa na tabela de saves (transação revertida; mensagem de log e cópia local preservada). Não é uma contabilidade de todas as ações.
- Requer atualização do navegador após publicação; saves antigos continuam legíveis.
- Testes: todos os scripts existentes e novo tests/lote223.test.cjs. SQL: dev/economia223.sql, aplicar somente após deploy do frontend.
