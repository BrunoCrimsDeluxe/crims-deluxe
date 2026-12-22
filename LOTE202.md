# Lote 202 — Blitz desbloqueada
22/12/2026 — Crims Deluxe 3 v202

## Causa confirmada
O site público retornava `Uncaught ReferenceError: l190BbClick is not defined`. O Lote 195 de basquete tentava substituir funções privadas de um IIFE no escopo global. A exceção interrompia o restante do script, incluindo cidadania Lotes 200/201, e comprometia a ronda policial. O código antigo também sobrescrevia o título para v192.

## Correções
- Integração PvP no escopo léxico real do basquete, com isolamento de falhas. Nenhuma alteração no contrato RPC ou no banco de dados.
- Versão única v202, sem sobrescritas de título ou rótulos v191/v192.
- Início da Blitz em ronda a pé, mesmo sem viatura disponível; permanece a exigência de viatura para transportar um detido. A posição e o sentido continuam determinando a faixa.
- Painel permanente durante a ronda; informa impedimentos, mantém os mesmos botões durante as atualizações periódicas e não desaparece apenas por entrar na viatura.
- A fila não é encerrada por substituição do objeto de estado da mesma conta em sincronizações. Encerramento ao sair da ronda/mapa, trocar conta ou afastar-se da marcação.
- Reinício limpa sinalizador antigo; documentação e ações continuam fechando o menu.
- A verificação de abordagem cidadã na ronda tolera inicialização incompleta.
- Nada foi apagado do progresso; nenhuma migração ou operação de escrita no Supabase foi necessária.
- Testes: `node tests/lote195.test.cjs`, `node tests/lote200.test.cjs`, `node tests/lote202.test.cjs`.
- Teste 202 executa o IIFE original com dependências simuladas, não inventa funções globais de basquete. As partes não relacionadas do mapa são simuladas; não equivale a uma sessão autenticada completa.
