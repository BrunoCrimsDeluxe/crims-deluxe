-- Lote 236: gatilho de prestígio/nível e ranking lendo valores conferidos.
-- Instalar depois de 01_prepare236.sql. O bloqueio só vale depois de 03_activate236.sql.
-- Não altera valores já gravados. Mantém L231, L232, L233, auditoria e RLS.

create or replace function crims_economy.l236_reason(
 b jsonb, a jsonb, is_new boolean, elapsed interval, permit boolean, legacy_prestige boolean, admin_touch boolean
) returns text language plpgsql immutable set search_path='' as $$
declare bp integer; ap integer; bl integer; al integer; bx numeric; ax numeric; bd integer; ad integer;
 bxp numeric; axp numeric; budget numeric;
begin
 if a is null then return 'INVALID_PROGRESS'; end if;
 ap:=(a->>'pres')::integer; al:=(a->>'lv')::integer; ax:=(a->>'xp')::numeric; ad:=(a->>'day')::integer;
 if ap is null or al is null or ax is null or ad is null then return 'INVALID_PROGRESS'; end if;
 if ax>=al*100 then return 'INVALID_XP'; end if;
 if is_new then
  if ap=0 and al=1 then return null; end if;
  return 'UNVERIFIED_INITIAL_PROGRESS';
 end if;
 if b is null then return 'LEGACY_PROGRESS_REVIEW'; end if;
 bp:=(b->>'pres')::integer; bl:=(b->>'lv')::integer; bx:=(b->>'xp')::numeric; bd:=(b->>'day')::integer;
 if admin_touch then return null; end if;
 if ap<bp then return 'PRESTIGE_DECREASE'; end if;
 if ap>bp+1 then return 'UNVERIFIED_PRESTIGE'; end if;
 if ap=bp+1 then
  if al<>1 or ad<>1 then return 'PRESTIGE_RESET_REQUIRED'; end if;
  if permit then return null; end if;
  if legacy_prestige then return null; end if;
  return 'UNVERIFIED_PRESTIGE';
 end if;
 -- Prestígio igual: nível só cai em recomeço (reset/manual/hardcore), nunca para explorar o ranking.
 if al<bl then
  if al=1 and ad=1 then return null; end if;
  return 'LEVEL_DECREASE';
 end if;
 bxp:=crims_economy.l236_total_xp(bl,bx); axp:=crims_economy.l236_total_xp(al,ax);
 if bxp is null or axp is null then return 'INVALID_PROGRESS'; end if;
 -- XP pode oscilar no mesmo nível (arredondamento); o ranking usa o nível, não o XP.
 if al=bl then return null; end if;
 budget:=crims_economy.l236_xp_budget(elapsed);
 if axp-bxp>budget then return 'UNVERIFIED_LEVEL'; end if;
 return null;
end $$;

create or replace function crims_economy.l236_gate()
returns trigger language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); en boolean; prior public.saves%rowtype; fresh boolean; oldd jsonb; newd jsonb;
 b jsonb; a jsonb; reason text; elapsed interval; permit boolean:=false; legacy boolean:=false; admin_touch boolean:=false;
 nw numeric; prog crims_economy.l236_progress%rowtype; consumed integer:=0; old_l53 bigint; new_l53 bigint;
begin
 if u is null and coalesce(auth.role(),'') not in ('anon','authenticated') then return new; end if;
 select enabled into en from crims_economy.l236_config where id=1;
 if not coalesce(en,false) then return new; end if;
 if u is null then return null; end if;
 if tg_op='UPDATE' then prior:=old;
 else
  perform pg_advisory_xact_lock(hashtextextended('l236:'||new.user_id::text||':'||new.slot::text,0));
  select * into prior from public.saves s where s.user_id=new.user_id and s.slot=new.slot for update;
 end if;
 fresh:=prior.user_id is null;
 begin newd:=new.data::jsonb; exception when others then newd:=null; end;
 a:=crims_economy.l236_state(newd);
 if not fresh then
  begin oldd:=prior.data::jsonb; exception when others then oldd:=null; end;
  b:=crims_economy.l236_state(oldd);
  elapsed:=clock_timestamp()-coalesce((select seen_at from crims_economy.l236_progress p where p.user_id=new.user_id and p.slot=new.slot),prior.updated_at);
  old_l53:=case when (oldd->>'l53a') ~ '^[0-9]{1,18}$' then (oldd->>'l53a')::bigint else 0 end;
  new_l53:=case when (newd->>'l53a') ~ '^[0-9]{1,18}$' then (newd->>'l53a')::bigint else 0 end;
  -- Ordens administrativas já aplicadas por saves_l53_admin, ou reset l51, não são ganho do navegador.
  if new_l53>old_l53 then admin_touch:=true; end if;
  if (newd->>'l51r') is not null and (newd->>'l51r') is distinct from (oldd->>'l51r') then admin_touch:=true; end if;
  if a is not null and b is not null and (a->>'pres')::integer=(b->>'pres')::integer+1 then
   update crims_economy.l236_permits p set consumed_at=clock_timestamp()
    where p.user_id=u and p.slot=new.slot and p.consumed_at is null
      and p.pres_from=(b->>'pres')::integer and p.pres_to=(a->>'pres')::integer
      and p.created_at>clock_timestamp()-interval '3 minutes';
   get diagnostics consumed=row_count;
   permit:=consumed>=1;
   nw:=crims_economy.l236_nw(oldd);
   -- Clientes anteriores a v236 ainda prestigiam no aparelho: +1 só com patrimônio real e recomeço.
   if not permit and nw is not null and nw>=1000000
      and (new.client_ver is null or new.client_ver !~ '^v[0-9]{1,8}$' or substring(new.client_ver from 2)::int<236) then
    legacy:=true;
   end if;
  end if;
 end if;
 reason:=crims_economy.l236_reason(b,a,fresh,elapsed,permit,legacy,admin_touch);
 if u<>new.user_id then reason:='WRONG_OWNER'; end if;
 if reason is not null then
  insert into crims_economy.l236_rejections(user_id,slot,reason,before_state,attempted_state,client_version)
  values(new.user_id,new.slot,reason,b,a,new.client_ver);
  insert into crims_economy.l231_rejections(user_id,slot,reason,before_state,attempted_state,client_version)
  values(new.user_id,new.slot,reason,b,a,new.client_ver);
  -- Recusa: a linha antiga permanece. O cliente v236 mostra o aviso do Lote 234.
  return null;
 end if;
 if a is not null then
  new.lv:=(a->>'lv')::integer;
  new.day:=(a->>'day')::integer;
  if jsonb_typeof(new.stats) is distinct from 'object' then new.stats:='{}'::jsonb; end if;
  new.stats:=jsonb_set(new.stats,'{pres}',to_jsonb((a->>'pres')::integer),true);
  insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
  values(new.user_id,new.slot,(a->>'pres')::integer,(a->>'lv')::integer,(a->>'xp')::numeric,
         (a->>'pres')::integer,(a->>'lv')::integer,clock_timestamp())
  on conflict(user_id,slot) do update set pres=excluded.pres,lv=excluded.lv,xp=excluded.xp,seen_at=excluded.seen_at;
 end if;
 return new;
