-- Crims Deluxe Lote 195. Migração aditiva; não altera saves, perfis ou economia.
-- Executar pelo Supabase SQL Editor/migration após revisão em ambiente de teste.
begin;
create schema cd3_bb195;
revoke all on schema cd3_bb195 from public, anon, authenticated;
grant usage on schema cd3_bb195 to authenticated;
create table cd3_bb195.queue (
 uid uuid primary key references auth.users(id) on delete cascade,
 team text not null check(char_length(team) between 3 and 24),
 room text not null check(room ~ '^[A-Z0-9-]{0,24}$'),
 touched timestamptz not null default now()
);
create index bb195_queue_room on cd3_bb195.queue(room,touched);
create table cd3_bb195.matches (
 id uuid primary key default gen_random_uuid(),
 a uuid not null references auth.users(id) on delete cascade,
 b uuid not null references auth.users(id) on delete cascade,
 name_a text not null, name_b text not null,
 phase text not null default 'playing' check(phase in ('playing','finished','abandoned')),
 turn integer not null default 1 check(turn between 1 and 12),
 score_a integer not null default 0 check(score_a between 0 and 18),
 score_b integer not null default 0 check(score_b between 0 and 18),
 move_a text, move_b text,
 last_play text not null default 'Bola ao alto!',
 created timestamptz not null default clock_timestamp(),
 updated timestamptz not null default now(),
 deadline timestamptz not null default now()+interval '90 seconds',
 check(a<>b)
);
create index bb195_matches_a on cd3_bb195.matches(a,created desc);
create index bb195_matches_b on cd3_bb195.matches(b,created desc);
create index bb195_matches_deadline on cd3_bb195.matches(deadline) where phase='playing';
alter table cd3_bb195.queue enable row level security;
alter table cd3_bb195.matches enable row level security;
revoke all on all tables in schema cd3_bb195 from public, anon, authenticated;
-- Private helpers. ALL changes serialized at this small game boundary; no client scores.
create function cd3_bb195.expire() returns void language sql security invoker set search_path='' as $$
 delete from cd3_bb195.queue where touched < now()-interval '35 seconds';
 update cd3_bb195.matches set phase='abandoned',updated=now(),last_play='Partida encerrada por inatividade. Sem pontos no ranking.'
 where phase='playing' and deadline<now();
$$;
create function cd3_bb195.snapshot(u uuid) returns jsonb language plpgsql security invoker set search_path='' as $$
declare g cd3_bb195.matches%rowtype; q cd3_bb195.queue%rowtype; side_a boolean;
begin
 select * into g from cd3_bb195.matches where (a=u or b=u) and phase='playing' order by created desc limit 1;
 if not found then
  select * into q from cd3_bb195.queue where uid=u;
  if found then return jsonb_build_object('phase','waiting','room',q.room,'team',q.team); end if;
  select * into g from cd3_bb195.matches where a=u or b=u order by created desc limit 1;
 end if;
 if g.id is null then return jsonb_build_object('phase','idle'); end if;
 side_a:=g.a=u;
 return jsonb_build_object('phase',g.phase,'id',g.id,'turn',g.turn,'total',12,
  'team',case when side_a then g.name_a else g.name_b end,
  'opponent',case when side_a then g.name_b else g.name_a end,
  'score',case when side_a then g.score_a else g.score_b end,
  'against',case when side_a then g.score_b else g.score_a end,
  'attack',side_a=(g.turn%2=1),
  'submitted',case when side_a then g.move_a is not null else g.move_b is not null end,
  'last',g.last_play,'seconds',greatest(0,ceil(extract(epoch from g.deadline-now()))::integer));
end $$;
-- Only this function is callable by authenticated via the public invoker wrapper.
create function cd3_bb195.command(p_op text,p_team text,p_room text,p_match uuid,p_turn integer,p_move text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); g cd3_bb195.matches%rowtype; opp cd3_bb195.queue%rowtype;
 t text; room_key text; attacking boolean; a_attack boolean; shot text; defense text; probability double precision; pts integer; r jsonb;
