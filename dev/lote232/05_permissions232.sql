-- All economic effects on the shared Bolsa now go through audited RPCs.
revoke execute on function public.bolsa_comprar(text,integer,numeric),public.bolsa_vender(text,integer,numeric),public.bolsa_loja(text,integer,text) from public,anon,authenticated;
revoke update(visto) on public.liga_premio from public,anon,authenticated;
-- TRUNCATE bypasses RLS; only owners or explicitly authorized backend roles may retain it.
revoke truncate,trigger,references on public.bolsa_ativo,public.bolsa_pos,public.bolsa_trade,public.liga_premio,public.liga_jogo,public.liga_time,public.liga_temp from public,anon,authenticated;
