# Lote 238 — Economia online sem perdas
29/12/2026

O modo estrito L231 continua ligado. Este lote impede cobranças locais que o servidor não consegue pagar, devolve renda verificada com teto e troca impostos por manutenção dos negócios.

Esta pasta **não** deve ser aplicada pela automação. O dono revisa, faz backup e aplica o SQL.

## O que muda

1. Cliente online: `pay` só aceita ações da lista segura; base de jovens, cassino local e Paciência antiga não cobram antes do servidor. Folha do clube, indústria local, IPTU e impostos ficam pausados. Logs não anunciam ganho que o L231 descartaria.
2. Expedientes: 4 turnos de 5 minutos a cada 20 minutos, cada um paga 1/4. Contagem regressiva no cartão. Reiniciar online chama o servidor e volta a R$ 5.000 sem zerar limites anti-farm.
3. Renda pelo servidor, com teto em `l238_caps`: partida aleatória (só com resultado e intervalo), crimes iniciais (nível mínimo), tutorial (total até R$ 3.000, uma vez por conta), metas pagas até R$ 5.000 (Casa completa não paga), Paciência (aposta até R$ 10.000, 15%/20% por carta, teto 2× o custo, 60 s mínimos, lucro diário R$ 30.000), base (revenda 70% do custo após 20 min), violão (6 por hora e 48 por dia).
4. Imposto de renda, IPTU, grandes fortunas e taxas de imóvel desligados. Manutenção 10–25% só sobre a renda do negócio, creditada em `public.gov.tesouro`. Luxo cosmético no servidor. A taxa P2P de 5% não entra neste lote: o mercado de cartas em CCoin fica intacto e não há troca em reais liquidada no mesmo passo do servidor.
5. Reembolso único de R$ 79.000 para o perfil Gean (`05_refund_gean.sql`).
6. Mínimo de versão 238 no último arquivo.

Modo offline/local permanece como antes, salvo as taxas de imóvel zeradas no cliente.

## Ordem de deploy

1. **Backup** do banco (Dashboard e `pg_dump` de `public` + `crims_economy`).
2. Aplicar, nesta ordem:
   - `01_prepare238.sql`
   - `02_jobs_upkeep238.sql`
   - `03_income238.sql`
   - `04_activate238.sql`
3. Rodar `tests/economia238.test.sql` **numa cópia**, dentro de transação revertida. Nunca `COMMIT` em produção.
4. Aplicar `05_refund_gean.sql` (falha se não houver exatamente um perfil `%gean%`; repetir não credita de novo).
5. Publicar o cliente v238 (GitHub Pages).
6. Aplicar `06_version_gate238.sql` por último.

Se o gate entrar antes do Pages, clientes v237 deixam de salvar. Não desligar L231.

## Testes

- `node tests/lote238.test.cjs`
- `node tests/lote235.test.cjs`
- `node tests/lote236.test.cjs`
- `node tests/lote237.test.cjs`
- `tests/economia238.test.sql` em cópia, sempre `ROLLBACK` (sequências não voltam)

## Arquivos SQL

| Arquivo | Quando |
|---|---|
| `01_prepare238.sql` | tabelas, tetos, tesouro |
| `02_jobs_upkeep238.sql` | expedientes e manutenção |
| `03_income238.sql` | RPCs de renda e reinício |
| `04_activate238.sql` | liga L238 |
| `05_refund_gean.sql` | reembolso |
| `06_version_gate238.sql` | mínimo v238 |
