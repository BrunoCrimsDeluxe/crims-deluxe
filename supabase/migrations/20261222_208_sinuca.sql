begin;
create schema if not exists cd3_pool208;
revoke all on schema cd3_pool208 from public,anon,authenticated;
grant usage on schema cd3_pool208 to authenticated;
create table cd3_pool208.queue(uid uuid primary key,room text not null,nick text not null,touched timestamptz not null default now());
create table cd3_pool208.matches(id uuid primary key default gen_random_uuid(),a uuid not null,b uuid not null check(a<>b),nick_a text not null,nick_b text not null,phase text not null default 'playing' check(phase in('playing','finished','abandoned')),state jsonb not null,last jsonb,touched_a timestamptz not null default now(),touched_b timestamptz not null default now(),created timestamptz not null default now(),finished timestamptz,winner uuid,counted boolean not null default false);
create index pool208_queue_room on cd3_pool208.queue(room,touched);
create index pool208_match_a on cd3_pool208.matches(a,created desc);
create index pool208_match_b on cd3_pool208.matches(b,created desc);
create index pool208_results on cd3_pool208.matches(finished) where counted;
create index pool208_active on cd3_pool208.matches(touched_a,touched_b) where phase='playing';
alter table cd3_pool208.queue enable row level security;
alter table cd3_pool208.matches enable row level security;
revoke all on all tables in schema cd3_pool208 from public,anon,authenticated;
create function cd3_pool208.rack() returns jsonb language sql immutable set search_path='' as $$
 select '{"balls":[[0,250,250,1],[1,700,250,1],[2,720.2,238.35,1],[3,720.2,261.65,1],[4,740.4,226.7,1],[5,740.4,273.3,1],[6,760.6,238.35,1],[7,760.6,261.65,1],[8,780.8,250,1],[9,740.4,250,1]],"turn":0,"winner":null,"seq":0,"msg":"Abertura · acerte primeiro a bola 1."}'::jsonb
$$;
-- One bounded fixed step simulation per accepted turn. No client result/position is accepted.
create function cd3_pool208.solve(st jsonb, ang double precision, power double precision) returns jsonb language plpgsql immutable set search_path='' as $$
declare x double precision[]:=array_fill(0::double precision,array[10]); y double precision[]:=array_fill(0::double precision,array[10]); vx double precision[]:=array_fill(0::double precision,array[10]); vy double precision[]:=array_fill(0::double precision,array[10]); alive boolean[]:=array_fill(false,array[10]); pots integer[]:='{}'; i int; j int; k int; v jsonb; dx double precision;dy double precision;d double precision;nx double precision;ny double precision;ov double precision;cl double precision;imp double precision;first_contact int:=0;low int:=9; moving boolean; scratch boolean; foul boolean; won boolean; valid boolean; qx double precision;qy double precision;turn_no int:=(st->>'turn')::int; seq_no int:=(st->>'seq')::int; balls jsonb:='[]'; msg text; speed double precision;
begin
 if ang is null or power is null or ang < -pi() or ang > pi() or power<0 or power>1 then raise exception 'Tacada inválida'; end if;
 for i in 1..10 loop v:=st->'balls'->(i-1);x[i]:=(v->>1)::float8;y[i]:=(v->>2)::float8;alive[i]:=(v->>3)='1';end loop;
 for i in 2..10 loop if alive[i] then low:=i-1;exit;end if;end loop;
 speed:=180+power*1260;vx[1]:=cos(ang)*speed;vy[1]:=sin(ang)*speed;
 for k in 1..540 loop
  for i in 1..10 loop
   if not alive[i] then continue;end if;
   x[i]:=x[i]+vx[i]/90;y[i]:=y[i]+vy[i]/90;vx[i]:=vx[i]*.985;vy[i]:=vy[i]*.985;
   if vx[i]*vx[i]+vy[i]*vy[i]<49 then vx[i]:=0;vy[i]:=0;end if;
   if (x[i]<22 or x[i]>978 or abs(x[i]-500)<22) and (y[i]<22 or y[i]>478) then alive[i]:=false;vx[i]:=0;vy[i]:=0;pots:=array_append(pots,i-1);continue;end if;
   if x[i]<11.5 then x[i]:=11.5;vx[i]:=abs(vx[i])*.83;elsif x[i]>988.5 then x[i]:=988.5;vx[i]:=-abs(vx[i])*.83;end if;
   if y[i]<11.5 then y[i]:=11.5;vy[i]:=abs(vy[i])*.83;elsif y[i]>488.5 then y[i]:=488.5;vy[i]:=-abs(vy[i])*.83;end if;
  end loop;
  for i in 1..9 loop if not alive[i] then continue;end if;
   for j in i+1..10 loop if not alive[j] then continue;end if;dx:=x[j]-x[i];dy:=y[j]-y[i];if dx*dx+dy*dy>=529 then continue;end if;
    d:=sqrt(dx*dx+dy*dy);nx:=case when d>.00001 then dx/d else 1 end;ny:=case when d>.00001 then dy/d else 0 end;ov:=(23-d)/2+.005;
    x[i]:=x[i]-nx*ov;y[i]:=y[i]-ny*ov;x[j]:=x[j]+nx*ov;y[j]:=y[j]+ny*ov;
    cl:=(vx[i]-vx[j])*nx+(vy[i]-vy[j])*ny;
    if cl>0 then imp:=cl*.97;vx[i]:=vx[i]-nx*imp;vy[i]:=vy[i]-ny*imp;vx[j]:=vx[j]+nx*imp;vy[j]:=vy[j]+ny*imp;if i=1 and first_contact=0 then first_contact:=j-1;end if;end if;
   end loop;
  end loop;
  moving:=false;for i in 1..10 loop if abs(vx[i])+abs(vy[i])>0 then moving:=true;exit;end if;end loop;if not moving then exit;end if;
 end loop;
 scratch:=0=any(pots);foul:=first_contact<>low or scratch;won:=not foul and 9=any(pots);
 -- Respot white on scratch and 9 on foul. Deterministic free spot search.
 for i in 1..10 loop
  if not ((i=1 and not alive[i]) or (i=10 and foul and not alive[i])) then continue;end if;
  for k in 0..39 loop
   qx:=case when k=0 then case when i=1 then 250 else 750 end else 50+(k%10)*95 end;qy:=case when k=0 then 250 else 65+(k/10)*120 end;
   valid:=true;for j in 1..10 loop if j<>i and alive[j] and (x[j]-qx)*(x[j]-qx)+(y[j]-qy)*(y[j]-qy)<=576 then valid:=false;exit;end if;end loop;
   if valid then x[i]:=qx;y[i]:=qy;alive[i]:=true;exit;end if;
  end loop;
 end loop;
 for i in 1..10 loop balls:=balls||jsonb_build_array(jsonb_build_array(i-1,x[i],y[i],case when alive[i] then 1 else 0 end));end loop;
 msg:=case when won then 'Bola 9 encaçapada!' when foul then 'Falta · próxima vez do adversário.' when cardinality(pots)>0 then 'Boa tacada · continue.' else 'Tacada sem encaçapar · troque a vez.' end;
 return jsonb_build_object('balls',balls,'turn',case when not foul and cardinality(pots)>0 then turn_no else 1-turn_no end,'winner',case when won then turn_no else null end,'seq',seq_no+1,'msg',msg);
