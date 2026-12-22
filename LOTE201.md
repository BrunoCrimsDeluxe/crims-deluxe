# Lote 201 — Blitz por faixa e prisão de Cidadãos
Data: 21/12/2026 (Brasil)

## Alterações
- A Blitz usa as coordenadas atuais do policial e a grade real da cidade, independentemente da posição da viatura e dos carros presentes. O marcador indica o sentido correto e é ajustado para um trecho entre cruzamentos. Se a viatura estiver na faixa, tenta marcar antes dela.
- Durante ronda, a pé, é possível iniciar Blitz em qualquer ponto da cidade; se estiver numa praça ou quarteirão, a marcação vai para a rua mais próxima. É necessário manter a ronda e permanecer na área da operação. Não foram inventadas faixas de tráfego na zona rural ou em Ekron.
- Marcação de direção, distância e ponto amarelo no minimapa. A fila continua usando carros existentes; encerra sem deixar bloqueios. Durante Blitz, o trânsito da faixa abordada é simulado localmente, preservando o resto do mapa.
- "Cidadão" é um NPC da coleção L141.npcs (a mesma coleção de caminhada em calçadas e travessia na faixa), não jogador real nem inimigo de combate. O hit-test considera NPCs visíveis, inclusive os da faixa de pedestres; a regra não confunde o sinal de travessia n.cr com a tendência de roubo n.ai.cr.
- Policial pode prender qualquer Cidadão disponível, inclusive policial NPC e recruta (é separado da equipe antes da abordagem). Um detido por viatura; perseguição/rendição/escolta continuam.
- A classificação econômica registra, no início da abordagem, se **roubo E mercado ilegal estão ambos em 55% ou mais**. Prisão válida paga R$ 5.000 exatos na entrega à Delegacia; prisão indevida perde R$ 2.500 na captura, limitada ao dinheiro disponível, e 3 pontos de patente; não recebe prêmio na entrega. NPCs detidos antes da atualização não recebem multa retroativa.
- Não cobra mais de uma vez na mesma captura; não paga mais de uma vez na entrega; classificação guardada com o preso ao gravar/retomar.
- Nenhuma alteração de schema, políticas, dados ou migração do Supabase. Mantém a arquitetura de simulação local do mapa.

## Validação
Testes Node de fila, duas orientações, faixa vazia, viatura distante, cruzamento e borda, seleção de pedestre e travessia, menu radial, perseguição, custódia, classificação, multa sem saldo negativo, restauração da custódia, recompensa sem duplicação e reação perigosa. Testes anteriores de integração de basquete continuam.
Verificação de sintaxe de todos os scripts de index.html e lista.html.
Limite: testes simulados; não equivalem a partida autenticada ou confirmação de sincronização global.
