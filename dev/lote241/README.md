# Lote 241 — rebalanceamento da economia
29/12/2026

Nada disto deve ser aplicado pela automação. O dono revisa e publica.

As taxas novas valem só para ganhos depois de `activated_at`. Saldo, turno já aberto e rendimento já corrido antes do corte permanecem.

## Ordem
1. `01_prepare241.sql`
2. `02_rates241.sql`
3. `03_goals241.sql`
4. `04_activate241.sql`
5. `06_review241.sql`
6. `08_review241.sql`
7. Publicar o cliente v241
8. `09_version_gate241.sql`

Não aplique `05_version_gate241.sql` nem `07_version_gate241.sql` se o gate ainda não subiu. O `09` é o mesmo gate e fica por último.

`l241_config.enabled=false` desliga o lote. O cliente v241 continua exigindo o gate só depois do passo 6.

## Taxas
| item | regra |
| trabalho | 25% do salário anterior; pesca R$ 1.500 por expediente; promoção no máximo 2×; 25 XP por expediente; 48 expedientes por dia |
| negócios | fator 0,18; acúmulo offline até 8 h |
| fábrica | lucro de 60% |
| crimes | 7 faixas só por nível; cerca de R$ 540 a R$ 6.300; teto R$ 60.000 por dia |
| violão | R$ 500; teto R$ 15.000 por dia |
| liga | prêmio a 20%; força do time lida no save |
| FII | 0,02% por período de 20 min depois do corte |
| aluguel | retorno entre 20 h e 400 h; teto R$ 500.000 por dia |
| prestígio | patrimônio do servidor, mínimo R$ 3.000.000, reinicia os bens, +25% por prestígio |
| início | R$ 5.000 |
