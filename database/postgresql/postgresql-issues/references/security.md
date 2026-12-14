# Security

Check these like an attacker would: how could someone read, change or destroy data they shouldn't, from the internet, from inside the app, or with a stolen credential?

## Contents

1. SQL injection
2. Roles, privileges and least privilege
3. Row-level security (RLS)
4. Network exposure and authentication
5. Secrets and connection strings
6. Dangerous functions and extensions
7. Data protection, auditing and backups
8. Audit queries

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. SQL injection

- **Diagnose in code:** any SQL text built with string concatenation, f-strings, template literals, `format()`/`%` on user input, or ORM "raw" escape hatches: `query(\`... ${x}\`)`, `cursor.execute(f"... {x}")`, `.raw()`, `.extra()`, `Sequelize.literal`, `knex.raw` with interpolation, `$queryRawUnsafe`, `ActiveRecord where("name = '#{x}'")`. Also dynamic `ORDER BY`, column or table names from request parameters, and `LIKE` patterns.
- **Inside the database:** PL/pgSQL `EXECUTE 'SELECT ... ' || param` and `SECURITY DEFINER` functions that build SQL.
- **Fix:**
  - Bind parameters for every value (`$1`, `%s` with the driver's parameter argument, `?`). Prisma tagged `$queryRaw\`...${x}\``, Knex `raw('?', [x])` and SQLAlchemy `text()` with bind params are safe; their "unsafe" variants are not.
  - Identifiers can't be parameters: map from an allow-list (`{"newest": "created_at DESC"}`), or `format('%I', name)` / `quote_ident` in PL/pgSQL; `EXECUTE ... USING` for values.
  - Escape `%` and `_` in user input used inside `LIKE`.
  - Run the app as a role that can't do damage beyond its needs (section 2), so an injection that slips through is contained.

## 2. Roles, privileges and least privilege

- **Problems to look for:** the application connects as `postgres` or another superuser; the app role owns the tables (owners bypass RLS and can `DROP`); one shared role for app, migrations, analysts and cron; `GRANT ALL`; `PUBLIC` still has `CREATE` on schema `public` (default before 15).
- **Fix:** separate roles:
  ```sql
  CREATE ROLE app_owner NOLOGIN;                  -- owns schema objects; used by migrations
  CREATE ROLE app_rw LOGIN PASSWORD '...';        -- application
  CREATE ROLE app_ro LOGIN PASSWORD '...';        -- reporting
  REVOKE CREATE ON SCHEMA public FROM PUBLIC;     -- needed before 15
  REVOKE ALL ON DATABASE appdb FROM PUBLIC;
  GRANT CONNECT ON DATABASE appdb TO app_rw, app_ro;
  GRANT USAGE ON SCHEMA app TO app_rw, app_ro;
  GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA app TO app_rw;
  GRANT SELECT ON ALL TABLES IN SCHEMA app TO app_ro;
  ALTER DEFAULT PRIVILEGES FOR ROLE app_owner IN SCHEMA app
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_rw;
  ALTER DEFAULT PRIVILEGES FOR ROLE app_owner IN SCHEMA app
    GRANT USAGE ON SEQUENCES TO app_rw;
  ```
  Predefined roles (`pg_read_all_data`, `pg_monitor`, `pg_write_all_data` on 14+) are easier than broad custom grants. Give humans their own logins, not the app's.
- `SECURITY DEFINER` functions run as their owner: set `search_path` inside them (`SET search_path = pg_catalog, app`) and revoke `EXECUTE` from `PUBLIC`.

## 3. Row-level security (RLS)

Essential when clients reach the database directly (Supabase, PostgREST, Hasura) or for multi-tenant isolation.

- **Problems to look for:** tables exposed through an API with RLS disabled; RLS enabled but no policy (denies everything, then someone "fixes" it with `USING (true)`); policies that trust a client-supplied value; the querying role owns the table or has `BYPASSRLS`; `service_role`/admin keys shipped to the browser or mobile app; views that bypass RLS (views run with owner rights unless `security_invoker = true` on 15+).
- **Diagnose:**
  ```sql
  SELECT n.nspname, c.relname, c.relrowsecurity, c.relforcerowsecurity
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE c.relkind = 'r' AND n.nspname NOT IN ('pg_catalog', 'information_schema');
  SELECT * FROM pg_policies;
  ```
- **Fix:**
  ```sql
  ALTER TABLE documents ENABLE ROW LEVEL SECURITY;
  ALTER TABLE documents FORCE ROW LEVEL SECURITY;  -- applies to the owner too
  CREATE POLICY tenant_isolation ON documents
    USING (tenant_id = current_setting('app.tenant_id')::bigint)
    WITH CHECK (tenant_id = current_setting('app.tenant_id')::bigint);
  ```
  Set the tenant with `SET LOCAL app.tenant_id = ...` per transaction (never session-level behind a transaction pooler). On Supabase use `auth.uid()` and wrap it as `(select auth.uid())` so it's evaluated once per query, not per row. Index columns used in policies. Test policies as the real role (`SET ROLE app_rw`) with two tenants' data.

## 4. Network exposure and authentication

- **Problems:** port 5432 open to the internet; `pg_hba.conf` with `trust` or `0.0.0.0/0 md5`; TLS off or `sslmode=require` without verification; default `postgres` password; MD5 password hashes.
- **Fix:** private network or allow-listed IPs only; connect through a bastion/SSM/VPN for humans; `hostssl` lines with `scram-sha-256` and specific CIDRs; `password_encryption = scram-sha-256` and reset old MD5 passwords; `ssl = on` with `ssl_min_protocol_version = 'TLSv1.2'`; clients use `sslmode=verify-full`. Rate-limit and alert on failed logins (`log_connections`, fail2ban or the cloud's equivalent).

## 5. Secrets and connection strings

- **Problems:** `DATABASE_URL` with password committed to git, baked into Docker images, printed in logs or error pages, shipped in mobile or front-end bundles.
- **Diagnose:** `git log -p | grep -E 'postgres(ql)?://[^:]+:[^@]+@'` (and secret scanners such as gitleaks or trufflehog).
- **Fix:** rotate any exposed password immediately (`ALTER ROLE ... PASSWORD`); load secrets from a secret manager or environment at runtime; prefer IAM/workload identity auth where the host supports it; never log full connection strings or full SQL with parameter values containing personal data.

## 6. Dangerous functions and extensions

- `COPY ... FROM PROGRAM` / `TO PROGRAM`, `pg_read_server_files`, `lo_import`, untrusted languages (`plpython3u`, `plperlu`) give OS access. Restrict to superusers and never grant `pg_execute_server_program` to app roles.
- `dblink`/`postgres_fdw` with stored credentials can reach other databases; review user mappings.
- Only install extensions you need; keep them updated with the server.
- `search_path` hijacking: a role with `CREATE` on a schema earlier in another role's `search_path` can shadow functions. Fix schema `CREATE` rights (section 2) and qualify names in privileged functions.

## 7. Data protection, auditing and backups

- Encrypt at rest (disk/cloud encryption) and in transit (TLS). Use `pgcrypto` or application-level encryption for especially sensitive columns, keeping keys outside the database.
- Audit with `pgaudit` for sensitive tables and DDL; ship logs off the host.
- Backups are a copy of every secret in the database: encrypt them, restrict access, and keep them in a separate account.
- Don't put real personal data in dev and staging; mask or synthesize it.
- Personal data deletion requests must also reach replicas, backups (by retention), logs and analytics copies.

## 8. Audit queries

```sql
-- superusers and roles that bypass RLS
SELECT rolname, rolsuper, rolbypassrls, rolcreaterole, rolcreatedb, rolcanlogin
FROM pg_roles WHERE rolsuper OR rolbypassrls OR rolcreaterole;

-- roles with MD5 or no password (needs superuser)
SELECT rolname FROM pg_authid
WHERE rolcanlogin AND (rolpassword IS NULL OR rolpassword LIKE 'md5%');

-- who can write to which tables
SELECT grantee, table_schema, table_name, string_agg(privilege_type, ', ')
FROM information_schema.role_table_grants
WHERE table_schema NOT IN ('pg_catalog', 'information_schema')
GROUP BY 1, 2, 3 ORDER BY 1, 2, 3;

-- SECURITY DEFINER functions without a fixed search_path
SELECT p.oid::regprocedure, p.proconfig
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE p.prosecdef AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND (p.proconfig IS NULL OR NOT EXISTS (
       SELECT 1 FROM unnest(p.proconfig) c WHERE c LIKE 'search_path=%'));

-- pg_hba rules (needs superuser; often hidden on managed hosts)
SELECT type, database, user_name, address, auth_method FROM pg_hba_file_rules;
```
