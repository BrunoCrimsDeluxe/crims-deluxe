-- Lote 242: legitimate server-side administrative adjustments. No gameplay caps.
-- Financial representation and authentication invariants remain unchanged.
create table if not exists crims_economy.l242_admin_receipts (
  cmd_id bigint not null, slot smallint not null, actor uuid not null, target uuid not null,
  path text not null, op text not null, requested jsonb,
  before_value jsonb, after_value jsonb, before_fin jsonb, after_fin jsonb,
  before_revision timestamptz, after_revision timestamptz not null,
  created_at timestamptz not null default clock_timestamp(),
  prior_unconfirmed integer not null default 0,
  primary key(cmd_id,slot)
);
alter table crims_economy.l242_admin_receipts enable row level security;
revoke all on crims_economy.l242_admin_receipts from public,anon,authenticated;
create table if not exists crims_economy.l242_admin_requests (
  request uuid primary key, actor uuid not null, target uuid not null,
  op text not null, path text not null, value jsonb, cmd_id bigint not null,
  at timestamptz not null default clock_timestamp()
);
alter table crims_economy.l242_admin_requests enable row level security;
revoke all on crims_economy.l242_admin_requests from public,anon,authenticated;

create or replace function crims_economy.l242_set(d jsonb, keys text[], val jsonb)
returns jsonb language plpgsql immutable set search_path='' as $$
declare k text:=keys[1]; n int:=cardinality(keys); child jsonb;
begin
 if n is null or n<1 then return val;end if;
 if jsonb_typeof(d)='array' then
   if k!~'^[0-9]{1,8}$' or k::int>=jsonb_array_length(d) then raise exception 'CD3_ADMIN_PATH: indice inexistente';end if;
 elsif jsonb_typeof(d) is distinct from 'object' then raise exception 'CD3_ADMIN_PATH: campo pai não é objeto';end if;
 if n=1 then return jsonb_set(d,array[k],coalesce(val,'null'::jsonb),true);end if;
 child:=d#>array[k];
 if child is null or child='null'::jsonb then child:='{}'::jsonb;end if;
 return jsonb_set(d,array[k],crims_economy.l242_set(child,keys[2:n],val),true);
end $$;
revoke all on function crims_economy.l242_set(jsonb,text[],jsonb) from public,anon,authenticated;

