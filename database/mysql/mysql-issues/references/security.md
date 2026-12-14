# Security

## Contents

1. SQL injection
2. Users, hosts and grants
3. Authentication and TLS
4. Network exposure
5. Dangerous features: FILE, LOCAL INFILE, UDFs
6. Secrets and connection strings
7. Data protection, auditing and backups
8. Audit queries

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. SQL injection

- **Diagnose in code:** SQL text built with concatenation, f-strings, template literals, `sprintf`/`String.format`, or ORM raw escape hatches with interpolation: `connection.query("... " + x)`, `cursor.execute(f"...{x}")`, `DB::raw("... $x")`, `whereRaw("name = '$x'")`, `Sequelize.literal`, `knex.raw` with template strings, `createNativeQuery("..." + x)`, `@Query(nativeQuery = true)` with concatenation, Go `fmt.Sprintf` into `db.Query`. Also `ORDER BY`, `LIMIT`, column and table names from request parameters, and stored procedures that build SQL with `CONCAT` + `PREPARE`.
- **Escaping is not a fix:** `mysql_real_escape_string`-style escaping fails with the wrong connection charset (GBK-style multibyte attacks) and with numeric contexts.
- **Fix:** prepared statements or driver placeholders (`?`) for every value; allow-lists for identifiers and sort directions; cast numeric `LIMIT`/`OFFSET` values to integers. In Node's `mysql`/`mysql2`, keep `multipleStatements: false` (the default) so an injection can't append a second statement. Escape `%` and `_` in user input used with `LIKE`.
- Run the application as a user with only the rights it needs (section 2), so an injection can't drop tables or read `mysql.user`.

## 2. Users, hosts and grants

- A MySQL account is `'user'@'host'`. `'app'@'%'` accepts that user from anywhere; `'app'@'localhost'` is a different account with possibly different rights and password.
- **Problems to look for:** the app connects as `root` or an admin; `GRANT ALL PRIVILEGES ON *.*`; app users with `SUPER`, `FILE`, `PROCESS`, `GRANT OPTION`, `CREATE USER`, `SYSTEM_VARIABLES_ADMIN`; anonymous users (`''@'localhost'`); accounts without passwords; shared accounts for app, migrations and people.
- **Fix:**
  ```sql
  CREATE ROLE app_rw, app_ro, app_migrate;
  GRANT SELECT, INSERT, UPDATE, DELETE ON appdb.* TO app_rw;
  GRANT SELECT ON appdb.* TO app_ro;
  GRANT ALL ON appdb.* TO app_migrate;           -- DDL, used by the deploy pipeline only
  CREATE USER 'app'@'10.0.%' IDENTIFIED BY '...' REQUIRE SSL;
  GRANT app_rw TO 'app'@'10.0.%';
  SET DEFAULT ROLE app_rw TO 'app'@'10.0.%';
  ```
  Roles need 8.0. Give each person their own account. Prefer dynamic privileges (8.0) over `SUPER`. Use `max_user_connections` per account. Remove anonymous and test accounts and the `test` database (`mysql_secure_installation` does this).

## 3. Authentication and TLS

- Use `caching_sha2_password` (8.0 default). `mysql_native_password` (SHA-1 based) is disabled by default in 8.4 and removed in 9.0: find accounts still using it and migrate them.
- Require encrypted connections: `require_secure_transport = ON` on the server, `REQUIRE SSL` (or `REQUIRE X509`) per account, TLS 1.2+ only (`tls_version`), and clients verifying the server certificate (`ssl-mode=VERIFY_IDENTITY` / `VERIFY_CA`). `ssl-mode=REQUIRED` encrypts but does not verify, so it doesn't stop interception.
- Password policy: `validate_password` component; `FAILED_LOGIN_ATTEMPTS` and `PASSWORD_LOCK_TIME` per account (8.0.19+); prefer IAM authentication on RDS/Aurora and Cloud SQL where available.

## 4. Network exposure

