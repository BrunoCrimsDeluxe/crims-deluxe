-- Execute SOMENTE após aprovação da janela de manutenção e publicação do painel.
-- Migração executada como uma única transação pelo Supabase.
lock table public.saves in access exclusive mode;
do $$
begin
 if (select enabled from crims_economy.l225_config where id) then raise exception 'L225 já ativado.';end if;
end $$;
-- Baseline exata; não modifica public.saves nem transforma valores históricos em ganhos validados.
insert into crims_economy.l225_runtime(user_id,slot,day,day_start,opening_net,opening_vector)
select user_id,slot,day,now(),crims_economy.l225_net(v),v from (
 select s.user_id,s.slot,s.day,crims_economy.l225_vector(s.data::jsonb,s.day) v from public.saves s
) a;
-- Suspender mutações legadas que aplicam comandos administrativos/reset implicitamente.
alter table public.saves disable trigger saves_l51_guard;
alter table public.saves disable trigger saves_l53_admin;
revoke insert,update,delete,truncate on public.saves from anon,authenticated,public;
update crims_economy.l225_config set enabled=true,activated_at=now() where id;