begin
 if u is null then raise exception 'Sessão necessária' using errcode='42501'; end if;
 if p_op='rank' then
  select coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) into r from (
   select (array_agg(team order by created desc))[1] as team, count(*)::integer as games,
    count(*) filter(where pf>pa)::integer as wins,count(*) filter(where pf=pa)::integer as draws,
    count(*) filter(where pf<pa)::integer as losses,
    (count(*) filter(where pf>pa)*3+count(*) filter(where pf=pa))::integer as points
   from (
    select a as uid,name_a as team,score_a as pf,score_b as pa,created from cd3_bb195.matches where phase='finished'
    union all select b,name_b,score_b,score_a,created from cd3_bb195.matches where phase='finished'
   ) v group by uid order by points desc, wins desc, team limit 50
  ) x; return r;
 end if;
 perform pg_advisory_xact_lock(19520261221);
 perform cd3_bb195.expire();
 select * into g from cd3_bb195.matches where (a=u or b=u) and phase='playing' limit 1 for update;
 if p_op='status' then
  update cd3_bb195.queue set touched=now() where uid=u;
 elsif p_op='join' then
  if g.id is not null then return cd3_bb195.snapshot(u); end if;
  t:=left(btrim(coalesce(p_team,'')),24);room_key:=upper(btrim(coalesce(p_room,'')));
  if char_length(t)<3 or room_key !~ '^[A-Z0-9-]{0,24}$' then raise exception 'Nome ou código de sala inválido'; end if;
  delete from cd3_bb195.queue where uid=u;
  select * into opp from cd3_bb195.queue q where q.room=room_key and q.uid<>u
   and not exists(select 1 from cd3_bb195.matches m where m.phase='playing' and (m.a=q.uid or m.b=q.uid))
   order by q.touched,q.uid limit 1 for update;
  if found then
   insert into cd3_bb195.matches(a,b,name_a,name_b) values(opp.uid,u,opp.team,t);
   delete from cd3_bb195.queue where uid=opp.uid or uid=u;
  else insert into cd3_bb195.queue(uid,team,room) values(u,t,room_key); end if;
 elsif p_op='leave' then
  delete from cd3_bb195.queue where uid=u;
  if g.id is not null then update cd3_bb195.matches set phase='abandoned',updated=now(),last_play='Partida cancelada. Sem pontos no ranking.' where id=g.id; end if;
 elsif p_op='move' then
  if g.id is null or g.id is distinct from p_match or g.turn is distinct from p_turn then return cd3_bb195.snapshot(u); end if;
  a_attack:=g.turn%2=1; attacking:=(g.a=u)=a_attack;
  if p_move is null or (attacking and p_move not in ('drive','mid','three')) or (not attacking and p_move not in ('paint','midguard','arc')) then raise exception 'Jogada inválida'; end if;
  -- Reenvios e cliques duplos: primeira escolha permanece imutável.
  if (g.a=u and g.move_a is not null) or (g.b=u and g.move_b is not null) then return cd3_bb195.snapshot(u); end if;
  if g.a=u then g.move_a:=p_move; else g.move_b:=p_move; end if;
  if g.move_a is null or g.move_b is null then
   update cd3_bb195.matches set move_a=g.move_a,move_b=g.move_b,updated=now() where id=g.id;
  else
   shot:=case when a_attack then g.move_a else g.move_b end;defense:=case when a_attack then g.move_b else g.move_a end;
   probability:=case shot when 'drive' then .74 when 'mid' then .62 else .49 end;
   if (shot='drive' and defense='paint') or (shot='mid' and defense='midguard') or (shot='three' and defense='arc') then probability:=probability-.30;
   elsif (shot='drive' and defense='arc') or (shot='three' and defense='paint') then probability:=probability+.12; end if;
   pts:=case when random()<probability then case when shot='three' then 3 else 2 end else 0 end;
   g.last_play:=(case when a_attack then g.name_a else g.name_b end)||': '||(case shot when 'drive' then 'infiltração' when 'mid' then 'arremesso de média distância' else 'bola de três' end)||case when pts=0 then ' — defesa segura!' else ' — +'||pts||' pontos!' end;
   update cd3_bb195.matches set score_a=score_a+case when a_attack then pts else 0 end,score_b=score_b+case when a_attack then 0 else pts end,
    last_play=g.last_play,turn=least(12,g.turn+1),phase=case when g.turn=12 then 'finished' else 'playing' end,
    move_a=null,move_b=null,updated=now(),deadline=now()+interval '90 seconds' where id=g.id;
  end if;
 else raise exception 'Operação inválida'; end if;
 return cd3_bb195.snapshot(u);
end $$;
revoke all on all functions in schema cd3_bb195 from public,anon,authenticated;
grant execute on function cd3_bb195.command(text,text,text,uuid,integer,text) to authenticated;
create function public.bb195_command(p_op text,p_team text default null,p_room text default null,p_match uuid default null,p_turn integer default null,p_move text default null)
returns jsonb language sql security invoker set search_path='' as $$
 select cd3_bb195.command(p_op,p_team,p_room,p_match,p_turn,p_move);
