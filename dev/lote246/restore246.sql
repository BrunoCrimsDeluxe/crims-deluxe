create or replace function crims_economy.l245_allowed(a text) returns boolean language sql immutable set search_path='' as $$
 select coalesce(a in (
 'cdb_open','cdb_close','cdb_claim','fii_open','fii_close','fii_claim','roulette','lot_buy','lot_claim','league_claim','stock_buy','stock_sell',
 'l233_biz_buy','l233_factory_buy','l233_biz_claim','l233_factory_start','l233_factory_collect','l233_factory_sell','l233_job_start','l233_job_claim','l233_dart_start','l233_dart_throw',
 'l238_crime','l238_youth_scout','l238_youth_buy','l238_youth_sell','l238_luxury','l238_restart','l244_ach',
 'l239_imv_buy','l239_imv_claim','l239_imv_sell','l239_imv_fix','l239_imv_refresh',
 'l240_loan_offer','l240_loan_accept','l240_loan_fund','l240_loan_decline','l240_loan_cancel','l240_entry_refund','l240_inbox','l240_loan_pay','l240_assoc',
 'l240_bank_new','l240_bank_ag','l240_bank_put','l240_bank_take','l240_bank_yield','l240_entry_stale','l240_league_close','l240_imv_fixall',
 'l241_story','l241_prestige',
 'l243_bank_deposit','l243_bank_withdraw','l243_bank_loan','l243_bank_repay','l243_bank_interest','l243_bj_start','l243_bj_hit','l243_bj_stand','l243_bj_double','l243_day_trade',
 'l244_pac_start','l244_pac_recycle','l244_pac_end','l244_pac_abort','l244_pac_legacy_refund',
 'l245_match','l245_tour_enter','l245_tour_play','l245_tour_close','l245_patrol_start','l245_patrol_decide','l245_service','l245_tut','l245_stage_start','l245_stage_claim',
 'l245_exam_start','l245_exam_answer','l245_office_new','l245_office_day'
 ),false)
$$;
create or replace function crims_economy.l243_coverage(a text) returns text language sql immutable set search_path='' as $$
 select case when crims_economy.l245_allowed(a) then 'server_calculated' else 'bounded_client_input' end
$$;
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


revoke execute on function public.economy_hybrid_status(smallint) from authenticated;