end $$;

revoke execute on function crims_economy.l236_reason(jsonb,jsonb,boolean,interval,boolean,boolean,boolean),
 crims_economy.l236_gate() from public,anon,authenticated;

drop trigger if exists saves_l64_l236_progress on public.saves;
-- Depois de l53_admin/l61, para enxergar nível/prestígio já ajustados por ordem administrativa.
create trigger saves_l64_l236_progress before insert or update on public.saves
 for each row execute function crims_economy.l236_gate();

create or replace function public.rk_refresh(uid uuid)
returns void language plpgsql security definer set search_path='' as $$
declare p record; s record; o record; req double precision; cap double precision; hrs double precision;
 v_lv integer; v_pres integer; en boolean; prog crims_economy.l236_progress%rowtype;
begin
  select nick, hidden into p from public.profiles where user_id = uid;
  if not found or p.hidden then
    delete from public.ranking where user_id = uid; return;
  end if;
  select slot, lv, day, money, stats, data into s from public.saves where user_id = uid order by updated_at desc limit 1;
  select gp, gp_at into o from public.ranking where user_id = uid;
  req := greatest(0, coalesce(public.rk_num(s.stats->'gp', 1e9), 0));
  if o.gp_at is null or coalesce(o.gp, 0) <= 0 then cap := 50000;
  else hrs := greatest(1.0/60, extract(epoch from (now() - o.gp_at)) / 3600.0);
       cap := o.gp + (5000 + o.gp) * hrs; end if;
  req := least(req, cap);
  v_lv := coalesce(least(s.lv, 100000), 0);
  v_pres := coalesce(public.rk_num(s.stats->'pres', 1e6), 0)::integer;
  select enabled into en from crims_economy.l236_config where id=1;
  if coalesce(en,false) then
   select * into prog from crims_economy.l236_progress where user_id=uid and slot=s.slot;
   if found then
    v_lv := least(prog.lv, 100000);
    v_pres := prog.pres;
   else
    v_lv := coalesce(least(crims_economy.l236_int(s.data::jsonb->>'lv', s.lv), 100000), 0);
    v_pres := coalesce(crims_economy.l236_int(s.data::jsonb->>'pres', 0), 0);
   end if;
  end if;
  insert into public.ranking as r (user_id, nick, lv, day, nw, res, pw, pres, gp, gang, gp_at, updated_at)
  values (uid, p.nick,
          v_lv, coalesce(least(s.day, 10000000), 0),
          coalesce(case when s.stats ? 'nw' then public.rk_num(s.stats->'nw', 1e18) else greatest(-1e18, least(1e18, s.money)) end, 0),
          coalesce(public.rk_num(s.stats->'res', 1e15), 0),
          coalesce(public.rk_num(s.stats->'pw', 1e15), 0),
          v_pres,
          req, left(nullif(btrim(coalesce(s.stats->>'gn', '')), ''), 24), now(), now())
  on conflict (user_id) do update set nick = excluded.nick, lv = excluded.lv, day = excluded.day, nw = excluded.nw,
    res = excluded.res, pw = excluded.pw, pres = excluded.pres, gp = excluded.gp, gang = excluded.gang,
    gp_at = excluded.gp_at, updated_at = excluded.updated_at;
end $$;

revoke execute on function public.rk_refresh(uuid) from public,anon,authenticated;