$$;
revoke all on function public.bb195_command(text,text,text,uuid,integer,text) from public,anon,authenticated;
grant execute on function public.bb195_command(text,text,text,uuid,integer,text) to authenticated;
-- Verificação atômica: as três identidades e todos os dados de teste
-- são revertidos pela subtransação. Se houver falha, toda a migração aborta.
-- Pré-condição verificada em produção: auth.users não tem triggers de usuário.
do $check$
declare u1 uuid:=gen_random_uuid();u2 uuid:=gen_random_uuid();u3 uuid:=gen_random_uuid();
 g jsonb; mid uuid; i integer; r jsonb; before_move jsonb; expected integer;
begin
 if has_function_privilege('anon','public.bb195_command(text,text,text,uuid,integer,text)','EXECUTE')
    or has_table_privilege('authenticated','cd3_bb195.matches','SELECT')
    or has_table_privilege('authenticated','cd3_bb195.matches','UPDATE')
    or not has_function_privilege('authenticated','public.bb195_command(text,text,text,uuid,integer,text)','EXECUTE')
 then raise exception 'BB195: privilégios incorretos'; end if;
 begin
  insert into auth.users(id) values(u1),(u2),(u3);
  perform set_config('request.jwt.claim.sub',u1::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u1,'role','authenticated')::text,true);
  g:=public.bb195_command('join','Teste A','AUTOTESTE');
  if g->>'phase' is distinct from 'waiting' then raise exception 'BB195: fila'; end if;
  perform set_config('request.jwt.claim.sub',u2::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u2,'role','authenticated')::text,true);
  g:=public.bb195_command('join','Teste B','AUTOTESTE');mid:=(g->>'id')::uuid;
  if g->>'phase' is distinct from 'playing' or mid is null or g->>'opponent' is distinct from 'Teste A' then raise exception 'BB195: pareamento'; end if;
  perform set_config('request.jwt.claim.sub',u3::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u3,'role','authenticated')::text,true);
  g:=public.bb195_command('move',null,null,mid,1,'drive');
  if g->>'phase' is distinct from 'idle' then raise exception 'BB195: isolamento'; end if;
  for i in 1..12 loop
   perform set_config('request.jwt.claim.sub',u1::text,true);
   perform set_config('request.jwt.claims',jsonb_build_object('sub',u1,'role','authenticated')::text,true);
   g:=public.bb195_command('move',null,null,mid,i,case when i%2=1 then 'drive' else 'paint' end);
   if g->>'submitted' is distinct from 'true' or (g->>'turn')::integer<>i then raise exception 'BB195: primeiro lance'; end if;
   before_move:=g;
   g:=public.bb195_command('move',null,null,mid,i,case when i%2=1 then 'three' else 'arc' end);
   if g->>'score' is distinct from before_move->>'score' or g->>'turn' is distinct from before_move->>'turn' then raise exception 'BB195: duplicata'; end if;
   perform set_config('request.jwt.claim.sub',u2::text,true);
   perform set_config('request.jwt.claims',jsonb_build_object('sub',u2,'role','authenticated')::text,true);
   g:=public.bb195_command('move',null,null,mid,i,case when i%2=1 then 'paint' else 'three' end);
   expected:=least(12,i+1);
   if (g->>'turn')::integer<>expected then raise exception 'BB195: avanço da posse'; end if;
  end loop;
  if g->>'phase' is distinct from 'finished' or (g->>'score')::integer not between 0 and 18 or (g->>'against')::integer not between 0 and 18 then raise exception 'BB195: resultado'; end if;
  r:=public.bb195_command('rank');
  if jsonb_array_length(r)<>2 then raise exception 'BB195: ranking'; end if;
  -- A saída de uma nova partida não deve gerar pontos adicionais.
  g:=public.bb195_command('join','Teste B','AUTOTESTE2');
  perform set_config('request.jwt.claim.sub',u1::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u1,'role','authenticated')::text,true);
  g:=public.bb195_command('join','Teste A','AUTOTESTE2');
  g:=public.bb195_command('leave');
  if g->>'phase' is distinct from 'abandoned' or public.bb195_command('rank')<>r then raise exception 'BB195: cancelamento'; end if;
  raise exception using errcode='BB195',message='ROLLBACK_TEST_FIXTURES';
 exception when sqlstate 'BB195' then
  if sqlerrm<>'ROLLBACK_TEST_FIXTURES' then raise; end if;
 end;
 if exists(select 1 from auth.users where id in (u1,u2,u3)) or exists(select 1 from cd3_bb195.matches) or exists(select 1 from cd3_bb195.queue) then raise exception 'BB195: dados de teste não revertidos'; end if;
end $check$;
notify pgrst,'reload schema';
commit;
