# Crims Deluxe — Lote 195 | Blitz e Basquete
Data de referência: 21/12/2026 (Brasil).
Base GitHub: 3f24eb5d7cc696893d5ac41dfdaf1b250edaf6b1.

## Blitz
- Inicie ronda, estacione a viatura na lateral de uma rua reta (fora da faixa, afastada de cruzamentos), saia e pressione Fazer Blitz.
- Veículos existentes da faixa selecionada desaceleram e param; a fila mantém a lógica de distância do trânsito. Aborde apenas o primeiro veículo parado, perto do agente.
- Conferir documentos e advertir mantém o carro na fila; liberar, multar, deter ou apreender libera a via quando a ação termina. A interface fecha antes de executar qualquer ação. A conferência não concede dinheiro por repetição.
- A detenção usa o sistema de entrega da viatura na delegacia; encerrar a blitz, sair do mapa, sair da ronda ou deslocar a viatura encerra a fila.
- O efeito é na faixa escolhida da simulação local do agente, não uma blitz global sincronizada entre todos os jogadores. O restante do trânsito conserva a sincronização anterior.

## Basquete
- Partida local 4×4 arcade e sistemas de elenco, ginásio, técnico, patrocínio e treino preservados.
- Liga online real **tática por posses**, não uma cópia online do modo arcade; 12 posses alternadas (6 por equipe), ataque/defesa simultâneos, escolha imutável, placar calculado no servidor. Empates 1 ponto; vitória 3; derrota 0. Não há recompensa monetária PvP nesta revisão.
- Busca pública (código vazio) ou sala privada por código combinado; autenticação necessária. Polling enquanto a aba está visível, reconexão, fila expira em 35 s sem atualização, posse expira em 90 s; partidas canceladas não pontuam.
- A força/atributos locais não são aceitos como entrada de placar online: condições iguais para os dois jogadores. O ranking local existente não é alterado.
- Todas as abas ganharam tema escuro esportivo e layout responsivo, sem substituir o jogo local.
- O HTML principal continua autocontido. Os arquivos dev/ são fontes auxiliares dos blocos integrados, não dependências de execução.

## Supabase
Migração aditiva: `supabase/migrations/20261221_195_basquete_pvp.sql`. Criou apenas schema privado `cd3_bb195`, duas tabelas com RLS, funções privadas e RPC pública invoker restrita a authenticated. Sem alterações em saves ou tabelas existentes.
A migração inclui um teste de integração atômico com três IDs sintéticos, duas contas jogadoras, tentativa de terceiro, reenvios, 12 posses, ranking e cancelamento. Os registros temporários são revertidos por subtransação antes do commit. Primeira tentativa detectou ordenação ambígua por timestamp da transação e abortou integralmente; segunda corrigida com clock_timestamp() passou. NÃO executar a migração novamente na produção: já foi aplicada.
A revogação emergencial do endpoint pode ser feita por administrador com REVOKE EXECUTE ON FUNCTION public.bb195_command(text,text,text,uuid,integer,text) FROM authenticated; não apagar dados de partidas. Reativação: GRANT EXECUTE para authenticated.

## Validação
- `node tests/lote195.test.cjs`: testes simulados de motor de trânsito, ações e contrato do frontend PvP.
- `node --check` em quatro scripts de index.html e dois de lista.html.
- Teste SQL efetivo na migração passou, usando fixtures revertidas; não é teste de dois navegadores reais.
- A revisão visual completa em navegador e um duelo com duas contas reais ainda são necessários. A branch de revisão não altera a main nem o site público até merge aprovado.
- Verificação de aceitação: duas contas autenticas, aba Basquete > Liga online, mesmo código, cada uma escolhe sua jogada, verifica placar coerente e ranking ao finalizar; testar reconexão e cancelar. No mapa, testar os dois sentidos, encerrar e confirmar que nenhum veículo fica preso.
