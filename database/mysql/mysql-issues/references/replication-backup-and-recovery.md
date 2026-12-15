# Replication, backups and recovery

## Contents

1. Replica lag
2. Replication stopped with an error
3. Read-after-write inconsistency
4. Replica drift (data differs)
5. Binlogs filling the disk
6. Failover, GTID and split brain
7. Backups that actually restore
8. Point-in-time recovery
9. Upgrades

Each issue: **Symptoms → Diagnose → Causes → Fix.** MySQL 8.0.22+ uses `REPLICA`/`SOURCE` names; 8.4 removes the old `SLAVE`/`MASTER` statements.

## 1. Replica lag

- **Symptoms:** stale reads; `Seconds_Behind_Source` growing; heartbeat lag alerts.
- **Diagnose:** `SHOW REPLICA STATUS\G`: compare `Retrieved_Gtid_Set` with `Executed_Gtid_Set` (or `Read_Source_Log_Pos` vs `Exec_Source_Log_Pos`). If the IO thread is behind, it's network or the source. If the SQL/applier is behind, check `performance_schema.replication_applier_status_by_worker` for what each worker is applying. `Seconds_Behind_Source` is unreliable (0 when the IO thread is stuck); measure with `pt-heartbeat`.
- **Causes:**
  - one huge transaction (a mass `UPDATE`/`DELETE`, `ALTER TABLE` applied on the replica after it finished on the source);
  - tables **without a primary key** under row-based replication: each row change makes the replica scan the table;
  - single-threaded or poorly parallel apply (`replica_parallel_workers` is 4 by default from 8.0.27; dependency tracking with `binlog_transaction_dependency_tracking = WRITESET` before 8.4, built in from 8.4);
  - replica on smaller hardware or with `innodb_flush_log_at_trx_commit = 1` and slow disks;
  - long queries on the replica competing for I/O.
- **Fix:** batch large writes with pauses; add primary keys to every table; raise parallel workers with `replica_preserve_commit_order = ON`; size replicas like the source; run DDL with online tools that throttle on lag (gh-ost, pt-osc `--max-lag`); take lagging replicas out of the read pool. On replicas that can be rebuilt, relaxing durability (`innodb_flush_log_at_trx_commit = 2`, `sync_binlog = 0`) speeds apply, at the cost of crash safety on that replica.

## 2. Replication stopped with an error

- **Symptoms:** `Replica_SQL_Running: No` with `Last_SQL_Error`, often error 1062 (duplicate key) or 1032 (row not found).
- **Causes:** writes made directly on the replica (not `super_read_only`); non-deterministic statements under statement-based logging; a skipped transaction earlier; restoring a replica from an inconsistent backup.
- **Fix:** find why the data differs before skipping anything. Skipping a GTID (inject an empty transaction) or `sql_replica_skip_counter` hides divergence and can compound it. Usually: rebuild the replica from a fresh backup or clone (`CLONE INSTANCE` on 8.0.17+), then prevent recurrence: `super_read_only = ON` on replicas, `binlog_format = ROW`, `gtid_mode = ON`, `enforce_gtid_consistency = ON`.

## 3. Read-after-write inconsistency

- **Symptoms:** a user saves, and the next page shows old data.
- **Fix:** read from the source for a short window after a write or for the rest of that request; route by consistency need; with GTIDs, wait on the replica for the write's GTID (`WAIT_FOR_EXECUTED_GTID_SET`) when strict reads matter; ProxySQL's GTID-aware routing does this automatically.

## 4. Replica drift (data differs)

- **Diagnose:** `pt-table-checksum` on the source (replicates checksums and compares on replicas); MySQL Shell's checks for Group Replication.
- **Fix:** `pt-table-sync` with care (ask first), or rebuild the replica.

## 5. Binlogs filling the disk

- **Symptoms:** disk usage climbing with binlog files; `SHOW BINARY LOGS` totals large.
- **Fix:** set retention: `binlog_expire_logs_seconds` (default 30 days in 8.0; `expire_logs_days` is removed in 8.4); on RDS use `CALL mysql.rds_set_configuration('binlog retention hours', N)`. Purge only what every replica and CDC consumer has read: `PURGE BINARY LOGS TO 'binlog.000123';` (ask first; check each replica's `Relay_Source_Log_File` and any Debezium or DMS position). Never delete binlog files with `rm`.

## 6. Failover, GTID and split brain

- **Problems:** manual failover scripts; app connected by IP to the old source; asynchronous replication losing the last transactions; two writable nodes after a network split.
- **Fix:** use GTIDs everywhere (`gtid_mode = ON`); use a proven HA layer (InnoDB Cluster/Group Replication with MySQL Router, Orchestrator, Percona XtraDB Cluster, or the managed host's Multi-AZ); keep replicas `super_read_only`; use semi-synchronous replication (`rpl_semi_sync_source_wait_point = AFTER_SYNC`) to reduce data loss; make the app reconnect and re-resolve DNS on failover; rehearse it.

## 7. Backups that actually restore

- **Problems to look for:** only `mysqldump` on a large database (restore takes hours or days); `mysqldump` without `--single-transaction` (locks or inconsistent dump); dump without `--routines --triggers --events`; no binlog retention for PITR; backups never restored; backups on the same host or account; MyISAM tables that `--single-transaction` can't make consistent.
- **Do:**
  - Physical, hot backups for big databases: Percona XtraBackup (version must match the server: PXB 8.0 for 8.0, PXB 8.4 for 8.4), MySQL Enterprise Backup, or the host's snapshots.
  - Logical backups for portability: MySQL Shell `util.dumpInstance()` / `util.loadDump()` (parallel, fast), or `mysqldump --single-transaction --routines --triggers --events --set-gtid-purged=AUTO`.
  - Keep binlogs long enough to roll forward from the oldest backup you would restore.
  - Store copies off-host, in another account, encrypted, with immutability.
  - Test restores on a schedule and time them; verify row counts and run `CHECK TABLE` on critical tables.

## 8. Point-in-time recovery

To undo a bad `DELETE`/`DROP` at a known time: restore the last backup before it into a **new** instance, find the event in the binlog (`mysqlbinlog --base64-output=DECODE-ROWS -vv --start-datetime=... binlog.000123 | less`), replay binlogs up to just before it (`--stop-position` or `--stop-datetime`, or `--exclude-gtids` for the bad transaction), check the data, then copy the lost rows back to production. Don't replay onto the live source.

## 9. Upgrades

- Run MySQL Shell's `util.checkForServerUpgrade()` before 5.7 → 8.0 and 8.0 → 8.4.
- Watch for: removed `SLAVE`/`MASTER` syntax (8.4), `mysql_native_password` disabled by default (8.4), changed defaults (`utf8mb4_0900_ai_ci`, `caching_sha2_password`), reserved words (`RANK`, `ROWS`, `GROUPS`...), removed query cache (8.0), optimizer changes that flip plans.
- Upgrade replicas first, then fail over; keep a downgrade path (logical dump) since in-place downgrades across major versions aren't supported.
- 8.0 reached end of life in April 2026; plan moves to 8.4 LTS.