end $$;
create function cd3_pool208.command(p_op text,p_room text,p_match uuid,p_seq integer,p_angle double precision,p_power double precision) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); g cd3_pool208.matches%rowtype;q cd3_pool208.queue%rowtype;room_key text;nick_key text;side_no int;new_state jsonb;w uuid;allow_score boolean;wk timestamptz;rows jsonb;
begin
 if u is null then raise exception 'Sessão necessária' using errcode='42501';end if;
 if p_op is null or p_op not in ('join','status','shot','leave','rank') then raise exception 'Operação inválida';end if;
 if p_op='rank' then
  wk:=date_trunc('week',now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo';
  select coalesce(jsonb_agg(to_jsonb(r) order by r.points desc,r.nick),'[]'::jsonb) into rows from (
   select coalesce(max(case when m.winner=m.a then m.nick_a else m.nick_b end),'Jogador') nick,count(*)::int wins,(count(*)*3)::int points from cd3_pool208.matches m where m.counted and m.finished>=wk group by m.winner order by points desc,nick limit 50
  ) r;return jsonb_build_object('phase','rank','rows',rows);
 end if;
 if p_op='join' then
  perform pg_advisory_xact_lock(20820261222);
  delete from cd3_pool208.queue where touched<now()-interval '45 seconds';
  update cd3_pool208.matches set phase='abandoned',finished=now() where phase='playing' and (touched_a<now()-interval '120 seconds' or touched_b<now()-interval '120 seconds');
  select * into g from cd3_pool208.matches where (a=u or b=u) and phase='playing' order by created desc limit 1 for update;
  if g.id is null then
   room_key:=upper(trim(coalesce(p_room,'')));if room_key !~ '^[A-Z0-9-]{0,24}$' then raise exception 'Código de sala inválido';end if;
   select left(coalesce(nullif(nick,''),'Jogador'),24) into nick_key from public.ranking where user_id=u;nick_key:=coalesce(nick_key,'Jogador');
   delete from cd3_pool208.queue where uid=u;
   select * into q from cd3_pool208.queue where room=room_key and uid<>u order by touched,uid limit 1 for update skip locked;
   if found then
    insert into cd3_pool208.matches(a,b,nick_a,nick_b,state) values(q.uid,u,q.nick,nick_key,cd3_pool208.rack()) returning * into g;
    delete from cd3_pool208.queue where uid in(q.uid,u);
   else
    insert into cd3_pool208.queue(uid,room,nick) values(u,room_key,nick_key);
    return jsonb_build_object('phase','waiting','room',room_key);
   end if;
  end if;
 elsif p_op='shot' then
  select * into g from cd3_pool208.matches where id=p_match and (a=u or b=u) for update;
  if not found then raise exception 'Sala indisponível' using errcode='42501';end if;
 else
  select * into g from cd3_pool208.matches where (a=u or b=u) and (p_match is null or id=p_match) and phase='playing' order by created desc limit 1 for update;
  if p_op='leave' then delete from cd3_pool208.queue where uid=u;if g.id is not null then update cd3_pool208.matches set phase='abandoned',finished=now() where id=g.id returning * into g;end if;return jsonb_build_object('phase','idle');end if;
  if g.id is null then
   update cd3_pool208.queue set touched=now() where uid=u and touched>=now()-interval '45 seconds' returning * into q;
   if q.uid is not null then return jsonb_build_object('phase','waiting','room',q.room);end if;
   select * into g from cd3_pool208.matches where a=u or b=u order by created desc limit 1;
  end if;
 end if;
 if g.id is null then return jsonb_build_object('phase','idle');end if;
 side_no:=case when g.a=u then 0 else 1 end;
 if g.phase='playing' then
  if g.touched_a<now()-interval '120 seconds' or g.touched_b<now()-interval '120 seconds' then update cd3_pool208.matches set phase='abandoned',finished=now() where id=g.id returning * into g;
  elsif p_op='shot' then
   if p_seq is null or p_seq<>(g.state->>'seq')::int or side_no<>(g.state->>'turn')::int then
    -- Duplicate/stale commands never simulate or score twice.
    return jsonb_build_object('phase',g.phase,'id',g.id,'side',side_no,'names',jsonb_build_array(g.nick_a,g.nick_b),'state',g.state,'last',g.last);
   end if;
   if p_angle is null or p_power is null or p_angle < -pi() or p_angle > pi() or p_power<0.08 or p_power>1 then raise exception 'Tacada inválida';end if;
   new_state:=cd3_pool208.solve(g.state,p_angle,p_power);
   if (new_state->>'winner') is not null then
    w:=case when (new_state->>'winner')::int=0 then g.a else g.b end;
    -- One scored result for the same pair per Brasília calendar day.
    perform pg_advisory_xact_lock(hashtextextended(least(g.a,g.b)::text||greatest(g.a,g.b)::text,208));
    select not exists(select 1 from cd3_pool208.matches m where m.counted and ((m.a=g.a and m.b=g.b) or (m.a=g.b and m.b=g.a)) and (m.finished at time zone 'America/Sao_Paulo')::date=(now() at time zone 'America/Sao_Paulo')::date) into allow_score;
   end if;
   update cd3_pool208.matches set state=new_state,last=jsonb_build_object('prev',g.state,'angle',p_angle,'power',p_power),phase=case when w is not null then 'finished' when (new_state->>'seq')::int>=120 then 'abandoned' else 'playing' end,winner=w,counted=coalesce(allow_score,false),finished=case when w is not null or (new_state->>'seq')::int>=120 then now() else null end,touched_a=case when side_no=0 then now() else touched_a end,touched_b=case when side_no=1 then now() else touched_b end where id=g.id returning * into g;
  elsif p_op='status' then update cd3_pool208.matches set touched_a=case when side_no=0 then now() else touched_a end,touched_b=case when side_no=1 then now() else touched_b end where id=g.id returning * into g;
  end if;
 end if;
 return jsonb_build_object('phase',g.phase,'id',g.id,'side',side_no,'names',jsonb_build_array(g.nick_a,g.nick_b),'state',g.state,'last',g.last);
end $$;
revoke all on all functions in schema cd3_pool208 from public,anon,authenticated;
grant execute on function cd3_pool208.command(text,text,uuid,integer,double precision,double precision) to authenticated;
create function public.pool208_command(p_op text,p_room text default null,p_match uuid default null,p_seq integer default null,p_angle double precision default null,p_power double precision default null) returns jsonb language sql security invoker set search_path='' as $$
 select cd3_pool208.command(p_op,p_room,p_match,p_seq,p_angle,p_power)
$$;
revoke all on function public.pool208_command(text,text,uuid,integer,double precision,double precision) from public,anon,authenticated;
grant execute on function public.pool208_command(text,text,uuid,integer,double precision,double precision) to authenticated;
commit;
