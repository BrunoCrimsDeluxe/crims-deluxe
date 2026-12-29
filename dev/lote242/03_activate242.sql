-- Liga o Lote 242. O gate de versão continua no arquivo 04.
update crims_economy.l242_config set enabled=true, changed_at=clock_timestamp() where id=1;
