# Lote 240 — o que estava pausado volta pelo servidor
29/12/2026

## Ordem
1. `01_prepare240.sql`
2. `02_apply240.sql`
3. `03_activate240.sql`
4. `05_fix240.sql`
5. `06_review240.sql`
6. `07_final240.sql`
7. `08_settle240.sql`
8. `09_touch240.sql`
9. Publicar o cliente v240
10. `04_version_gate240.sql`

Empréstimo: pedido ou oferta, aceite da outra conta, crédito na caixa de entrada, resgate no slot ativo. Oferta de empréstimo: o devedor aceita e o credor paga depois, na própria transação. Inscrição sem atividade há mais de 6 horas e sem prêmio pago é reembolsada. Competição ainda em andamento no aparelho não é reembolsada. Vence em 7 dias. Depois disso, até 50% de cada renda do servidor é retida. Após 30 dias do vencimento o saldo é baixado. Reinício do slot fecha os empréstimos daquele slot.

`l240_config.enabled=false` desliga o lote e o cliente volta ao comportamento v239.

## Tetos
| item | teto |
| empréstimo | R$ 10.000 a R$ 500.000, juros 2%, 3 abertos, espera 10 min, sem autoempréstimo |
| doação à associação | R$ 100.000 a R$ 500.000, até R$ 1.000.000 por dia |
| banco | fundação R$ 50.000.000; depósito até R$ 10.000.000; rendimento 0,05% do caixa, máximo R$ 20.000 por dia |
| escritório | exame R$ 5.000; abertura R$ 3.000.000; renda diária R$ 8.000 a R$ 60.000; salário sai primeiro da renda |
| liga, copa, corrida | prêmio nunca passa da taxa já paga |
| revenda | 50% do valor registrado; item anterior ao L240 usa valor conservador |
| organização | R$ 5.000 por dia |
| polícia | R$ 500 por resultado, espera 60 s |
| folha de corrida | até R$ 30.000 por dia |
| renda nova L240 | R$ 400.000 por dia, por usuário, slot e época |
| aluguel L239 | continua R$ 1.000.000 por dia; abaixo de 70% paga proporcional |

## Continua oculto
- Cassino local (blackjack, sinuca, roleta, dardos): o aparelho decide o resultado.
- Pacotes de cartas pagos em reais: a carta e a revenda ainda nascem no aparelho.
- Compra inteligente: poderia comprar além de um imóvel por tipo.
- Auto anunciar: o aluguel do servidor segue a conservação, não o anúncio.
- Modernização de imóvel: o RPC de upgrade continua fechado.
