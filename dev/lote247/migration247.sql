CREATE OR REPLACE FUNCTION crims_economy.l231_gate()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); r text; md text; prior public.saves%rowtype; b jsonb; a jsonb; d jsonb; oldd jsonb; fresh boolean; authorized integer:=0; l232_on boolean:=false;
begin
 -- Database-owner/service operations without an end-user JWT remain administrative.
 -- Anonymous RPCs are revoked below; an authenticated SECURITY DEFINER does not bypass this gate.
 if u is null and coalesce(auth.role(),'') not in ('anon','authenticated') then return new; end if;
 select mode into md from crims_economy.l231_config where id=1;
 if u is null then if md='enforce' then return null;else return new;end if;end if;
 if tg_op='UPDATE' then prior:=old;
 else
   -- ON CONFLICT POST triggers BEFORE INSERT before UPDATE. Serialize on user/slot,
   -- and compare with the existing row, not the initial balance.
   perform pg_advisory_xact_lock(hashtextextended('l231:'||new.user_id::text||':'||new.slot::text,0));
   select * into prior from public.saves s where s.user_id=new.user_id and s.slot=new.slot for update;
 end if;
 fresh:=prior.user_id is null;
 if not fresh then
  b:=crims_economy.l231_vector(prior.data);
  -- Existing authorized admin reset produces a minimal server save without bank.
  -- Permit that specific historical seed, never an arbitrary malformed client save.
  if b is null and (prior.data::jsonb->>'l51r') is not null and prior.day=1 and prior.lv=1
   and exists(select 1 from public.adm_cmd c where c.alvo=prior.user_id and c.path='l51_reset' and c.v#>>'{}'=prior.data::jsonb->>'l51r') then
    b:=crims_economy.l231_vector((prior.data::jsonb||jsonb_build_object('bank',0))::text);
  end if;
 end if;
 -- admin_reset creates a server-issued reset command, then exactly this seed.
 -- Ordinary authenticated writes cannot create such a command (server admin RLS).
 if not fresh and public.is_adm() and new.day=1 and new.lv=1 and new.money=5000
  and (new.data::jsonb->>'l51r') is not null
  and (new.data::jsonb->>'money')::numeric=5000
  and not (new.data::jsonb ? 'bank')
  and (new.data::jsonb - array['l51r','day','money','l53a'])='{}'::jsonb
  and exists(select 1 from public.adm_cmd c where c.alvo=new.user_id and c.path='l51_reset' and c.por=u
    and c.v#>>'{}'=new.data::jsonb->>'l51r' and c.id>case when (prior.data::jsonb->>'l53a') ~ '^[0-9]{1,18}$' then (prior.data::jsonb->>'l53a')::bigint else 0 end)
 then return new; end if;
 a:=crims_economy.l231_vector(new.data);
 select enabled into l232_on from crims_economy.l232_config where id=1;
 if coalesce(l232_on,false) and md='enforce' and tg_op='UPDATE' and not fresh and u=new.user_id and a is not null then
  delete from crims_economy.l232_permits p where p.user_id=u and p.slot=new.slot and p.xid=txid_current()
    and p.revision=prior.updated_at and p.expected_data=new.data::jsonb;
  get diagnostics authorized=row_count;
  if authorized=1 then
   new.money:=(a->>'money')::double precision;
   return new;
  end if;
 end if;
 r:=crims_economy.l231_reason(b,a,fresh);
 -- Lote 247: gameplay local pode gravar o proprio save; sem comprovacao de origem.
 if not fresh and u=new.user_id and b is not null and a is not null
    and coalesce(new.client_ver,'') ~ '^v[0-9]{1,8}$'
    and substring(new.client_ver from 2)::int >= 247 then
   r:=null;
   if ((a->>'money')::numeric is distinct from (b->>'money')::numeric and
       ((a->>'money')::numeric > 90071992547409.91 or (a->>'money')::numeric <> trunc((a->>'money')::numeric,2)))
      or ((a->>'bank')::numeric is distinct from (b->>'bank')::numeric and
       ((a->>'bank')::numeric > 90071992547409.91 or (a->>'bank')::numeric <> trunc((a->>'bank')::numeric,2))) then
     r:='UNSAFE_BRL_PRECISION';
   end if;
 end if;
 -- Once new banking is active, ordinary saves can no longer rewrite a CDB contract or its principal.
 -- Historical funded positions are preserved; only authorized RPCs or the explicit admin reset can alter them.
 if coalesce(l232_on,false) and md='enforce' and not fresh and r is null then
  if (b->>'fii')::numeric is distinct from (a->>'fii')::numeric
   or coalesce(prior.data::jsonb->'cdb','[]'::jsonb) is distinct from coalesce(new.data::jsonb->'cdb','[]'::jsonb)
   then r:='SERVER_INSTRUMENT_REQUIRED';end if;
 end if;
 if u<>new.user_id and not (not fresh and new.data=prior.data and public.is_adm()) then r:='WRONG_OWNER'; end if;
 if r is not null then
  insert into crims_economy.l231_rejections(user_id,slot,reason,before_state,attempted_state,client_version)
  values(new.user_id,new.slot,r,b,a,new.client_ver);
  -- Returning NULL intentionally preserves old row AND commits the rejection record
  -- in an otherwise successful request. API must require returned revision.
  if md='enforce' then return null; end if;
 end if;
 if md='enforce' then
  d:=new.data::jsonb;
  -- Never let a client rewind/advance the server's applied-admin-command cursor.
  if not fresh then
   oldd:=prior.data::jsonb;
   if oldd ? 'l53a' then d:=jsonb_set(d,'{l53a}',oldd->'l53a',true);
   else d:=d-'l53a'; end if;
  else d:=d-'l53a'; end if;
  new.data:=d::text;
  new.money:=(a->>'money')::double precision;
 end if;
 return new;
end $function$

;
CREATE OR REPLACE FUNCTION crims_economy.l236_gate()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
 -- Progresso local regular pode avancar; registrar saltos para analise.
 if reason='UNVERIFIED_LEVEL' and u=new.user_id and coalesce(new.client_ver,'') ~ '^v[0-9]{1,8}$'
   and substring(new.client_ver from 2)::int >=247 then
   insert into crims_economy.l236_rejections(user_id,slot,reason,before_state,attempted_state,client_version)
   values(new.user_id,new.slot,'OBSERVED_LOCAL_LEVEL',b,a,new.client_ver);
   reason:=null;
 end if;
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
end $function$

;
