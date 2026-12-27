-- Rodar depois de dev/economia227.sql e dev/economia231.sql, dentro de uma transação que termina em ROLLBACK. Só usa jogadores inventados.
create function pg_temp.sv(p_u uuid,p_money numeric,p_bank numeric,p_cc numeric,p_ev jsonb,p_extra jsonb default '{}') returns void language plpgsql as $$
declare d jsonb;b timestamptz;c numeric;
begin
 perform set_config('request.jwt.claims',json_build_object('sub',p_u)::text,true);perform set_config('request.jwt.claim.sub',p_u::text,true);
 select updated_at into b from public.saves where user_id=p_u;
 c:=trunc(p_cc*1000000000000);
 d:=jsonb_build_object('money',p_money,'bank',p_bank,'loan',0,'cdb','[]'::jsonb,'fii',jsonb_build_object('principal',0),'day',5,'lv',10,'pres',0,'l82',jsonb_build_object('cc',p_cc,'ccu',c::text),
  'last',1,'l215s',1,'l214ver',227,'l223base',b,'l224journal',jsonb_build_object('base',b,'events',p_ev,'dropped',0))||p_extra;
 insert into public.saves(user_id,slot,data,day,lv,money,client_ver) values(p_u,1,d::text,5,10,p_money,'v227')
 on conflict(user_id,slot) do update set data=excluded.data,money=excluded.money,client_ver=excluded.client_ver;
end $$;
create function pg_temp.e(p_id text,p_acc text,p_src text,p_b numeric,p_a numeric,p_g text default null) returns jsonb language sql as $$
 select jsonb_build_object('id','e'||p_id||'_aaaaaa','group','e'||coalesce(p_g,p_id)||'_gggggg','account',p_acc,'source',p_src,'before',p_b::text,'after',p_a::text,'day',5,'ts',1,'count',1)$$;
