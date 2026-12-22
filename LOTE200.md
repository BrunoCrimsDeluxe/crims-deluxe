# Lote 200 — Cidadãos e profissão policial
Base de publicação: 0ce8213f1f1fefff9683dd9d8fc78e144cdae188 (Lote 195).
Backup remoto: backup/pre-lote200.
Data: 21/12/2026 (Brasil).

## Cidadãos e abordagem
- Os pedestres existentes são chamados Cidadãos. Seus nomes próprios, tendências, conselhos e atividades originais permanecem.
- Em ronda com viatura, a pé e a até 145 unidades do Cidadão, clique/toque para abrir o menu radial: Prender, Revistar, Pegar documento, Ameaçar, Liberar cidadão e Matar cidadão (ação fictícia extrema, com penalidade, sem prêmio; bloqueada contra policiais).
- Critério escolhido para a prisão: roubo OU mercado ilegal no mínimo 55%, e o maior desses medidores deve superar o indicador de lei. Policiais, recrutados, honestos e NPCs ocultos/detidos não são elegíveis. O botão desabilita e a ação valida novamente.
- O Cidadão pode se render ou fugir. Na fuga, corra a pé e aproxime-se a 65 unidades; prazo 35 s, fuga por distância ou abandono. O movimento verifica colisões. Quando rendido, entra na viatura se estiver próxima; se distante, escolte-o até ela. Somente um detido por vez; entrega dirigindo até a delegacia, prêmio uma única vez, patente +3.
- A entrega usa o mesmo estado do sistema policial existente (bandidoNoCarro, marcacao, viatura). A custódia usa identificador simples salvo, não serializa NPCs ou referências. Sair do mapa durante fuga/escolta encerra abordagem; custódia na viatura é preservada.
- Ameaçar e ação extrema reduzem a patente; sem recompensa. Conselho Seja honesto reduz as duas tendências ilegais.

## Blitz em área perigosa
Morro e Zona Industrial: quando a blitz fica perto do bairro, até três inimigos locais existentes (não aliados, não policiais) podem reagir, progressivamente, reutilizando o combate e os guardas do jogo. Sem geração infinita de inimigos. A reação termina com a blitz. Não foi criada sincronização global da abordagem ou da blitz; o estado da viatura é salvo pelos mecanismos atuais do jogo.

## Correções de mapa
- Retirada da entrega/pagamento do desenho do canvas: ocorre exclusivamente no passo da simulação e exige a viatura ocupada na delegacia; evita pagamento renderizado em duplicidade e entrega indevida a pé.
- NPC sob controle de perseguição/custódia não recebe decisões autônomas nem reaparece indevidamente.
- Cancelar toque limpa o clique pendente do menu.
- Guarda contra segunda prisão nos fluxos de trânsito e abordagem; preservação do sistema anterior.
- Fechamento de menu quando sai do alcance, desmaia ou fecha mapa.
- Versão HTML v200 para detecção de atualização.

## Testes
- Node: testes de elegibilidade, rendição, exclusividade do detido, entrega única, fuga/captura, cancelamento por tempo e reação de bandidos existentes; incluindo regressões do Lote 195.
- Validação de sintaxe de todos os scripts inline do index.html e lista.html.
- Limitação: não foi possível executar a sessão gráfica completa neste ambiente, portanto não se declara ausência de todos os erros do mapa. Os testes simulam o motor e os estados relevantes. O teste real em navegador pode encontrar outros bugs.
- Nenhuma migração nem mudança de tabelas Supabase foi necessária. Os novos metadados são opcionais no save existente.

## Publicação automática
Com autorização do proprietário, após backup e testes a atualização é integrada à main, que aciona a publicação do GitHub Pages. Confirmar resultado do workflow e manter commits anteriores para rollback. O arquivo de jogo continua index.html autocontido; dev/ e tests/ são fontes auxiliares e testes.
