-- Lote 245 — fechamento integral da fronteira monetária. Nenhum saldo é reescrito na instalação.
-- O único caminho normal de alteração dos sete saldos é um permit privado, exato, de uma RPC autorizada.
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
-- This checks EVERY old/future RPC path inserting a financial receipt. Raising an error
-- rolls back ALL changes made by a legacy handler (wallet, inventory, entries, fees).
-- Existing receipts remain readable and are never reclassified in the historical ledger.
create function crims_economy.l245_receipt_guard() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if not crims_economy.l245_allowed(new.action) then raise exception 'CD3_L245_UNPROVEN: ação financeira não autorizada: %',new.action using errcode='42501';end if;
 return new;
end $$;
create trigger l245_receipt_guard before insert on crims_economy.l232_receipts for each row execute function crims_economy.l245_receipt_guard();
revoke all on function crims_economy.l245_allowed(text),crims_economy.l245_receipt_guard() from public,anon,authenticated;

-- Historic label stays partial unless the specific action is explicitly accepted today.
create or replace function crims_economy.l243_coverage(a text) returns text language sql immutable set search_path='' as $$
 select case when crims_economy.l245_allowed(a) then 'server_calculated' else 'bounded_client_input' end
$$;
-- Verified club strength formerly depended on local roster OVR. Use only actual
-- academy contracts purchased and still held in the PRIVATE server ledger.
create or replace function crims_economy.l241_club_strength(p_user uuid) returns integer language sql stable set search_path='' as $$
 select 60+4*least(5,count(*)::integer) from crims_economy.l238_youth y where y.user_id=p_user and y.epoch=crims_economy.l232_reset_at(p_user) and y.sold_at is null
$$;