create function pg_temp.din(p_u uuid) returns numeric language sql as $$select (data::jsonb->>'money')::numeric from public.saves where user_id=p_u$$;
do $$
declare u uuid:='00000000-0000-4000-8000-000000022701';v numeric;n int;r jsonb;rv timestamptz;
begin
 update crims_economy.l227_cfg set modo='observe';
 perform pg_temp.sv(u,2000,0,0,'[]');
 -- observando: ganho absurdo fica registrado e o saldo não muda
 perform pg_temp.sv(u,1e15+2000,0,0,jsonb_build_array(pg_temp.e('a1','money','basquete__l190BbEnd',2000,1e15+2000)));
 assert pg_temp.din(u)=1e15+2000,'observe alterou saldo';
 assert exists(select 1 from crims_economy.l227_registro where user_id=u and f='basquete' and aceito<ganho),'não registrou excesso';
 perform pg_temp.sv(u,2000,0,0,'[]');
 update crims_economy.l227_cfg set modo='enforce';
 -- prêmio normal de basquete passa inteiro
 update crims_economy.l227_limite set tempo=1000000 where user_id=u and f='basquete';
 perform pg_temp.sv(u,17000,0,0,jsonb_build_array(pg_temp.e('a2','money','basquete__l190BbEnd',2000,17000)));
 assert pg_temp.din(u)=17000,'prêmio legítimo cortado: '||pg_temp.din(u);
 -- transferência não gera ganho
 perform pg_temp.sv(u,7000,10000,0,jsonb_build_array(pg_temp.e('a3','money','transfer_dep',17000,7000,'t1'),pg_temp.e('a4','bank','transfer_dep',0,10000,'t1')));
 assert pg_temp.din(u)=7000,'transferência cortada';
 -- ganho forjado é cortado até o limite, e o recibo diz quanto
 update crims_economy.l227_limite set tempo=5000,lastro=0 where user_id=u and f='rpg';
 perform pg_temp.sv(u,1007000,10000,0,jsonb_build_array(pg_temp.e('a5','money','rpg__rpgVictory',7000,1007000)));
 v:=pg_temp.din(u);assert v between 12000 and 13500,'corte errado: '||v;
 select updated_at into rv from public.saves where user_id=u;r:=public.l227_recibo(1::smallint,rv);
 assert (r#>>'{corte,money}')::numeric=1007000-v,'recibo errado: '||r::text;
 -- saldo mexido sem diário não entra além da folga geral
 update crims_economy.l227_limite set tempo=0,lastro=0 where user_id=u;
 perform pg_temp.sv(u,9e9,10000,0,'[]');assert pg_temp.din(u)<20000,'saldo sem origem aceito: '||pg_temp.din(u);
 -- gasto volta no máximo pelo mesmo valor (venda/devolução)
 v:=pg_temp.din(u);update crims_economy.l227_limite set tempo=0,lastro=0 where user_id=u and f='boate';
 perform pg_temp.sv(u,v-5000,10000,0,jsonb_build_array(pg_temp.e('a6','money','boate__ncbuy',v,v-5000)));
 perform pg_temp.sv(u,v,10000,0,jsonb_build_array(pg_temp.e('a7','money','boate__ocSell',v-5000,v)));
 assert pg_temp.din(u)=v,'devolução cortada';
 -- CCoin sem prova do servidor é cortada
 perform pg_temp.sv(u,v,10000,500000,jsonb_build_array(pg_temp.e('a8','ccoin','loteria__l103LotDrawLocal',0,500000)));
 assert (select (data::jsonb#>>'{l82,cc}')::numeric from public.saves where user_id=u)=0,'CCoin forjada aceita';
 -- prêmio sorteado no servidor entra
 insert into crims_economy.l227_sorteio(user_id,bilhetes,numero,premio_cc,ganhou_cc) values(u,'{7}',7,300000,300000);
 perform pg_temp.sv(u,v,10000,300000,jsonb_build_array(pg_temp.e('a9','ccoin','loteria__l103LotDrawLocal',0,300000)));
 assert (select (data::jsonb#>>'{l82,cc}')::numeric from public.saves where user_id=u)=300000,'prêmio do servidor cortado';
 -- apagar e recriar o save não cria dinheiro
 update crims_economy.l227_limite set tempo=0,lastro=0 where user_id=u;
 delete from public.saves where user_id=u;
 perform pg_temp.sv(u,9e12,10000,300000,'[]');assert pg_temp.din(u)<2e6,'recriar save criou dinheiro: '||pg_temp.din(u);
 -- calibragem 231: troca temporária carteira/banco não vira gasto nem ganho
 update crims_economy.l227_conta set gastos=0 where user_id=u;
 v:=pg_temp.din(u);select lastro into r from (select to_jsonb(lastro) lastro from crims_economy.l227_limite where user_id=u and f='industria') q;
 perform pg_temp.sv(u,v,10000,300000,jsonb_build_array(pg_temp.e('b1','money','industria__k',v,v+9e15),pg_temp.e('b2','money','industria__k',v+9e15,v)));
 assert (select gastos from crims_economy.l227_conta where user_id=u)=0,'troca temporária virou gasto';
 assert (select to_jsonb(lastro) from crims_economy.l227_limite where user_id=u and f='industria')=r,'troca temporária virou lastro';
 -- diário perdido usa a folga dos outros sistemas, e só ela
 update crims_economy.l227_limite set tempo=0,lastro=0 where user_id=u;update crims_economy.l227_limite set tempo=50000 where user_id=u and f='futebol';
 perform pg_temp.sv(u,v+40000,10000,300000,'[]');assert pg_temp.din(u)=v+40000,'diário perdido cortado: '||pg_temp.din(u);
 -- recibo perdido: o aparelho reenvia o saldo cheio e o servidor corta de novo
 update crims_economy.l227_limite set tempo=0,lastro=0 where user_id=u;
 perform pg_temp.sv(u,v+9e12,10000,300000,'[]');assert pg_temp.din(u)<v+2e6,'corte falhou';
 n:=1;perform pg_temp.sv(u,v+9e12,10000,300000,'[]');assert pg_temp.din(u)<v+3e6,'reenvio passou: '||pg_temp.din(u);
 -- renda passiva acompanha o que o jogador possui
 assert crims_economy.l227_renda('{"biz":{"bar":20,"club":20,"cas":20,"lav":20,"pad":20,"res":20,"pos":20,"hot":20},"pres":0}')>2256349,'teto de renda baixo';
 assert crims_economy.l227_renda('{"biz":{"bar":20,"club":20,"cas":20,"lav":20,"pad":20,"res":20,"pos":20,"hot":20},"pres":999}')>119416208,'teto com prestígio baixo';
 assert crims_economy.l227_renda('{"ter":{"cen":1}}')>=420,'teto inicial baixo';
 r:=public.l227_loteria('{1,2,3}',5e9);assert (r->>'numero')::int between 1 and 2000 and (r->>'premio')::numeric=1000000 or r?'espera','loteria';
 r:=public.l227_loteria('{1,2,3}',5e9);assert r?'espera','dois sorteios seguidos';
 raise notice 'L227 OK';
end $$;
