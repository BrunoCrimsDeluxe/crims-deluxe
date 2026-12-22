# Lote 203 — Prisão de Cidadãos e escolta
22/12/2026 · Crims Deluxe v203

## Problemas encontrados
- O Cidadão continuava caminhando (inclusive por sincronização do mapa), enquanto o menu exigia que estivesse próximo; fechar o radial antes da validação podia produzir uma ação aparentemente ignorada.
- Recriação do objeto policial em uma sincronização da mesma conta cancelava a abordagem local em andamento.
- A escolta caminhava diretamente até o jogador, podia enroscar em paredes e era cancelada pelo relógio ou distância fixa.
- A disponibilidade da viatura bloqueava o menu policial. O painel da Blitz, com z-index superior, também podia se sobrepor ao botão Prender em telas menores.

## Correção
- Congela apenas o Cidadão selecionado enquanto o menu está aberto; preserva seu estado anterior ao fechar. Clique isolado com feedback em caso de falha.
- Polícia em ronda pode abrir o radial; recupera a viatura da ronda se ausente, usando seus dados salvos ou área livre da Delegacia, preservando o carro pessoal. Não troca veículo em movimento.
- Perseguição continua quando há tentativa de fuga. Captura inicia escolta se o policial e o Cidadão não estão perto da viatura.
- Detido segue os pontos por onde o policial passou, contorna sólidos sem teletransporte, acompanha a corrida e não é liberado por um cronômetro arbitrário. Espera caso o jogador entre no carro antes de ele chegar. Embarque automático perto da viatura.
- Painel de status com nome da fase, distâncias e ação de abandonar perseguição/escolta.
- Identidade de usuário em vez de identidade de objeto: sincronização preserva a ação da mesma conta. Custódia embarcada respeita o registro persistido para não reviver uma entrega concluída.
- Mantidos R$ 5.000 na entrega de Cidadão elegível e até R$ 2.500 de multa por prisão indevida, uma única vez por captura. Um detido por viatura. 
- Sem migrações e sem gravações administrativas no Supabase. Nenhuma alteração em outros sistemas do jogo.
- Testes 195, 200, 202, 203: clique real registrado no menu (DOM simulado), trajetória em torno de obstáculo, sincronização, embarque, entrega/penalidade idempotentes, restauração da viatura e espera prolongada. Testes simulados não substituem sessão policial autenticada.
