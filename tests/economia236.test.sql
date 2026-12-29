-- Synthetic checks of pure L236 helpers. Run after 01_prepare236.sql. Always ROLLBACK.
begin;
do $$
declare d jsonb; nw numeric; r text;
begin
 if has_function_privilege('anon','public.l236_prestige(smallint,uuid,timestamptz)','execute') then raise exception 'anon prestige'; end if;
 if has_function_privilege('authenticated','crims_economy.l236_apply_prestige(smallint,uuid,timestamptz)','execute') then raise exception 'internal prestige exposed'; end if;
 if (select prosecdef from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname='l236_prestige') is not true then raise exception 'definer'; end if;
 d:='{"money":2000,"bank":0,"loan":0,"lv":1,"xp":0,"pres":0,"day":1,"biz":{"bar":0},"w":[],"v":[],"stk":{},"cdb":[],"fii":{"principal":0},"oc":[],"raw":100}'::jsonb;
 nw:=crims_economy.l236_nw(d);
 if nw is null or nw>=1000000 then raise exception 'starter nw %',nw; end if;
 d:=jsonb_set(d,'{money}','1000000');
 if crims_economy.l236_nw(d)<1000000 then raise exception 'million nw'; end if;
 r:=crims_economy.l236_reason(
  crims_economy.l236_state('{"pres":2,"lv":10,"xp":20,"day":8}'::jsonb),
  crims_economy.l236_state('{"pres":3,"lv":1,"xp":0,"day":1}'::jsonb),
  false, interval '1 minute', true, false, false);
 if r is not null then raise exception 'permit prestige rejected %',r; end if;
 r:=crims_economy.l236_reason(
  crims_economy.l236_state('{"pres":2,"lv":10,"xp":20,"day":8}'::jsonb),
  crims_economy.l236_state('{"pres":9,"lv":1,"xp":0,"day":1}'::jsonb),
  false, interval '1 minute', true, false, false);
 if r is distinct from 'UNVERIFIED_PRESTIGE' then raise exception 'jump accepted %',r; end if;
 r:=crims_economy.l236_reason(
  crims_economy.l236_state('{"pres":2,"lv":10,"xp":20,"day":8}'::jsonb),
  crims_economy.l236_state('{"pres":2,"lv":1000,"xp":0,"day":8}'::jsonb),
  false, interval '1 hour', false, false, false);
 if r is distinct from 'UNVERIFIED_LEVEL' then raise exception 'level jump accepted %',r; end if;
 r:=crims_economy.l236_reason(
  crims_economy.l236_state('{"pres":999,"lv":1000,"xp":10,"day":20}'::jsonb),
  crims_economy.l236_state('{"pres":999,"lv":1000,"xp":10,"day":21}'::jsonb),
  false, interval '1 hour', false, false, false);
 if r is not null then raise exception 'grandfather keep rejected %',r; end if;
end $$;
rollback;
