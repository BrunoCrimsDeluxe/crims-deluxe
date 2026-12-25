-- Lote 228: venda em Minha Loja (já aplicado no Supabase)
-- 1) cartas criadas na Lista de Cartas têm id como nmxw91xu0 e eram recusadas
alter table public.cg_anuncio drop constraint cg_anuncio_carta_check;
alter table public.cg_anuncio add constraint cg_anuncio_carta_check
  check (carta <> 'coin' and carta ~ '^([a-z]{1,3}[0-9]{1,6}|n[a-z0-9]{6,11})$');
-- 2) o jogo aceita de ₵ 0,01 a ₵ 1 bilhão; a tabela exigia no mínimo 100 mesmo em CCoin
alter table public.cg_anuncio drop constraint cg_anuncio_preco_check;
alter table public.cg_anuncio add constraint cg_anuncio_preco_check
  check (case when moeda = 'cc' then preco >= 0.01 and preco <= 1000000000 else preco >= 100 and preco <= 10000000000 end);
