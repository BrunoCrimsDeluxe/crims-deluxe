# Lote 206 — Notícias do Futebol na Praça de Lazer (22/12/2026)
Base: v205, merge c6bbfc01e4eaba6857bca6744bb9a25d972eb86e.

## Alterações
- O trio de NPCs em pé (grupo g=2) fala em turnos, com um único balão por vez. Demais frequentadores mantêm a conversa antiga. A opção Conversar também apresenta notícia do futebol.
- A Liga Nacional utiliza as tabelas públicas existentes liga_temp, liga_time e liga_jogo. Campeões A/B/C vêm da última temporada finalizada. Os dois últimos de A e B são apresentados pela mesma classificação da aba Futebol, somente quando há dez times e todas as partidas foram realizadas; em empate absoluto na fronteira da queda, o texto descreve a zona da tabela final, sem inventar desempate. Série C não sofre descenso.
- Próximo jogo prioriza o clube do jogador autenticado, quando estiver programado. Caso contrário apresenta um jogo da Série A ou outro confronto disponível da próxima rodada. Não anuncia resultado como futuro.
- Copa do Mundo utiliza o save atualmente aberto: último campeão, adversário e fase real do próximo jogo do clube inscrito, dia correspondente. Se não existir confronto oficial, informa fase/data prevista ou abertura da próxima edição; não cria partida artificial.
- Balões multilinha com nomes completos dentro do limite de tamanho de nomes do jogo. Tempo de leitura proporcional ao comprimento. Consultas de rede limitadas a uma por minuto, apenas perto do trio ou ao conversar; reutilização dos dados recentes do Futebol e das classificações finalizadas. Falha de rede preserva resultados conhecidos e não anuncia confrontos desatualizados após dois minutos.
- Sem novos campos de save, sem migração SQL, sem alteração econômica.

## Validação
- Conferência do Supabase: temporada 43 concluída, campeões Zeta City / Santos / Criciúma; zona de queda A Cruzeiro e São Paulo, B Chapecoense e Flamengo; rodada seguinte registrada com Goiás × Zeta City. Dados sujeitos à evolução da liga, não fixados no código. SELECT público das três tabelas confirmado para anon.
- Testes automatizados com dados controlados: três falantes alternados, sem sobreposição, diálogo manual, datas, desempate/tabelas, prioridade do clube, transições Copa, cache, erro de rede.
