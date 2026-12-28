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
revoke execute on function crims_economy.l231_gate() from public,anon,authenticated;
