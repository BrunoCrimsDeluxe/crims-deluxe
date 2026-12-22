-- Lote 207: disputa concorrente de terrenos da fazenda, sem alterar dados existentes.
-- Serializa reservas da mesma conta (limite de 12) e revalida o dono no upsert.
CREATE OR REPLACE FUNCTION public.farm_set(l integer, p jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare u uuid:=auth.uid(); n text; o record; c int; changed int;
begin
 if u is null then return 'login'; end if;
 if l is null or l<0 or l>=30 then return 'invalido'; end if;
 if p is null or jsonb_typeof(p)<>'object' or length(p::text)>600 then return 'invalido'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('crims-farm-set:'||u::text,0));
 select user_id, at into o from public.farm_lote where lote=l;
 if found and o.user_id<>u and o.at>now()-interval '3 days' then return 'ocupado'; end if;
 select count(*) into c from public.farm_lote where user_id=u and lote<>l and at>now()-interval '3 days';
 if c>=12 then return 'limite'; end if;
 select nick into n from public.ranking where user_id=u;
 insert into public.farm_lote(lote,user_id,nick,d,at) values(l,u,coalesce(nullif(n,''),'Jogador'),p,now())
 on conflict(lote) do update set user_id=excluded.user_id,nick=excluded.nick,d=excluded.d,at=now()
 where farm_lote.user_id=excluded.user_id or farm_lote.at<=now()-interval '3 days';
 get diagnostics changed = row_count;
 if changed=0 then return 'ocupado'; end if;
 return 'ok';
end $function$;
