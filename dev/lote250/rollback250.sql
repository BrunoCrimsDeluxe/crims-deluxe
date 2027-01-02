-- "Voltar a versão 249": stop only the new job and preserve evidence/decisions.
-- No restoration of old player balances, no data deletion, no change to other cron jobs.
begin;
select cron.unschedule(jobid) from cron.job where jobname='crims-sentinel250';
revoke execute on function public.sentinel250_decide(bigint,text,text,text) from authenticated;
revoke select on public.sentinel250_alerts,public.sentinel250_runs,public.sentinel250_decisions from authenticated;
commit;
-- If the standalone page was published, revert only the Sentinel release commit on GitHub.
-- index.html L249 must remain byte-for-byte unchanged. Keep historical Sentinel rows for audit.
