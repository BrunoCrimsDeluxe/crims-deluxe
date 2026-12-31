# Lote 247 — Compatibilidade de lançamento (31/12/2026)

- Restabelece a execução clássica de gameplay e transações locais, inclusive hospital (consulta, remédios, vacinas, planos, alta), compras VIP e troca CCoin, casa, restaurante, mapa, clubes, futebol, corrida, indústria, academia, itens e patrimônios legados.
- Salvos do próprio jogador aceitam os movimentos locais; o histórico e o fiscal em observação continuam. Ganhos locais não representam prova independente de resultado.
- Banco oficial, instrumentos CDB/FII, loteria, bolsa oficial, Blackjack, Paciência e operações compartilhadas permanecem integrados ao servidor. Preservação de recibos e revisões. Não se altera nenhuma conta na instalação.
- SQL testado em transação revertida: crédito/débito, CCoin, depósito, recusas de saldo negativo, precisão inválida, manipulação de FII e escrita entre contas. Teste isolado extraindo funções reais de hospital aprovado; 10 scripts JS verificados sintaticamente. Não constitui prova de cada botão ou de multiplayer sob carga.
- Restauração da função anterior em rollback247.sql e backup completo da v246.
