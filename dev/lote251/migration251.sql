CREATE OR REPLACE FUNCTION public.fut_after_save()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare fc jsonb; p record; n text;
begin
  fc := new.stats->'fc';
  select nick, hidden into p from public.profiles where user_id = new.user_id;
  if fc is null or jsonb_typeof(fc) <> 'object' or not found or p.hidden then
    update public.fut_liga set ativo = false, updated_at = now() where user_id = new.user_id and ativo;
    return null;
  end if;
  n := left(nullif(btrim(coalesce(fc->>'n', '')), ''), 24);
  if n is null then return null; end if;
  insert into public.fut_liga as f (user_id, nick, clube, forca, pts, j, v, e, d, sg, temporada, titulos, ativo, updated_at)
  values (new.user_id, p.nick, n,
    greatest(1, least(200, coalesce(public.rk_num(fc->'st', 200), 60)))::integer,
    greatest(0, least(54, coalesce(public.rk_num(fc->'pts', 54), 0)))::integer,
    greatest(0, least(18, coalesce(public.rk_num(fc->'j', 18), 0)))::integer,
    greatest(0, least(18, coalesce(public.rk_num(fc->'v', 18), 0)))::integer,
    greatest(0, least(18, coalesce(public.rk_num(fc->'e', 18), 0)))::integer,
    greatest(0, least(18, coalesce(public.rk_num(fc->'d', 18), 0)))::integer,
    greatest(-200, least(200, coalesce(public.rk_num(fc->'sg', 200), 0)))::integer,
    greatest(1, least(100000, coalesce(public.rk_num(fc->'t', 100000), 1)))::integer,
    greatest(0, least(100000, coalesce(public.rk_num(fc->'tt', 100000), 0)))::integer,
    true, now())
  on conflict (user_id) do update set nick = excluded.nick, clube = excluded.clube, forca = excluded.forca, pts = excluded.pts,
    j = excluded.j, v = excluded.v, e = excluded.e, d = excluded.d, sg = excluded.sg, temporada = excluded.temporada,
    titulos = excluded.titulos, ativo = true, updated_at = now();
  begin perform public.liga_entrar(new.user_id); exception when others then null; end;
  return null;
exception when others then return null;
end $function$;

CREATE OR REPLACE FUNCTION public.liga_entrar(p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare f record; t integer; s integer; sr text;
begin
  select * into f from public.fut_liga where user_id = p_user and ativo;
  if not found then return; end if;
  select id into t from public.liga_temp where not fim order by id desc limit 1;
  if t is null then return; end if;
  update public.liga_time set nome = f.clube, forca = f.forca, nick = f.nick
    where temporada = t and user_id = p_user;
  if found then return; end if;
  select serie into sr from public.liga_div where user_id = p_user;
  s := public.liga_vaga(t, coalesce(sr, 'C'));
  if s is null then return; end if;
  update public.liga_time set user_id = f.user_id, nick = f.nick, nome = f.clube, forca = f.forca
    where temporada = t and slot = s and user_id is null;
  insert into public.liga_div(user_id, serie) values (p_user, coalesce(sr, 'C')) on conflict (user_id) do nothing;
end $function$;

CREATE OR REPLACE FUNCTION public.liga_sync(t integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare f record; s integer; v_forca integer;
begin
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' then return; end if;
  update public.liga_time lt set nome = fl.clube, forca = fl.forca, nick = fl.nick
    from public.fut_liga fl where lt.temporada = t and lt.user_id = fl.user_id and fl.ativo;
  for f in select fl.*, coalesce(d.serie, 'C') as serie from public.fut_liga fl
            left join public.liga_div d on d.user_id = fl.user_id
            where fl.ativo and fl.updated_at > now() - interval '14 days'
            and not exists (select 1 from public.liga_time x where x.temporada = t and x.user_id = fl.user_id)
            order by coalesce(d.serie, 'C'), fl.updated_at desc loop
    s := public.liga_vaga(t, f.serie);
    continue when s is null;
    v_forca := f.forca;
    update public.liga_time set user_id = f.user_id, nick = f.nick, nome = f.clube, forca = v_forca
      where temporada = t and slot = s;
    insert into public.liga_div(user_id, serie) values (f.user_id, f.serie) on conflict (user_id) do nothing;
  end loop;
end $function$;
-- Recover strengths previously capped at 150 from latest matching saved club summary only.
with current_fc as (
  select distinct on (s.user_id) s.user_id,s.stats->'fc' as fc
  from public.saves s join public.fut_liga f on f.user_id=s.user_id and f.ativo
  order by s.user_id,s.updated_at desc,s.slot asc
)
update public.fut_liga f set forca = greatest(1,least(200,public.rk_num(c.fc->'st',200)))::integer
from current_fc c where f.user_id=c.user_id and f.ativo and f.forca=150
  and left(nullif(btrim(coalesce(c.fc->>'n','')),''),24)=f.clube
  and jsonb_typeof(c.fc->'st')='number' and public.rk_num(c.fc->'st',200)>150;

-- Correct only active season strength; historical seasons and scores remain intact.
update public.liga_time lt set forca=fl.forca
from public.fut_liga fl,public.liga_temp t
where lt.temporada=t.id and not t.fim and lt.user_id=fl.user_id and fl.ativo
  and lt.forca is distinct from fl.forca;