create or replace function crims_economy.l242_edit(d jsonb,p_path text,p_op text,p_value jsonb)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a jsonb; b jsonb; path_arr text[]:=string_to_array(p_path,'.'); n numeric; base numeric; x numeric; k text; v jsonb; coins jsonb; ccu text;
begin
 if jsonb_typeof(d) is distinct from 'object' or p_op not in ('add','set') or p_path is null
   or p_path!~'^[A-Za-z0-9_]+(\.[A-Za-z0-9_]+){0,5}$' or p_path~*'(__proto__|prototype|constructor)'
   or path_arr[1]=any(array['l51_reset','l51r','l53a','l214ver','l215s','l223base','l224journal','l224local','last','l59u'])
   or p_path='l82.ccu' then raise exception 'CD3_ADMIN_PATH: campo interno protegido ou caminho inválido';end if;
 if p_value is null then p_value:='null'::jsonb;end if;
 -- Historical reset seed has no bank/progress fields. Fill only required defaults.
 d:=jsonb_build_object('bank',0,'lv',1,'day',1,'pres',0,'xp',0)||d;
 b:=crims_economy.l231_vector(d::text);
 if p_path='l82.cc' then
   n:=crims_economy.safe_num(p_value#>>'{}');
   if n is null or n<>round(n,12) then raise exception 'CD3_ADMIN_PRECISION: CCoin tem até 12 casas decimais';end if;
   coins:=d->'l82'; if jsonb_typeof(coins) is distinct from 'object' then coins:='{}'::jsonb;end if;
   ccu:=coins->>'ccu';
   base:=case when ccu~'^[0-9]{1,160}$' then ccu::numeric*0.000000000001 else coalesce(crims_economy.safe_num(coins->>'cc'),0) end;
   x:=case when p_op='add' then base+n else n end;
   if x<0 or x<>round(x,12) or x>=1e148::numeric then raise exception 'CD3_ADMIN_PRECISION: saldo CCoin não representável';end if;
   coins:=coins||jsonb_build_object('cc',x,'ccu',trunc(x*1000000000000)::text);
   d:=jsonb_set(d,'{l82}',coins,true);
 elsif p_path in ('money','bank','loan','fii.principal','fii.earned') or p_op='add' then
   n:=crims_economy.safe_num(p_value#>>'{}');
   if n is null then raise exception 'CD3_ADMIN_VALUE: número inválido';end if;
   base:=coalesce(crims_economy.safe_num(d#>>path_arr),0);
   x:=case when p_op='add' then base+n else n end;
   if p_path in ('money','bank','loan','fii.principal','fii.earned') then
     if x<0 or x>90071992547409.91 or x<>round(x,2) or round(x::double precision::numeric,2)<>x then
       raise exception 'CD3_ADMIN_PRECISION: valor em reais fora da precisão segura do jogo';
     end if;
   elsif abs(x)>1e100::numeric then raise exception 'CD3_ADMIN_PRECISION: número fora da representação do jogo';end if;
   d:=crims_economy.l242_set(d,path_arr,to_jsonb(x));
 else
   d:=crims_economy.l242_set(d,path_arr,p_value);
   if p_path='l82' then
     coins:=d->'l82';
     if jsonb_typeof(coins) is distinct from 'object' then raise exception 'CD3_ADMIN_VALUE: l82 deve ser objeto';end if;
     n:=coalesce(crims_economy.safe_num(coins->>'cc'),0);
     if n<0 or n<>round(n,12) or n>=1e148::numeric then raise exception 'CD3_ADMIN_PRECISION: CCoin inválido';end if;
     d:=jsonb_set(d,'{l82}',coins||jsonb_build_object('cc',n,'ccu',trunc(n*1000000000000)::text),true);
   end if;
 end if;
 a:=crims_economy.l231_vector(d::text);
 if a is null then raise exception 'CD3_ADMIN_VALUE: resultado financeiro inválido';end if;
 foreach k in array array['money','bank','loan','fii','cdb'] loop
   x:=(a->>k)::numeric;
   if (b is null or (b->>k)::numeric is distinct from x) and
      (x>90071992547409.91 or x<>round(x,2) or round(x::double precision::numeric,2)<>x) then
       raise exception 'CD3_ADMIN_PRECISION: saldo resultante incompatível (%)',k;
   end if;
 end loop;
 if crims_economy.l236_state(d) is null then raise exception 'CD3_ADMIN_VALUE: progresso inválido';end if;
 return d;
end $$;
revoke all on function crims_economy.l242_edit(jsonb,text,text,jsonb) from public,anon,authenticated;

-- Existing REST commands remain compatible; the trigger authenticates the issuer,
-- locks the target, applies exactly once and raises on failure instead of silently swallowing it.
create or replace function public.adm_cmd_na_hora()
returns trigger language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid(); v_role text:=coalesce(auth.role(),'');
 v_sub text:=current_setting('request.jwt.claim.sub',true);
 v_jrole text:=current_setting('request.jwt.claim.role',true);
 v_claims text:=current_setting('request.jwt.claims',true);
 s public.saves%rowtype; out_save public.saves%rowtype;
 v_d jsonb; v_old jsonb; v_stats jsonb; v_b jsonb; v_a jsonb; v_state jsonb; v_cursor bigint;
 v_before jsonb; v_after jsonb; v_pending integer; v_count integer:=0; v_delta numeric;
 v_reset text; v_last bigint;
begin
 if new.path='l51_reset' then return null;end if;
 if not exists(select 1 from public.adm where user_id=new.por)
 or (v_user is not null and (v_user<>new.por or not public.is_adm()))
 or (v_user is null and v_role in ('anon','authenticated')) then raise exception 'CD3_ADMIN_FORBIDDEN' using errcode='42501';end if;
 if not exists(select 1 from auth.users where id=new.alvo and deleted_at is null) then raise exception 'CD3_ADMIN_TARGET';end if;
 perform pg_advisory_xact_lock(hashtextextended('l242-admin:'||new.alvo::text,0));
 perform crims_economy.l237_as_server();
 -- A registered player without any save can receive an initial, server-issued save.
 if not exists(select 1 from public.saves where user_id=new.alvo) then
  select c.v#>>'{}' into v_reset from public.adm_cmd c where c.alvo=new.alvo and c.path='l51_reset' order by c.id desc limit 1;
  select coalesce(max(id),0) into v_last from public.adm_cmd where alvo=new.alvo and id<new.id;
  v_old:=jsonb_build_object('money',5000,'bank',0,'loan',0,'day',1,'lv',1,'pres',0,'xp',0,'l53a',new.id);
  if v_reset is not null then v_old:=v_old||jsonb_build_object('l51r',v_reset);end if;
  v_d:=crims_economy.l242_edit(v_old,new.path,new.op,new.v)||jsonb_build_object('l53a',new.id);
  v_state:=crims_economy.l236_state(v_d);
  v_stats:=jsonb_build_object('nw',coalesce(crims_economy.l236_nw(v_d),(v_d->>'money')::numeric),'pres',(v_state->>'pres')::integer,'res',coalesce(crims_economy.safe_num(v_d->>'res'),0));
  insert into public.saves(user_id,slot,data,day,lv,money,client_ver,stats)
   values(new.alvo,1,v_d::text,(v_state->>'day')::integer,(v_state->>'lv')::integer,(v_d->>'money')::double precision,'v242',v_stats) returning * into out_save;
  insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
   values(new.alvo,1,(v_state->>'pres')::integer,(v_state->>'lv')::integer,(v_state->>'xp')::numeric,(v_state->>'pres')::integer,(v_state->>'lv')::integer,clock_timestamp())
   on conflict(user_id,slot) do update set pres=excluded.pres,lv=excluded.lv,xp=excluded.xp,grandfather_pres=excluded.grandfather_pres,grandfather_lv=excluded.grandfather_lv,seen_at=excluded.seen_at;
  insert into crims_economy.l242_admin_receipts(cmd_id,slot,actor,target,path,op,requested,before_value,after_value,before_fin,after_fin,before_revision,after_revision)
   values(new.id,1,new.por,new.alvo,new.path,new.op,new.v,v_old#>string_to_array(new.path,'.'),v_d#>string_to_array(new.path,'.'),crims_economy.l231_vector(v_old::text),crims_economy.l231_vector(v_d::text),null,out_save.updated_at);
  perform public.rk_refresh(new.alvo);
  v_count:=1;
 else
  for s in select * from public.saves where user_id=new.alvo order by slot for update loop
   v_old:=s.data::jsonb;
   v_cursor:=coalesce(case when (v_old->>'l53a')~'^[0-9]{1,18}$' then (v_old->>'l53a')::bigint end,0);
   if new.id<=v_cursor then raise exception 'CD3_ADMIN_CONFLICT: ordem fora de sequência; tente novamente';end if;
   select count(*) into v_pending from public.adm_cmd c where c.alvo=new.alvo and c.path<>'l51_reset' and c.id>greatest(v_cursor,coalesce((select max(id) from public.adm_cmd where alvo=new.alvo and path='l51_reset'),0)) and c.id<new.id;
   v_d:=crims_economy.l242_edit(v_old,new.path,new.op,new.v);
   v_d:=(v_d-'l224journal'-'l224local')||jsonb_build_object('l53a',new.id);
   v_b:=crims_economy.l231_vector((jsonb_build_object('bank',0)||v_old)::text);
   v_a:=crims_economy.l231_vector(v_d::text);
   v_state:=crims_economy.l236_state(v_d);
   v_stats:=case when jsonb_typeof(s.stats)='object' then s.stats else '{}'::jsonb end;
   v_delta:=coalesce(crims_economy.l236_nw(v_d),0)-coalesce(crims_economy.l236_nw(v_old),0);
   v_stats:=v_stats||jsonb_build_object('nw',case when v_stats?'nw' then coalesce(crims_economy.safe_num(v_stats->>'nw'),0)+v_delta else coalesce(crims_economy.l236_nw(v_d),(v_d->>'money')::numeric) end,'pres',(v_state->>'pres')::integer,'res',coalesce(crims_economy.safe_num(v_d->>'res'),crims_economy.safe_num(v_stats->>'res'),0));
   -- Update progression before the ranking trigger reads it. Preserve baseline unless the admin edited progression.
   if new.path in ('lv','xp','pres','day') then
    insert into crims_economy.l236_progress(user_id,slot,pres,lv,xp,grandfather_pres,grandfather_lv,seen_at)
     values(new.alvo,s.slot,(v_state->>'pres')::integer,(v_state->>'lv')::integer,(v_state->>'xp')::numeric,(v_state->>'pres')::integer,(v_state->>'lv')::integer,clock_timestamp())
     on conflict(user_id,slot) do update set pres=excluded.pres,lv=excluded.lv,xp=excluded.xp,grandfather_pres=excluded.grandfather_pres,grandfather_lv=excluded.grandfather_lv,seen_at=excluded.seen_at;
   end if;
   update public.saves set data=v_d::text,money=(v_d->>'money')::double precision,lv=(v_state->>'lv')::integer,day=(v_state->>'day')::integer,stats=v_stats where user_id=new.alvo and slot=s.slot returning * into out_save;
   if not found or out_save.data::jsonb->>'l53a' is distinct from new.id::text or out_save.data::jsonb is distinct from v_d then raise exception 'CD3_ADMIN_NOT_APPLIED: alteração não confirmada';end if;
   v_before:=v_old#>string_to_array(new.path,'.');v_after:=v_d#>string_to_array(new.path,'.');
   if new.path='l82.cc' then v_before:=to_jsonb((v_b->>'ccu')::numeric*0.000000000001);v_after:=to_jsonb((v_a->>'ccu')::numeric*0.000000000001);end if;
   insert into crims_economy.l242_admin_receipts(cmd_id,slot,actor,target,path,op,requested,before_value,after_value,before_fin,after_fin,before_revision,after_revision,prior_unconfirmed)
    values(new.id,s.slot,new.por,new.alvo,new.path,new.op,new.v,v_before,v_after,v_b,v_a,s.updated_at,out_save.updated_at,v_pending);
   -- Label only this exact server-written batch. Receipt is the independent authorization evidence.
   update crims_economy.ledger224_entries e set kind='adjustment',source='admin_verified_l242'
    where e.batch_id in (select b.id from crims_economy.ledger224_batches b where b.user_id=new.alvo and b.slot=s.slot and b.revision=out_save.updated_at and b.previous_revision=s.updated_at);
   update crims_economy.ledger224_batches b set flags=array_append(b.flags,'admin_verified_l242')
    where b.user_id=new.alvo and b.slot=s.slot and b.revision=out_save.updated_at and b.previous_revision=s.updated_at;
   v_count:=v_count+1;
  end loop;
 end if;
 if v_count=0 then raise exception 'CD3_ADMIN_NOT_APPLIED';end if;
 update public.adm_cmd set srv_at=clock_timestamp(),aplicado_at=clock_timestamp() where id=new.id;
 perform set_config('request.jwt.claim.sub',coalesce(v_sub,''),true);
 perform set_config('request.jwt.claim.role',coalesce(v_jrole,''),true);
 perform set_config('request.jwt.claims',coalesce(v_claims,''),true);
 return null;
end $$;
revoke all on function public.adm_cmd_na_hora() from public,anon,authenticated;

create or replace function public.admin_apply_change(p_target uuid,p_op text,p_path text,p_value jsonb,p_request uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=auth.uid(); v_cmd bigint; v_existing crims_economy.l242_admin_requests%rowtype;
begin
 if v_actor is null or not public.is_adm() then raise exception 'CD3_ADMIN_FORBIDDEN' using errcode='42501';end if;
 if p_request is null or p_target is null or p_path='l51_reset' or p_op not in ('add','set') then raise exception 'CD3_ADMIN_REQUEST';end if;
 perform pg_advisory_xact_lock(hashtextextended('l242-request:'||p_request::text,0));
 select * into v_existing from crims_economy.l242_admin_requests where request=p_request;
 if found then
  if (v_existing.actor,v_existing.target,v_existing.op,v_existing.path,v_existing.value) is distinct from (v_actor,p_target,p_op,p_path,p_value) then raise exception 'CD3_ADMIN_REQUEST: idempotency conflict';end if;
  v_cmd:=v_existing.cmd_id;
 else
  perform pg_advisory_xact_lock(hashtextextended('l242-admin:'||p_target::text,0));
  insert into public.adm_cmd(alvo,op,path,v,por) values(p_target,p_op,p_path,p_value,v_actor) returning id into v_cmd;
  insert into crims_economy.l242_admin_requests(request,actor,target,op,path,value,cmd_id) values(p_request,v_actor,p_target,p_op,p_path,p_value,v_cmd);
 end if;
 return jsonb_build_object('ok',true,'cmd_id',v_cmd,'receipts',coalesce((select jsonb_agg(jsonb_build_object('slot',r.slot,'before',r.before_value#>>'{}','after',r.after_value#>>'{}','revision',r.after_revision,'prior_unconfirmed',r.prior_unconfirmed) order by r.slot) from crims_economy.l242_admin_receipts r where r.cmd_id=v_cmd),'[]'::jsonb));
end $$;
revoke all on function public.admin_apply_change(uuid,text,text,jsonb,uuid) from public,anon,authenticated;
grant execute on function public.admin_apply_change(uuid,text,text,jsonb,uuid) to authenticated;

create or replace function public.admin_accounts_list()
returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.is_adm() then raise exception 'CD3_ADMIN_FORBIDDEN' using errcode='42501';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('user_id',u.id,'nick',coalesce(p.nick,'Jogador '||left(u.id::text,6)),'slot',s.slot,'day',coalesce(s.day,1),'lv',coalesce(s.lv,1),'money',coalesce(s.money,5000),'updated_at',s.updated_at,'client_ver',s.client_ver,'stats',s.stats,'has_save',s.user_id is not null) order by coalesce(s.updated_at,u.created_at) desc) from auth.users u left join public.profiles p on p.user_id=u.id left join lateral (select z.* from public.saves z where z.user_id=u.id order by updated_at desc limit 1) s on true where u.deleted_at is null),'[]'::jsonb);
end $$;
revoke all on function public.admin_accounts_list() from public,anon,authenticated;
grant execute on function public.admin_accounts_list() to authenticated;
