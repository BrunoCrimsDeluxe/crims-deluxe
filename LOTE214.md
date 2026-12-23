# Crims Deluxe · Lote 214 — 23/12/2026

Atualização econômica solicitada como Lote 213, renumerada porque o Lote 213 do mapa e da Lista de Cartas já foi publicado. As alterações desse lote foram preservadas.

- Tesouro da Ditadura independente do saldo bancário. A cópia antiga do banco no campo do Tesouro é descartada como espelho público; o saldo privado não é estornado nem duplicado. Para o jogo online o Tesouro público vem de `gov`.
- CCoin: saldo em subunidades inteiras de 12 casas (`l82.ccu`), armazenado como string JSON, com espelho numérico para compatibilidade. Compra, câmbio, prêmios, venda e ajuste administrativo atualizam o saldo em precisão fixa. O prestígio mantém a precisão. O servidor aplica alterações administrativas de CCoin em numeric.
- Compras VIP e melhorias não inserem dinheiro temporário na carteira. Depósitos, saques, pagamentos centrais e aplicações/resgates explícitos verificam a representabilidade antes de movimentar valores. Rendimentos de CDB/FII e créditos bancários principais acumulam resíduos não representáveis em `l214BankCarry`. Não reduz saldos históricos. O restante do motor de R$ continua usando Number; uma conversão integral de todos os minijogos para contabilidade fixa exige outro lote.
- Patrimônio em reais contabiliza o custo de níveis de negócio até 20; os níveis pagos em CCoin não adicionam um custo hipotético exponencial em reais. Ranking é recalculado à medida que os clientes atualizados salvam.
- Supabase: a trilha privada `crims_economy.save_financial_history` registra baseline, deltas, saldos e alertas por salvamento, incluindo CCoin exato, banco, CDB, FII, dívida e reservas de precisão. Não é uma reconstrução retroativa nem um livro-razão autoritativo de cada ação no navegador. Mantém o histórico anterior. Não há acesso direto à trilha pelo jogador.
- A proteção do servidor exige versão 214 ou superior e marcador correspondente nas gravações diretas autenticadas. Não altera fluxos privilegiados internos, leitura de saves nem contas existentes. A versão declarada não é uma defesa contra um cliente modificado; a prevenção total requer cálculo autoritativo no servidor.

Teste local: `node tests/lote214.test.cjs`. Testes anteriores preservados, com o harness do Lote 211 carregando a função adicional de precisão.
