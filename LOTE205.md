# Crims Deluxe — Lote 205 (22/12/2026)
Base: merge 2aff797efedc4325fd07a095e7841fae554ead18 (Lote 204). Sem reinicialização de contas nem migração de banco.
 
## Novidades
- Mercado Ilegal físico e painel informativo visíveis para todos; controle de nomes, preços, vendas, saque e eventos econômicos somente com a condição existente de propriedade do Morro. Revalidação inclusive nos campos já abertos. A condição permanece a do save do jogador, não foi adicionada autorização global server-side.
- Cidadãos policiais recrutados patrulham em posições variadas próximas do policial, retornam quando se afastam, continuam aptos a embarcar/desembarcar e defender. Distância de passeio alvo 55–135 unidades; recuperação se o jogador se deslocar rapidamente ou rota ficar inviável.
- Ekron recebe bairro residencial (6 casas), Delegacia, Hospital e Cassino, com entradas, colisões, destinos e serviços existentes. Bairro decorativo e navegável; sem nova compra de imóveis.
- Viatura utiliza lista persistente de presos, sem limite fixado. Prisões e apreensões em sequência, entrega coletiva na delegacia mais próxima e pagamentos únicos. Migração automática do formato de custódia anterior. A escolta/perseguição em andamento continua individual.
- Palco: R$2.000 por 10 segundos sem diploma de músico, R$10.000 por 10 segundos com diploma; +10 respeito mantidos.
- Basquete: mesmo motor arcade 4x4, cenário estático em cache, menos pixels em telas densas e ajuste de qualidade conforme FPS, pacotes compactos, cadência adaptativa, previsão/interpolação do visitante, priorização dos comandos, limite de requisições simultâneas, HUD com FPS local e RTT de rede, sem redesenho da interface geral durante partidas. RPC existente bb204_command preservado.

## Evidências de validação
- Supabase: registro agregado de uma partida abandonada, 771/790 mensagens em 161 segundos (~4,8/4,9 mensagens/s), último frame 2.829 bytes. Não é medida direta da máquina de End.
- Testes Node das seis suítes 195/200/202/203/204/205 aprovados; todo JS inline compilado. Custódia de 100 registros e pagamento único; mercado visitante/dono; diploma e dinheiro; entradas e colisões Ekron; patrulha/reagrupamento; controles PvP e teste de pacote compacto (1.290 vs 2.601 caracteres no cenário de teste). Não é benchmark de FPS real.
- Nenhuma tabela ou política do Supabase alterada. É preciso uma partida real com dois jogadores atualizados para validar FPS/RTT em seus dispositivos e conexões.
