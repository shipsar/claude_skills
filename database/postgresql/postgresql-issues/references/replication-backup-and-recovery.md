# Replication, backups and recovery

## Contents

1. Replica lag
2. Read-after-write inconsistency
3. Queries cancelled on replicas
4. Replication slots filling the disk
5. WAL growth and checkpoints
6. Logical replication problems
7. Failover and split brain
8. Backups that actually restore
9. Point-in-time recovery
10. Major version upgrades

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. Replica lag

- **Symptoms:** stale data on read replicas; growing `replay_lag`; monitoring alerts.
- **Diagnose:** on the primary, `pg_stat_replication` (`write_lag`, `flush_lag`, `replay_lag`, byte difference via `pg_wal_lsn_diff`). On the replica:
  ```sql
  SELECT now() - pg_last_xact_replay_timestamp() AS replay_delay,
         pg_is_in_recovery(),
         pg_wal_lsn_diff(pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn()) AS bytes_received_not_replayed;
  ```
  (Replay delay looks large on an idle primary because nothing new was committed; compare with byte lag.) Large `write_lag`/`flush_lag` points at the network or replica disk; large replay with small receive lag points at replay being blocked or slow.
- **Causes:** bulk writes or large migrations generating WAL faster than the replica replays (replay is single-process); replica on smaller hardware or slower disk; long queries on the replica pausing replay (`max_standby_streaming_delay`); network bandwidth.
- **Fix:** batch large writes and backfills with pauses; size replicas like the primary; separate analytics replicas with longer delay settings from replicas that serve the application; monitor lag and take lagging replicas out of the read pool automatically.

## 2. Read-after-write inconsistency

- **Symptoms:** user saves, the next page shows old data; "created" item not found right after creation.
- **Causes:** reads routed to a replica right after a write on the primary.
- **Fix:** read your own writes from the primary for a short window after a write (sticky session or a flag in the request); route by consistency need, not by verb; for strict cases use synchronous replication with `synchronous_commit = remote_apply` for those transactions only (adds latency).

## 3. Queries cancelled on replicas

- **Symptoms:** `ERROR: canceling statement due to conflict with recovery` on a replica.
- **Causes:** replay needs to remove rows or take locks that a running replica query still uses.
- **Fix:** choose per replica: `hot_standby_feedback = on` (fewer cancellations, but replica queries hold back VACUUM on the primary and cause bloat), or raise `max_standby_streaming_delay` (more lag tolerated), or move long reports to a dedicated replica or warehouse. Retry the cancelled query in the application.

## 4. Replication slots filling the disk

- **Symptoms:** `pg_wal` grows without bound; disk-full alerts; eventually the primary stops.
- **Diagnose:** slots query in `diagnostics-and-monitoring.md`; look for `active = false` or a consumer (CDC tool like Debezium, a decommissioned replica, a logical subscriber) that stopped.
- **Fix:** restart or fix the consumer; if it's gone for good, drop the slot after confirming with its owner (`SELECT pg_drop_replication_slot('name');`), since the consumer must then resync. Set `max_slot_wal_keep_size` (13+) so a dead slot is invalidated instead of filling the disk. Alert on retained WAL per slot.

## 5. WAL growth and checkpoints

- **Symptoms:** WAL volume high; I/O spikes every few minutes; many "checkpoints are occurring too frequently" log lines.
- **Diagnose:** checkpoint counters (`pg_stat_checkpointer` on 17+, `pg_stat_bgwriter` earlier); `log_checkpoints = on`; `pg_stat_wal` (14+) for WAL bytes and full-page images.
- **Causes:** `max_wal_size` too small for the write rate (forced checkpoints, each followed by full-page writes); failing `archive_command` keeps WAL around; slots; huge updates rewriting whole tables.
- **Fix:** raise `max_wal_size` so most checkpoints are timed (`checkpoint_timeout` 10–15 min, `checkpoint_completion_target = 0.9`); consider `wal_compression` (lz4/zstd on 15+); fix archiving failures (`pg_stat_archiver.failed_count`, `last_failed_wal`); batch big updates.

## 6. Logical replication problems

- **Symptoms:** subscriber stops applying; errors about missing replica identity; conflicts on the subscriber.
- **Causes:** tables without a primary key or `REPLICA IDENTITY` (updates and deletes can't be published); DDL is not replicated, so schema drifts; a unique violation on the subscriber stops the apply worker; sequence values are not replicated, so a promoted subscriber hands out ids that already exist.
- **Fix:** give every published table a PK or `REPLICA IDENTITY FULL` (slow) or `USING INDEX`; apply DDL to the subscriber first, then the publisher; resolve the conflicting row, then use `ALTER SUBSCRIPTION ... SKIP (lsn = ...)` (15+) only when you understand what you skip; sync sequences before cutover.

## 7. Failover and split brain

- **Symptoms:** two nodes accept writes; writes lost after failover; app keeps writing to the old primary.
- **Causes:** failover without fencing the old primary; manual promotion scripts; DNS TTL too long; asynchronous replication losing the last commits.
- **Fix:** use a proven HA manager (Patroni with a consensus store, or the managed host's HA) rather than scripts; fence the old primary; connect with multi-host strings and `target_session_attrs=read-write`; accept that async replication can lose the last seconds on failover, or use synchronous replication with at least two standbys for zero loss; rehearse failover.

## 8. Backups that actually restore

- **Problems to look for:** only `pg_dump` on a big database (slow, no PITR, restore takes hours); backups never test-restored; backups on the same disk or account as the database; no WAL archiving; retention too short to notice silent corruption; dumps without roles and grants (`pg_dumpall --globals-only`).
- **Do:**
  - Physical backups with continuous WAL archiving: pgBackRest, Barman, WAL-G, or the managed host's snapshots plus PITR.
  - Logical dumps (`pg_dump -Fc` or `-Fd -j N`) for single databases, migrations between versions or hosts, and long-term archives; restore with `pg_restore -j N`.
  - Store copies off-site, in another account, with encryption and immutability or object lock.
  - Test a restore on a schedule and measure the time it takes (that is your real recovery time). Check row counts and run `amcheck` (`bt_index_check`) or `pg_amcheck` on the restored copy.
  - Enable data checksums (`initdb --data-checksums`, default on in 18; `pg_checksums --enable` offline on older clusters) to detect storage corruption.

## 9. Point-in-time recovery

To undo a bad `DELETE` or `DROP` at a known time: restore the last base backup before it into a **new** instance, set `recovery_target_time` (or `recovery_target_lsn` / `recovery_target_xid`) just before the mistake with `recovery_target_action = 'pause'`, check the data, then copy the lost rows back to production with `COPY` or `pg_dump -t`. Never restore over the live primary to fix a few rows.

## 10. Major version upgrades

- `pg_upgrade --link` is fast but needs downtime and a tested rollback (clone or snapshot first); `--check` first.
- Logical replication upgrades reduce downtime to a cutover but need PKs everywhere, sequence sync and DDL freeze.
- After an upgrade, statistics are not carried over before 18: run `vacuumdb --all --analyze-in-stages` right away or plans will be bad.
- Read the release notes' "Migration" section for every version you skip; test extensions (PostGIS, pgvector, TimescaleDB) for the target version.
