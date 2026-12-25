"""Assemble consolidated migration from v225 baseline and the v226 module."""
from pathlib import Path
root=Path(__file__).resolve().parent; old=root/'economia225.sql'
s=old.read_text()
# insert authorization operation in original table rather than later ALTER; gate compiled before modules.
s=s.replace("stats jsonb, client_ver text not null, primary key(tx,pid,user_id,slot)", "stats jsonb, client_ver text not null, op text not null default 'UPDATE' check(op in ('UPDATE','INSERT')), primary key(tx,pid,user_id,slot)")
s=s.replace("if tg_op<>'UPDATE' then raise exception 'L225: criação/exclusão de saves suspensa durante migração.' using errcode='42501'; end if;\n if new.user_id is distinct from old.user_id or new.slot is distinct from old.slot then", "if tg_op='DELETE' then raise exception 'L226: exclusão de saves suspensa durante migração.' using errcode='42501'; end if;\n if tg_op='UPDATE' and (new.user_id is distinct from old.user_id or new.slot is distinct from old.slot) then")
s=s.replace("if not found or new.data::jsonb is distinct from p.data", "if not found or p.op<>tg_op or new.data::jsonb is distinct from p.data")
modules=(root/'modulos226.sql').read_text().replace("alter table crims_economy.l225_permits add column op text not null default 'UPDATE' check(op in ('UPDATE','INSERT'));\n","")
s=s.replace('create function crims_economy.l225_status()',modules+'\ncreate function crims_economy.l225_status()',1)
s=s.replace("'activated_at',c->>'activated_at');","'activated_at',c->>'activated_at','game',crims_economy.l226_game_status(d,s.user_id,s.slot,r.day));")
s=s.replace("contract_id text; count_days int;", "contract_id text; report jsonb; detail_msg text; elapsed numeric; newlv int; count_days int;")
s=s.replace("'cdb_apply','cdb_redeem') or jsonb_typeof(args)", "'cdb_apply','cdb_redeem','crime','eat','heal','bail','cc_exchange','biz_up','bj_start','bj_hit','bj_stand','bj_double','achievement','story_claim','prestige','perk_pick','bank_loan','bank_repay','lottery_buy','factory_build','factory_start','factory_raw','warehouse_up','dist_buy','dist_sell') or jsonb_typeof(args)")
s=s.replace("if (p_action in ('sync','work','sleep') and args<>'{}'::jsonb)", """if (p_action in ('sync','work','sleep','heal','bail','bj_hit','bj_stand','bj_double','story_claim','bank_loan','bank_repay','factory_raw','warehouse_up') and args<>'{}'::jsonb)
 or (p_action in ('crime','eat','biz_up','achievement','perk_pick','lottery_buy','factory_build','factory_start') and (not args?'id' or args-'id'<>'{}'::jsonb))
 or (p_action in ('dist_buy','dist_sell') and (not args?'id' or not args?'quantity' or args-'id'-'quantity'<>'{}'::jsonb))
 or (p_action='cc_exchange' and (not args?'id' or not args?'lots' or args-'id'-'lots'<>'{}'::jsonb))
 or (p_action='prestige' and (not args?'confirm' or args-'confirm'<>'{}'::jsonb))
 or (p_action='bj_start' and (not args?'amount' or args-'amount'<>'{}'::jsonb))""")
s=s.replace("if args?'term' and", """if p_action in ('crime','achievement') and not coalesce(args->>'id'~'^[0-9]{1,2}$',false) then raise exception 'L226: identificador inválido.';end if;
 if p_action in ('dist_buy','dist_sell') and not coalesce(args->>'quantity'~'^(all|[1-9][0-9]{0,6})$',false) then raise exception 'L226: quantidade inválida.';end if;
 if p_action='lottery_buy' and not coalesce(args->>'id'~'^(random|[0-9]{1,4})$',false) then raise exception 'L226: número inválido.';end if;
 if p_action='cc_exchange' and not coalesce(args->>'lots'~'^(max|[1-9][0-9]{0,3}|10000)$',false) then raise exception 'L226: quantidade inválida.';end if;
 if p_action='prestige' and args->>'confirm' is distinct from 'PRESTIGIO' then raise exception 'L226: confirmação obrigatória.';end if;
 if args?'term' and""")
# Real elapsed time for jail/hospital. Never client time.
s=s.replace("d:=s.data::jsonb; initial:=crims_economy.l225_vector(d,r.day);act:=p_action;", """d:=s.data::jsonb; initial:=crims_economy.l225_vector(d,r.day);act:=p_action;
 elapsed:=greatest(0,extract(epoch from tm-coalesce(r.last_action,(select activated_at from crims_economy.l225_config where id),tm)));
 if d?'jail' then d:=jsonb_set(d,'{jail}',to_jsonb(greatest(0,crims_economy.l226_n(d->>'jail')-elapsed)));end if;
 if d?'hosp' then d:=jsonb_set(d,'{hosp}',to_jsonb(greatest(0,crims_economy.l226_n(d->>'hosp')-elapsed)));end if;""")
