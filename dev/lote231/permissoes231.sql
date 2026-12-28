-- Targeted, verified changes only. No blanket revocation: preserve game RPC contracts.
-- Lot 227 function accepts browser-supplied tickets and prize: suspend its payment capability.
revoke execute on function public.l227_loteria(integer[],numeric) from public,anon,authenticated;
-- Internal trigger functions are not a callable game API.
revoke execute on function public.adm_cmd_na_hora(), public.fut_after_save(), public.rk_after_save(),
 public.saves_before_write(),public.saves_l51_guard(),public.saves_l53_admin(),public.saves_l61_guard(),
 public.saves_audit_anomaly() from public,anon,authenticated;
-- No production frontend DELETE of saves (new game uses revision-controlled upsert).
revoke delete,truncate,trigger,references on public.saves from authenticated;
revoke insert,update,delete,truncate,trigger,references on public.saves from anon;
revoke truncate,trigger,references on public.adm,public.adm_cmd from anon,authenticated;
