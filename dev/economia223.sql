-- Lote 223: proteção transacional da versão/revisão e do padrão de duplicação.
-- Não altera nem deduz valores de saves existentes. Todas as funções auxiliares são puras.
create or replace function crims_economy.version_allowed(v text,marker text)
returns boolean language sql immutable security invoker set search_path='' as $$
 select case when v ~ '^v[0-9]{1,8}$' and marker ~ '^[0-9]{1,8}$'
             then substring(v from 2)::int>=223 and marker::int=substring(v from 2)::int
             else false end
$$;

create or replace function crims_economy.l223_flags(b jsonb,a jsonb)
returns text[] language plpgsql immutable security invoker set search_path='' as $$
declare f text[]:='{}'; ob numeric; nb numeric; onet numeric; nnet numeric; d numeric; c numeric;
begin
 if b is null or a is null then return f; end if;
 ob:=crims_economy.safe_num(b->>'bank'); nb:=crims_economy.safe_num(a->>'bank');
 onet:=crims_economy.safe_num(b->>'financial_net'); nnet:=crims_economy.safe_num(a->>'financial_net'); d:=nnet-onet;
 c:=crims_economy.safe_num(a->>'ccoin')-crims_economy.safe_num(b->>'ccoin');
 -- Conservador: assinatura do caso de 24/12. Depósito resgatando FII/CDB ou transferindo
 -- carteira -> banco não aumenta o total financeiro e NÃO pode ser bloqueado.
 if ob>=1000000000000 and nb between ob*1.98 and ob*2.02 and d>=ob*.5 then
   f:=array_append(f,'l223_bank_doubling');
 end if;
 if d>=1000000000000 or (d>=1000000 and d>=abs(coalesce(onet,0))*.5) then
   f:=array_append(f,'l223_financial_growth');
 end if;
 if c>1000 then f:=array_append(f,'l223_ccoin_credit'); end if;
 if c< -1000 then f:=array_append(f,'l223_ccoin_debit'); end if;
 return f;
end $$;

-- Pure input helpers only, no access to private audit tables. Needed by the invoker trigger.
revoke all on function crims_economy.l223_flags(jsonb,jsonb) from public;
grant execute on function crims_economy.l223_flags(jsonb,jsonb),
 crims_economy.safe_num(text),crims_economy.financial_state(text,jsonb,int,text) to authenticated,anon;

create or replace function crims_economy.guard_client()
returns trigger language plpgsql security invoker set search_path='' as $$
declare j jsonb; b jsonb; a jsonb; expected timestamptz;
begin
 if current_user not in ('authenticated','anon') then return new; end if;
 begin j:=new.data::jsonb; exception when others then
  raise exception 'CD3_UPDATE_REQUIRED: atualize o jogo.' using errcode='22023';
 end;
 if jsonb_typeof(j) is distinct from 'object'
    or not coalesce(crims_economy.version_allowed(new.client_ver,j->>'l214ver'),false)
    or not coalesce((j->>'last') ~ '^[0-9]{1,16}$',false)
    or (j->>'l215s') is distinct from (j->>'last') then
   raise exception 'CD3_UPDATE_REQUIRED: versão mínima 223 e save íntegro obrigatório.' using errcode='22023';
 end if;
 if tg_op='UPDATE' then
   begin expected:=(j->>'l223base')::timestamptz; exception when others then expected:=null; end;
   if expected is null or expected is distinct from old.updated_at then
     raise exception 'CD3_SAVE_CONFLICT: a cópia na nuvem mudou.' using errcode='40001';
   end if;
   b:=crims_economy.financial_state(old.data,old.stats,old.day,old.client_ver);
   a:=crims_economy.financial_state(new.data,new.stats,new.day,new.client_ver);
   if 'l223_bank_doubling'=any(crims_economy.l223_flags(b,a)) then
     raise log 'CD3_ECONOMY_REVIEW: possible bank duplication rejected';
     raise exception 'CD3_ECONOMY_REVIEW: possível duplicação bancária; save anterior preservado.' using errcode='22023';
   end if;
 end if;
 return new;
