# Crims Deluxe 3 · Lote 204 · 22/12/2026

## Resumo do que foi feito
- Prisão: corrigida a interferência entre a sincronização de mundo do Lote 167 e os cidadãos selecionados, em fuga, escoltados ou dentro da viatura. A posição local não é mais sobrescrita pelo anfitrião durante a abordagem.
- Menu de abordagem no topo da interface (fora da camada do mapa), ações mouse/toque/teclado com clique redundante e execução única. Feedback visível para sucesso, impedimento ou erro. Botão alternativo **Abordar Cidadão** com nome e distância.
- Mantidos os indicadores e os valores: roubo e mercado ilegal ≥55% dão R$ 5.000 na entrega à delegacia; demais prisões sujeitas à multa de até R$ 2.500 na captura. Mantida escolta até a viatura, fuga e entrega.
- Fluxo de veículos: 36 → 60 (+66,7%); identificadores anteriores e RNG dos pedestres preservados. Apreensão confirmada e bem-sucedida: carro removido do desenho, colisões e fila por 30 segundos reais; reaparece pela entrada da via e volta à circulação. Interpolação remota não pode teleportar carros da faixa de blitz local.

## Resumo da atualização
- Agora o basquete online usa o mesmo motor de quadra arcade 4×4 do solo: dois jogadores reais, equipes próprias, controle de um jogador por equipe e IA para os outros três, movimentação, troca, passe, roubo, arremesso com medidor, rebote, faltas, lances livres, quatro períodos e prorrogação. O anfitrião calcula a simulação; o convidado envia controles e recebe frames com interpolação visual. Fila pública ou código de amigos.
- Nova migração aditiva Supabase: duas tabelas privadas com RLS e acesso exclusivamente via RPC autenticada com verificação de participante/papel, sequência e tamanho das mensagens. Partidas abandonadas expiram; histórico tático anterior preservado.
- Online amistoso, sem prêmio monetário ou ranking competitivo enquanto a simulação depende do cliente anfitrião. O solo mantém sua economia. O resultado do online não altera saldo nem recorde solo. Pausa individual desativada no online para não bloquear o adversário; substituições automáticas por faltas continuam.

## Novidades
- Layout da aba Basquete com abas que quebram linha, cartões sem largura fixa, nomes longos legíveis, quadra proporcional e lobby com status de conexão. Marcador identifica a sua equipe azul/vermelha.
- Dentro do mapa: botão de proximidade e avisos de abordagem independentes das sobreposições do mapa.

## Validação
- Todos os scripts HTML analisados sintaticamente via Node VM; cinco suítes de regressão (Lotes 195, 200, 202, 203 e 204).
- Teste Lote 204 executa o escopo original do basquete, verifica movimento remoto real, não interferência da IA, passe, carga/arremesso, frame e confirmação de ações, placar e ausência de prêmio local.
- Simulação de sincronização do mapa confirma preservação de NPC selecionado/detido e carro apreendido/parado localmente.
- Motor real de trânsito: apreensão, retirada da fila, ausência por 29,999 s, retorno após 30 s.
- Migração Supabase aplicada; teste SQL isolado e revertido com três identidades sintéticas confirmou pareamento 2 contas, input do visitante, frame do anfitrião, rejeição de terceiro, resultado final e ausência de acesso anônimo.
- Limitação: testes automatizados não equivalem a partida completa em dois navegadores autenticados ou a auditoria manual de todos os minigames.

## Backup
- v203 anterior preservada em backup/pre-lote204 e no dossiê. Migrações, arquivos de jogo e testes no repositório. Não foram exportados dados pessoais ou saves de jogadores; nenhuma alteração na tabela de saves.
