-- Liga o Lote 241. O corte de taxa vale a partir deste instante. Saldos já pagos não mudam.
update crims_economy.l241_config
 set enabled=true, activated_at=coalesce(activated_at, clock_timestamp()), changed_at=clock_timestamp()
 where id=1;
