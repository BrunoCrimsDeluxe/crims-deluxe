# Crims Deluxe 3 · Lote 207 — Auditoria de estabilidade (22/12/2026)

Base: main `7c74da892b2a0cf31659f4266f0c81d51aeb591c`. Objetivo: corrigir falhas reproduzíveis sem apagar dados, alterar economia ou reiniciar jogadores.

## Correções
- Rede: timeout cobre o corpo HTTP, não só os cabeçalhos. Respeita cancelamento (incluindo basquete); resposta JSON quebrada não conta como sucesso; leituras podem ser repetidas uma vez, não mutações após perda de conexão.
- Autenticação: renovação de token única por sessão; resposta antiga não sobrescreve outra conta; 401 jamais reexecuta ação com outro jogador.
- Nuvem: não envia dois saves simultaneamente; exige confirmação `updated_at`, também no envio de fechamento; leitura do save exige exatamente o user_id correto e abandona respostas de uma conta trocada. Versão enviada ao servidor v207.
- Multiplayer: ping de posição do mapa limitado a uma requisição simultânea, prazo de 5s; atualização de jogadores e casas descarta respostas antigas de outra conta; lotes de residência não disparam solicitações sobrepostas.
- Ranking: não troca temporariamente a função global de rede para o ranking de gangues.
- Mapa: Mercado Ilegal aparece também no minimapa de quem não é proprietário; gestão e renda continuam restritas ao dono.
- Ações HTML: ação ausente/inválida não causa TypeError não tratado nem trava a interface.
- Fazenda: guardas de concorrência no RPC farm_set: contagem de limite serializada por conta e upsert condicionado ao proprietário ou terreno expirado. Sem alteração retroativa dos terrenos.

## Auditoria do servidor
Recorte de até 24h no Supabase, antes da atualização: 18.479 chamadas mapa_ping, 14.743 mapa_on, 1.577 bb204_command, 7.932 chat_msg e 4.405 saves; nenhuma resposta HTTP >= 400 nesses cinco grupos. Presença: 6 erros em 11.246 chamadas; farm_lote: 8 em 1.354; farm_set: 1 em 807. Sem HTTP 5xx entre os 35 caminhos mais usados no recorte. Postgres: 2 erros 42P01 e 2 P0001, sem diagnóstico conclusivo de origem. 65/65 tabelas públicas com RLS, 0 deadlocks no contador consultado, nenhuma recomendação de saúde. Indicadores históricos não garantem latência do computador de cada jogador.
Advisors: 84 alertas SECURITY DEFINER executável por anon, 95 por authenticated e proteção de senhas vazadas desativada; 9 observações RLS sem política; 19 índices sem uso e políticas SELECT sobrepostas em saves. Foram verificadas guardas de autenticação para mapa_ping, mapa_casa_set, mapa_lote, presenca_ping, farm_set e farm_largar; bb204_command não permite anon. Não foram removidas permissões/políticas/índices globalmente, para preservar funções intencionais; é necessária auditoria individual e configuração de proteção de senhas. Alertas não provam exploração.

## Validação
Oito suítes Node, incluindo os testes dos lotes 195, 200, 202–207. O teste 207 analisa scripts dos dois HTMLs e módulos dev e executa trechos reais em VM, com respostas de rede simuladas (sem alterações em contas reais). Regressão cobre blitz, prisão, escolta, trânsito, basquete, mercado ilegal, palco, cidade, praça e novas rotinas de rede/salvamento. A tentativa de navegador local falhou por ausência do binário Chromium, mas o navegador remoto abriu o site publicado v207: navegação em serviços, negócios, lazer, Templo, Hero Combat (tela de cadastro), Perfil, História, Metas, Ranking, Chat, Jogadores, Tutorial e Sistema, mapa 2D renderizado com Cidadãos, e painel de basquete com lobby online e aviso de login. A verificação revelou que o Dev Log ainda mostrava Lote 206; inserido o registro 207. Não houve validação de todas as operações ponta-a-ponta nem duelo real com duas contas. Teste de concorrência em ambiente real com dois jogadores ainda recomendado. Não se garante ausência absoluta de bugs.