s=s.replace("r.day:=r.day+1;r.day_start:=r.day_start+interval '1200 seconds';\n  b:=", "r.day:=r.day+1;r.day_start:=r.day_start+interval '1200 seconds';\n  d:=crims_economy.l226_lottery_settle(d,u,sl,p_request,tm,r.day,r.day_start);\n  d:=crims_economy.l226_daily(d,u,sl,p_request,tm,r.day);\n  b:=")
s=s.replace("fi:=(b->>'fii')::numeric;g:=round(fi*.002);", "fi:=(b->>'fii')::numeric;g:=round(fi*.002);g:=g+round(g*.2*crims_economy.l226_perk(d,'fii'));")
s=s.replace("r.last_work:=tm;", "r.last_work:=tm;d:=crims_economy.l226_counter(d,'wk',1);d:=crims_economy.l226_xp(d,10);")
# Process tickets in the currently open day, not in a later backlog day.
s=s.replace("b:=crims_economy.l225_vector(d,r.day);\n cash:=", "if tm<r.day_start+interval '1200 seconds' then d:=crims_economy.l226_lottery_settle(d,u,sl,p_request,tm,r.day,tm);d:=crims_economy.l226_factory_settle(d,u,sl,tm);end if;\n b:=crims_economy.l225_vector(d,r.day);\n cash:=")
# Dispatch other actions after existing bank/work/sleep branches and before final commit.
s=s.replace("end if;\n d:=jsonb_set(d-'l224journal'", """elsif act<>'sync' then
  report:=crims_economy.l226_dispatch(d,u,sl,p_request,tm,r.day,act,args);
  d:=report->'data';err:=report->>'error';detail_msg:=report->>'message';
  if act='prestige' and err is null then r.opening_net:=crims_economy.l225_net(crims_economy.l225_vector(d,r.day));end if;
 end if;
 d:=jsonb_set(d-'l224journal'""",1)
s=s.replace("d:=jsonb_set(d,'{l214ver}','225'::jsonb,true);", "d:=jsonb_set(d,'{l214ver}','226'::jsonb,true);")
s=s.replace("a:=crims_economy.l225_vector(d,r.day);st:=s.stats;", """a:=crims_economy.l225_vector(d,r.day);newlv:=greatest(1,least(999999,crims_economy.l226_n(d->>'lv',s.lv)))::int;st:=coalesce(s.stats,'{}'::jsonb);
 if act='prestige' and err is null then st:=jsonb_build_object('nw',crims_economy.l225_net(a),'nwx',true,'pres',d->'pres','res',d->'res');end if;""")
s=s.replace("if crims_economy.safe_num(st->>'nw') is not null then", "if not (act='prestige' and err is null) and crims_economy.safe_num(st->>'nw') is not null then")
s=s.replace("end if;\n -- Verificação antes da escrita", """end if;
 if act in ('biz_up','prestige') or (act='story_claim' and err is null) then st:=jsonb_set(st,'{nwx}','true'::jsonb,true);end if;
 st:=jsonb_set(st,'{pres}',coalesce(d->'pres','0'::jsonb),true);
 st:=jsonb_set(st,'{res}',coalesce(d->'res','0'::jsonb),true);
 -- Verificação antes da escrita""")
s=s.replace("'message',coalesce(err,'Ação processada pelo servidor.'),'day',r.day", "'message',coalesce(err,detail_msg,'Ação processada pelo servidor.'),'lv_before',s.lv,'lv_after',newlv,'day',r.day")
s=s.replace("d,r.day,s.lv,(a->>'money')::double precision,st,'v225');","d,r.day,newlv,(a->>'money')::double precision,st,'v226','UPDATE');")
s=s.replace("set data=d::text,day=r.day,money=(a->>'money')::double precision,stats=st,client_ver='v225'", "set data=d::text,day=r.day,lv=newlv,money=(a->>'money')::double precision,stats=st,client_ver='v226'")
# Persist source-asset evidence for each action, even where no money changed.
s=s.replace("values(u,sl,p_request,tm,p_action,args,r.day,initial,a,result);","values(u,sl,p_request,tm,p_action,args,r.day,initial,a,result,jsonb_build_object('before',crims_economy.l226_evidence(s.data::jsonb),'after',crims_economy.l226_evidence(d)));")
# Remove incorrect comment about initial versions; wrapper names remain compatible.
s=s.replace("-- Lote 225: autoridade econômica do servidor. Instalação inativa.", "-- Lote 226: instalação consolidada inativa do modo rigoroso (v225 + módulos v226).")
s += (root/'novo226.sql').read_text()
(root/'economia226.sql').write_text(s)