- **Problems:** port 3306 open to the internet; `bind_address = 0.0.0.0` on a public host; X Protocol port 33060 open unintentionally; admin tools (phpMyAdmin, Adminer) exposed publicly.
- **Fix:** private networks, security groups or allow-lists; humans reach it through a bastion, VPN or SSM; `skip_name_resolve = ON` (faster and avoids DNS-spoofing host matches; then use IPs in account hosts); disable `mysqlx` if unused (`mysqlx = OFF`); keep admin web tools off the public internet.

## 5. Dangerous features: FILE, LOCAL INFILE, UDFs

- `FILE` privilege lets a user read server files (`LOAD_FILE('/etc/passwd')`) and write files (`SELECT ... INTO OUTFILE`). Grant it to nobody in the app. Set `secure_file_priv` to a dedicated directory (or `NULL` to disable).
- `LOAD DATA LOCAL INFILE` lets a malicious **server** read files from the **client**. Keep `local_infile = OFF` on server and clients unless needed, and never connect clients with it enabled to untrusted servers.
- User-defined functions and plugins run native code: only install from trusted sources; restrict `INSERT` on `mysql.*` and the `plugin_dir`.
- Stored procedures with `SQL SECURITY DEFINER` run with the definer's rights; review definers (`information_schema.routines`, `views`, `triggers`) for powerful or deleted accounts.

## 6. Secrets and connection strings

- **Problems:** DSNs with passwords in git (`mysql://user:pass@host`), Docker images, logs, error pages, front-end or mobile bundles; `.my.cnf` with passwords readable by other users.
- **Diagnose:** `git log -p | grep -E 'mysql://[^:]+:[^@]+@'` and a secret scanner (gitleaks, trufflehog).
- **Fix:** rotate exposed passwords immediately (`ALTER USER ... IDENTIFIED BY ...`; 8.0.14+ supports dual passwords with `RETAIN CURRENT PASSWORD` for zero-downtime rotation); load secrets at runtime from a secret manager; use `mysql_config_editor` login paths instead of plain-text passwords for CLI use.

## 7. Data protection, auditing and backups

- Encrypt at rest: InnoDB tablespace encryption with a keyring component, binlog and redo/undo encryption (`binlog_encryption`, `innodb_redo_log_encrypt`, `innodb_undo_log_encrypt`), or disk-level encryption on managed hosts.
- Encrypt highly sensitive columns in the application with keys outside the database; MySQL's `AES_ENCRYPT` puts the key in the query (and possibly in logs).
- Auditing: MySQL Enterprise Audit, Percona's audit log filter component, MariaDB audit plugin, or the managed host's audit logs; ship logs off the host.
- General query log and slow log contain literal values (possibly personal data); protect and rotate them.
- Backups contain everything: encrypt them, restrict access, store them in another account.
- Don't copy real personal data to dev and staging; mask it (Percona data masking, MySQL Enterprise masking, or scripts).

## 8. Audit queries

```sql
-- accounts with broad or dangerous privileges
SELECT grantee, privilege_type FROM information_schema.user_privileges
WHERE privilege_type IN ('SUPER', 'FILE', 'PROCESS', 'SHUTDOWN', 'CREATE USER', 'GRANT OPTION', 'RELOAD')
ORDER BY grantee;

-- accounts reachable from anywhere, anonymous accounts, plugins in use
SELECT user, host, plugin, account_locked, password_expired
FROM mysql.user ORDER BY user;

-- accounts not requiring TLS
SELECT user, host, ssl_type FROM mysql.user WHERE ssl_type = '' AND user NOT LIKE 'mysql.%';

-- definers of stored programs and views
SELECT routine_schema, routine_name, definer, security_type FROM information_schema.routines
WHERE routine_schema NOT IN ('mysql', 'sys');
SELECT table_schema, table_name, definer, security_type FROM information_schema.views
WHERE table_schema NOT IN ('mysql', 'sys');

-- risky server settings
SELECT @@local_infile, @@secure_file_priv, @@require_secure_transport,
       @@skip_name_resolve, @@bind_address, @@default_authentication_plugin;
```

`@@default_authentication_plugin` is removed in 8.4 (use `@@authentication_policy`); drop it from the last query there.
