-- Lote 204: salas arcade 4x4. Sem alteração de saves, economia ou ranking anterior.
-- Host simula o motor existente; guest envia controles. Partida amistosa, não competitiva.
begin;
create schema cd3_bb204;
revoke all on schema cd3_bb204 from public,anon,authenticated;
grant usage on schema cd3_bb204 to authenticated;
create table cd3_bb204.queue(
 uid uuid primary key references auth.users(id) on delete cascade,
 room text not null check(room ~ '^[A-Z0-9-]{0,24}$'),
 team text not null check(char_length(team) between 1 and 24),
 roster jsonb not null check(jsonb_typeof(roster)='array' and jsonb_array_length(roster) between 4 and 12),
 touched timestamptz not null default now()
);
create index bb204_queue_room on cd3_bb204.queue(room,touched);
create table cd3_bb204.matches(
 id uuid primary key default gen_random_uuid(),
 a uuid not null references auth.users(id) on delete cascade,
 b uuid not null references auth.users(id) on delete cascade check(a<>b),
 team_a text not null, team_b text not null,
 roster_a jsonb not null, roster_b jsonb not null,
 phase text not null default 'playing' check(phase in ('playing','finished','abandoned')),
 seq_a bigint not null default 0, seq_b bigint not null default 0,
 frame jsonb, controls jsonb, touched_a timestamptz not null default now(), touched_b timestamptz not null default now(),
 created timestamptz not null default now()
);
create index bb204_match_a on cd3_bb204.matches(a,created desc);
create index bb204_match_b on cd3_bb204.matches(b,created desc);
create index bb204_active on cd3_bb204.matches(touched_a,touched_b) where phase='playing';
alter table cd3_bb204.queue enable row level security;
alter table cd3_bb204.matches enable row level security;
revoke all on all tables in schema cd3_bb204 from public,anon,authenticated;
create function cd3_bb204.command(p_op text,p_room text,p_team text,p_match uuid,p_seq bigint,p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); g cd3_bb204.matches%rowtype; q cd3_bb204.queue%rowtype; room_key text; name_key text; member boolean;
begin
 if u is null then raise exception 'Sessão necessária' using errcode='42501'; end if;
 if p_op not in ('join','status','host','guest','leave') then raise exception 'Operação inválida'; end if;
 if p_payload is not null and pg_column_size(p_payload)>24000 then raise exception 'Mensagem muito grande'; end if;
 -- Apenas matchmaking usa lock global. Frames travam somente a sala em questão.
 if p_op in ('join','status','leave') then
  perform pg_advisory_xact_lock(20420261222);
  delete from cd3_bb204.queue where touched<now()-interval '30 seconds';
  update cd3_bb204.matches set phase='abandoned' where phase='playing' and (touched_a<now()-interval '35 seconds' or touched_b<now()-interval '35 seconds');
  delete from cd3_bb204.matches where phase<>'playing' and created<now()-interval '7 days';
 end if;
 if p_op in ('host','guest') then
  select * into g from cd3_bb204.matches where id=p_match and (a=u or b=u) for update;
  if not found then raise exception 'Sala indisponível' using errcode='42501'; end if;
  if (p_op='host' and g.a<>u) or (p_op='guest' and g.b<>u) then raise exception 'Papel inválido' using errcode='42501'; end if;
  if g.phase='playing' and (g.touched_a<now()-interval '35 seconds' or g.touched_b<now()-interval '35 seconds') then
   update cd3_bb204.matches set phase='abandoned' where id=g.id returning * into g;
  end if;
  if g.phase='playing' then
   if p_seq is null or p_seq<1 then raise exception 'Sequência inválida'; end if;
   if p_op='host' and p_seq>g.seq_a then
    if jsonb_typeof(p_payload) is distinct from 'object' or jsonb_typeof(p_payload->'home') is distinct from 'array' or jsonb_typeof(p_payload->'away') is distinct from 'array' or jsonb_array_length(p_payload->'home')<>4 or jsonb_array_length(p_payload->'away')<>4 or coalesce(p_payload->>'phase','') not in ('tip','live','dead','ft','end') then raise exception 'Frame inválido'; end if;
    update cd3_bb204.matches set frame=p_payload,seq_a=p_seq,touched_a=now(),phase=case when p_payload->>'phase'='end' then 'finished' else 'playing' end where id=g.id returning * into g;
   elsif p_op='guest' and p_seq>g.seq_b then
    if jsonb_typeof(p_payload) is distinct from 'object' or jsonb_typeof(p_payload->'actions') is distinct from 'array' or jsonb_array_length(p_payload->'actions')>24 then raise exception 'Controles inválidos'; end if;
    update cd3_bb204.matches set controls=p_payload,seq_b=p_seq,touched_b=now() where id=g.id returning * into g;
   end if;
  end if;
 else
  select * into g from cd3_bb204.matches where (a=u or b=u) and phase='playing' order by created desc limit 1 for update;
  if p_op='leave' then
   delete from cd3_bb204.queue where uid=u;
   if g.id is not null then update cd3_bb204.matches set phase='abandoned' where id=g.id returning * into g; end if;
  elsif p_op='join' and g.id is null then
   room_key:=upper(trim(coalesce(p_room,'')));name_key:=left(trim(coalesce(p_team,'')),24);
   if room_key !~ '^[A-Z0-9-]{0,24}$' or name_key='' or jsonb_typeof(p_payload) is distinct from 'array' or jsonb_array_length(p_payload) not between 4 and 12 then raise exception 'Equipe ou sala inválida'; end if;
   delete from cd3_bb204.queue where uid=u;
   select * into q from cd3_bb204.queue where room=room_key and uid<>u order by touched,uid limit 1 for update;
   if found then
    insert into cd3_bb204.matches(a,b,team_a,team_b,roster_a,roster_b) values(q.uid,u,q.team,name_key,q.roster,p_payload) returning * into g;
    delete from cd3_bb204.queue where uid in(q.uid,u);
   else
    insert into cd3_bb204.queue(uid,room,team,roster) values(u,room_key,name_key,p_payload);
    return jsonb_build_object('phase','waiting','room',room_key);
   end if;
  elsif p_op='status' then
   update cd3_bb204.queue set touched=now() where uid=u returning * into q;
   if g.id is null and q.uid is not null then return jsonb_build_object('phase','waiting','room',q.room); end if;
  end if;
  if g.id is null then
   if p_op='leave' then return jsonb_build_object('phase','idle'); end if;
   select * into g from cd3_bb204.matches where a=u or b=u order by created desc limit 1;
  end if;
 end if;
 if g.id is null then return jsonb_build_object('phase','idle'); end if;
 member:=g.a=u;
 return jsonb_build_object('phase',g.phase,'id',g.id,'side',case when member then 0 else 1 end,
  'names',jsonb_build_array(g.team_a,g.team_b),'rosters',jsonb_build_array(g.roster_a,g.roster_b),
  'seq',case when member then g.seq_b else g.seq_a end,'own_seq',case when member then g.seq_a else g.seq_b end,
  'peer_age',extract(epoch from now()-case when member then g.touched_b else g.touched_a end),
  'payload',case when member then g.controls else g.frame end);
end $$;
revoke all on function cd3_bb204.command(text,text,text,uuid,bigint,jsonb) from public,anon,authenticated;
grant execute on function cd3_bb204.command(text,text,text,uuid,bigint,jsonb) to authenticated;
create function public.bb204_command(p_op text,p_room text default null,p_team text default null,p_match uuid default null,p_seq bigint default null,p_payload jsonb default null)
returns jsonb language sql security invoker set search_path='' as $$
 select cd3_bb204.command(p_op,p_room,p_team,p_match,p_seq,p_payload)
$$;
revoke all on function public.bb204_command(text,text,text,uuid,bigint,jsonb) from public,anon,authenticated;
grant execute on function public.bb204_command(text,text,text,uuid,bigint,jsonb) to authenticated;
commit;
