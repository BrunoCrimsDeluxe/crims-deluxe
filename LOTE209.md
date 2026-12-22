# Crims Deluxe · Lote 209 — 22/12/2026

- Sistema › Opções e Nuvem: Redefinir senha da conta e Esqueci minha senha.
- Redefinição dentro do jogo confirma a senha atual no Supabase, exige nova senha de pelo menos oito caracteres e confirmação. A sessão é atualizada somente para a mesma conta, sem resetar personagem, save ou metadados.
- Recuperação usa o endpoint oficial de Auth; mensagem de solicitação não revela se o e-mail está registrado. A URL de retorno canônica é https://brunocrimsdeluxe.github.io/crims-deluxe/; o link de recuperação encaminha para redefinir-senha.html, que verifica a sessão e altera somente a senha, sem carregar o jogo ou acessar tabelas de saves.
- Tokens de recuperação ficam em memória; a página remove o fragmento do endereço. Nenhuma senha armazenada no save. Sem mudança de schema ou de chaves.
- Testes locais com Auth simulado: fluxo de troca e recuperação, cancelamento, senhas diferentes, mínimo e conta desconectada. Os testes históricos continuam válidos para versões posteriores. Sem alteração de senha de uma conta real ou disparo de e-mail de teste.
- Para recuperação real, o projeto Auth precisa permitir a URL canônica acima em Site URL/Redirect URLs e ter envio de e-mail funcional. A configuração do painel não foi verificada (login necessário).
