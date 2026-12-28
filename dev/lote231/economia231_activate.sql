-- After v231 frontend deployment and tests, enable the tested gate.
-- Rollback switch (preserves all evidence and player data):
-- update crims_economy.l231_config set mode='observe', changed_at=clock_timestamp() where id=1;
update crims_economy.l231_config set mode='enforce',changed_at=clock_timestamp() where id=1;
