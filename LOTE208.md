# Crims Deluxe · Lote 208 — 22/12/2026
Base: v207, commit 63dbe139ab216deb387fff4e8ec18fb9fbc4b560.

## Mapa 2D
- Controle de ronda no canto inferior esquerdo, inclusive durante ronda fora da delegacia. Blitz imediatamente acima; ambas preservam as ações anteriores. Confirmação evita encerrar acidentalmente uma ronda com detidos.
- Escolta de até cinco policiais mantém a patrulha local, avança com prioridade a inimigos perseguindo o jogador, ocupa posições na frente com espaçamento lateral, tem alcance, cadência e linha de visão; bloqueia dano direto ao jogador se realmente estiver entre ele e o bandido. Não intercepta ataques quando embarcada, nem ataca animais, aliados, policiais ou cidadãos inocentes. Vida individual e quedas mantidas.
- Uma mesa física na Praça de Lazer, com colisão, clique/toque e tecla E nas proximidades; saída retorna à posição anterior no mapa.

## Sinuca
- Mesa original de 9 bolas, inspirada na proporção 2:1 e seis caçapas de mesas profissionais, sem copiar interface/arte de outro jogo. Mira por mouse/toque, linha de direção, força ao segurar e soltar botão (ou Espaço), colisão, atrito, bandas, faltas, branca reposta, bola 9 vence legalmente. Regras simplificadas: sem efeito, salto ou bola na mão livre.
- Solo contra a banca com IA de mira; aposta e pagamento efetivo anterior de 1,9× preservados, partida salva e recompensa idempotente. Partidas legadas em andamento permanecem acessíveis na aba antiga.
- Campeonato semanal 1×1 gratuito, fila pública ou código de sala igual para amigos, 3 pontos por vitória, somente primeira vitória contabilizada por dupla por dia de Brasília; sem prêmio monetário. Classificação reinicia por semana (histórico retido); ausência prolongada abandona partida sem pontuar.
- Motor fixo de 90 passos/s no cliente e servidor; RPC somente por tacada, estado sincronizado aproximadamente a cada segundo, animação local, cache do fundo, redesenho sob demanda, sem frames enviados à rede. Sequência/turno verificados no banco, tabelas privadas com RLS, sem edição direta de pontuação pelo jogador.

## Implantação
Migration `20261222_208_sinuca.sql` introduz somente objetos novos. Base anterior, fontes dev, regressão e documentação mantidas. Não altera tabelas de personagens/saves.
## Validação
- Regressões anteriores 195–207; testes de 200 tacadas, determinismo, vitória válida, falta/branca, pagamento, proteção, alvo e hitbox.
- Supabase: teste transacional revertido com usuários sintéticos, turno, duplicidade, acesso indevido, sincronização, cancelamento e ranking; autenticados podem chamar RPC, anon e escrita/leitura direta de tabela bloqueadas.
- Paridade de 5 tacadas entre navegador/JS e PostgreSQL: mesmos turnos, caçapas e ganhador, diferença máxima de coordenada < 7e-13.
- Sem teste com duas contas humanas reais ou medição de FPS em hardware do jogador. Navegador local indisponível por executável Chromium ausente; validar visual no site após publicação.

### Ajuste visual de publicação
A inspeção do site identificou uma regra anterior body.pc canvas que fixava a altura em 220px; a proporção da mesa foi restaurada com altura responsiva prioritária, área de jogo adaptada à altura da tela e rótulo atualizado de Bola 8 para 9 bolas.

Solicitação adicional: a mesa abre em modo imersivo, em toda a área do navegador, com solicitação de fullscreen nativo quando autorizada pelo navegador e botão para alternar; fallback de viewport integral. Canvas dimensionado pela altura e largura disponíveis preservando a proporção original, controles fora da área de jogo.

Solicitação adicional: o modo principal de tacada é agora clicar na mesa, segurar, arrastar contra a direção da mira para definir a força e soltar. A força é a projeção do recuo ao longo do eixo do taco (0 a 150 unidades); arrasto insuficiente ou para a frente não dispara. O gesto funciona também com toque; botão/teclado permanecem alternativa acessível.
