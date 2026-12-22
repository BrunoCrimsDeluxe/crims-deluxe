# Crims Deluxe · Lote 212 — 22/12/2026

Correção: prestígio não pode apagar recibos de transações e tratar o histórico dos Vizinhos como pagamento novo. O registro `visto` do servidor e os IDs processados no save impedem o reprocessamento. Apenas ações de entrada pendentes são aplicadas. A confirmação no servidor só é enviada depois de persistir os efeitos e seus recibos na nuvem; se a confirmação falhar, o próximo processamento repete a confirmação, não a renda. Preservados ainda os recibos de prêmios arcanos, o marcador de comandos administrativos, identificação de conta, data de reset e a conversão monetária única. Prestígio continua reiniciando a carteira conforme a regra existente. Nenhum saldo atual foi modificado.

A v212 contém proteção no cliente atualizado; abas antigas continuam executando seu código anterior enquanto não forem recarregadas. Não foi introduzida uma nova transação server-side abrangente de todos os sistemas de renda.

Teste de regressão: `node tests/lote212.test.cjs`. Simula eventos antigos, crédito novo, falha na confirmação, prestígio e troca de conta. Os dados do teste são fictícios.
