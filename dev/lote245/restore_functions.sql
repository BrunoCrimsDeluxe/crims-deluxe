-- Emergency rollback only, never discard any newly created financial receipts or balances.
DROP TRIGGER IF EXISTS l245_receipt_guard ON crims_economy.l232_receipts;
CREATE OR REPLACE FUNCTION crims_economy.l231_reason(b jsonb, a jsonb, is_new boolean)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
declare k text; av numeric; bv numeric; neta numeric:=0; netb numeric:=0;
begin
 if a is null then return 'INVALID_ACCOUNT'; end if;
 if is_new then
  if (a->>'money')::numeric<=5010 and
    (a->>'bank')::numeric=0 and (a->>'fii')::numeric=0 and (a->>'cdb')::numeric=0 and
    (a->>'loan')::numeric=0 and (a->>'l214BankCarry')::numeric=0 and (a->>'ccu')::numeric=0 then return null; end if;
  return 'UNVERIFIED_INITIAL_BALANCE';
 end if;
 if b is null then return 'LEGACY_REVIEW_REQUIRED'; end if;
 if (a->>'ccu')::numeric>(b->>'ccu')::numeric then return 'UNVERIFIED_CCOIN'; end if;
 if (a->>'loan')::numeric>(b->>'loan')::numeric then return 'UNVERIFIED_LOAN'; end if;
 if (a->>'l214BankCarry')::numeric>(b->>'l214BankCarry')::numeric then return 'UNVERIFIED_INTEREST'; end if;
 foreach k in array array['money','bank','fii','cdb'] loop
  av:=(a->>k)::numeric; bv:=(b->>k)::numeric;
  -- Grandfather historical precision; any *changed* balance must be within the exact
  -- JS cent range and cannot create sub-cent money. A legacy balance is never rounded in place.
  if av<>bv and (av>90071992547409.91 or av<>trunc(av,2)) then return 'UNSAFE_BRL_PRECISION'; end if;
  neta:=neta+av; netb:=netb+bv;
 end loop;
 neta:=neta+(a->>'l214BankCarry')::numeric*0.01; netb:=netb+(b->>'l214BankCarry')::numeric*0.01;
 if neta>netb then return 'UNVERIFIED_BRL'; end if;
 -- A debt reduction requires an equal or larger asset debit; arbitrary debt forgiveness can only come from an authorized server operation.
 if (a->>'loan')::numeric < (b->>'loan')::numeric and netb-neta < (b->>'loan')::numeric-(a->>'loan')::numeric then return 'UNVERIFIED_DEBT_REDUCTION';end if;
 return null;
end $function$
;
CREATE OR REPLACE FUNCTION public.economy_transact(p_slot smallint, p_request uuid, p_revision timestamp with time zone, p_action text, p_amount numeric DEFAULT NULL::numeric, p_item text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if p_action='l244_ach' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l244\_pac\_%' escape '\' then result:=crims_economy.l244_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l243\_%' escape '\' then result:=crims_economy.l243_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l241\_%' escape '\' then result:=crims_economy.l241_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l240\_%' escape '\' then result:=crims_economy.l240_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l239\_%' escape '\' then result:=crims_economy.l239_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l238\_%' escape '\' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action like 'l233\_%' escape '\' then result:=crims_economy.l233_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action in ('cdb_open','cdb_close','cdb_claim','fii_open','fii_close','fii_claim','roulette','lot_buy','lot_claim','league_claim','stock_buy','stock_sell') then result:=crims_economy.l232_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 else raise exception 'CD3_L232_ACTION';end if;
 return result||jsonb_build_object('request',p_request,'coverage',crims_economy.l243_coverage(p_action));
end $function$
;
CREATE OR REPLACE FUNCTION crims_economy.l243_coverage(a text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 select case when a in ('l238_club_match','l238_pac_end','l240_league_prize','l240_cup_prize','l240_race_prize','l240_police','l240_sell','l240_office_day','l240_race_wage','l240_org_day','l238_ach','l238_tut','l238_guitar','l240_exam_pass','l240_office_new') then 'bounded_client_input' else 'server_calculated' end
$function$
;
CREATE OR REPLACE FUNCTION crims_economy.l241_club_strength(p_user uuid)
 RETURNS integer
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare v_data jsonb; v_sum numeric:=0; v_n int:=0; v_player jsonb; v_ovr numeric; v_best int:=40; v_players jsonb;
begin
 for v_data in select data::jsonb from public.saves where user_id=p_user loop
  v_sum:=0; v_n:=0;
  v_players:=v_data#>'{clubTeam,players}';
  if jsonb_typeof(v_players)='array' then
   for v_player in select value from jsonb_array_elements(v_players) loop
    v_ovr:=crims_economy.safe_num(v_player->>'ovr');
    if v_ovr is null then v_ovr:=50; end if;
    v_sum:=v_sum+least(80, greatest(40, v_ovr));
    v_n:=v_n+1;
   end loop;
  end if;
  if v_n>0 then v_best:=greatest(v_best, least(80, greatest(40, round(v_sum/v_n)::int))); end if;
 end loop;
 return v_best;
exception when others then
 return 40;
end $function$
;