end $$;
revoke all on function crims_economy.guard_client() from public,anon,authenticated;

-- Preserve the append-only history. Existing records are not edited.
create or replace function crims_economy.record_save()
returns trigger language plpgsql security definer set search_path='' as $$
declare b jsonb; a jsonb; d numeric; c numeric; f text[]:='{}'; uid uuid; sl smallint; v text;
begin
  if tg_op<>'INSERT' then b:=crims_economy.financial_state(old.data,old.stats,old.day,old.client_ver); end if;
  if tg_op<>'DELETE' then a:=crims_economy.financial_state(new.data,new.stats,new.day,new.client_ver); uid:=new.user_id; sl:=new.slot; v:=new.client_ver;
  else uid:=old.user_id; sl:=old.slot; v:=old.client_ver; end if;
  if tg_op='UPDATE' and b is not distinct from a then return null; end if;
  d:=crims_economy.safe_num(a->>'financial_net')-crims_economy.safe_num(b->>'financial_net');
  c:=crims_economy.safe_num(a->>'ccoin')-crims_economy.safe_num(b->>'ccoin');
  if d>1000000 and d>abs(coalesce(crims_economy.safe_num(b->>'financial_net'),0))*9 then f:=array_append(f,'financial_jump'); end if;
  if abs(c)>1000 then f:=array_append(f,'ccoin_large_change'); end if;
  if coalesce(crims_economy.safe_num(a->>'bank'),0)>9007199254740991 or coalesce(crims_economy.safe_num(a->>'money'),0)>9007199254740991 then f:=array_append(f,'legacy_brl_precision'); end if;
  if a->>'malformed'='true' then f:=array_append(f,'invalid_snapshot'); end if;
  if coalesce(crims_economy.safe_num(a->>'money'),0)<0 or coalesce(crims_economy.safe_num(a->>'bank'),0)<0 or coalesce(crims_economy.safe_num(a->>'ccoin'),0)<0 then f:=array_append(f,'negative_balance'); end if;
  f:=f||crims_economy.l223_flags(b,a);
  insert into crims_economy.save_financial_history(user_id,slot,action,before_state,after_state,delta_brl,delta_ccoin,flags)
    values(uid,sl,lower(tg_op),b,a,d,c,f);
  return null;
end $$;
revoke all on function crims_economy.record_save() from public,anon,authenticated;
-- Reclassifies older entries at read time, without rewriting the history.
create or replace view crims_economy.review223 with (security_invoker=true) as
 select h.id,h.at,h.user_id,h.slot,h.action,h.delta_brl,h.delta_ccoin,h.flags,
        crims_economy.l223_flags(h.before_state,h.after_state) as additional_flags
 from crims_economy.save_financial_history h;
revoke all on crims_economy.review223 from public,anon,authenticated;

-- Trigger-only functions should not be advertised as callable RPCs. Triggers remain installed.
revoke execute on function public.saves_before_write(),public.saves_audit_anomaly(),
 public.saves_l53_admin(),public.saves_l51_guard(),public.saves_l61_guard()
 from public,anon,authenticated;

do $$
declare b jsonb:='{"bank":889928371164432900,"financial_net":891855719406980100,"ccoin":100}';
 a jsonb:='{"bank":1779858145903185400,"financial_net":2207583697233205500,"ccoin":100}';
 t jsonb:='{"bank":1779858145903185400,"financial_net":891855719406980100,"ccoin":100}';
begin
 if crims_economy.version_allowed('v222','222') or not crims_economy.version_allowed('v223','223') or crims_economy.version_allowed('v223','222') then raise exception 'L223 version regression'; end if;
 if not ('l223_bank_doubling'=any(crims_economy.l223_flags(b,a))) then raise exception 'L223 duplication regression'; end if;
 if 'l223_bank_doubling'=any(crims_economy.l223_flags(b,t)) then raise exception 'L223 transfer regression'; end if;
 if not ('l223_financial_growth'=any(crims_economy.l223_flags('{"bank":100,"financial_net":2000000}','{"bank":100,"financial_net":4000000}'))) then raise exception 'L223 audit regression'; end if;
end $$;
