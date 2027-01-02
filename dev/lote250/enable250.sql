-- Only after migration + approval; hourly triage and weekly verification.
-- No changes to any existing cron job.
begin;
select cron.schedule('crims-sentinel250','17 * * * *',$job$set statement_timeout='30s'; select sentinel250.tick();$job$);
commit;
