CREATE OR REPLACE FUNCTION crims_economy.l231_reason(b jsonb,a jsonb,is_new boolean) RETURNS text LANGUAGE plpgsql IMMUTABLE SET search_path='' AS $$ BEGIN
IF a IS NULL THEN RETURN 'INVALID_ACCOUNT'; END IF;
IF is_new THEN
 IF a = '{"money":5000,"bank":0,"fii":0,"cdb":0,"loan":0,"l214BankCarry":0,"ccu":0}'::jsonb THEN RETURN NULL; END IF;
 RETURN 'UNVERIFIED_INITIAL_BALANCE';
END IF;
IF b IS NULL THEN RETURN 'LEGACY_REVIEW_REQUIRED'; END IF;
IF a IS DISTINCT FROM b THEN RETURN 'SERVER_TRANSACTION_REQUIRED'; END IF;
RETURN NULL;
END $$;
CREATE OR REPLACE FUNCTION public.economy_transact(p_slot smallint, p_request uuid, p_revision timestamp with time zone, p_action text, p_amount numeric DEFAULT NULL::numeric, p_item text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'CD3_L232_LOGIN' using errcode='42501';end if;
 if not crims_economy.l245_allowed(p_action) then raise exception 'CD3_L245_UNPROVEN: ação financeira sem comprovação' using errcode='42501';end if;
 if p_action like 'l245\_%' escape '\' then result:=crims_economy.l245_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
 elsif p_action='l244_ach' then result:=crims_economy.l238_apply(p_slot,p_request,p_revision,p_action,p_amount,p_item);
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

