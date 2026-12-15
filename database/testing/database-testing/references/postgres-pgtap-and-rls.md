# PostgreSQL: pgTAP, row-level security and grants

## Contents

1. pgTAP basics
2. Schema tests
3. Testing row-level security
4. Grants and roles
5. Supabase specifics
6. Running in CI

## 1. pgTAP basics

pgTAP is a unit testing framework written in SQL. Tests run inside a transaction and roll back, so they leave nothing behind. Run them with `pg_prove` or, in Supabase projects, `supabase test db`.

```sql
-- supabase/tests/database/orders.test.sql (or t/orders.sql with pg_prove)
BEGIN;
SELECT plan(3);

SELECT has_table('public', 'orders', 'orders table exists');
SELECT col_not_null('public', 'orders', 'customer_id', 'customer_id is required');
SELECT throws_ok(
  $$ INSERT INTO public.orders (customer_id, total_cents) VALUES (1, -5) $$,
  '23514',
  NULL,
  'negative totals are rejected'
);

SELECT * FROM finish();
ROLLBACK;
```

Useful assertions: `has_table`, `has_column`, `col_type_is`, `col_not_null`, `has_index`, `has_fk`, `has_trigger`, `function_returns`, `throws_ok`, `lives_ok`, `results_eq`, `is_empty`, `isnt_empty`, `policies_are`, `policy_roles_are`, `table_privs_are`. Check the pgTAP documentation for the version you install.

## 2. Schema tests

Schema assertions are cheap and catch accidental drops:

- Key tables, columns, types and nullability.
- Indexes that hot queries depend on.
- Foreign keys and their delete rules.
- RLS enabled on every table in exposed schemas. This query should return no rows:

```sql
SELECT n.nspname, c.relname
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind = 'r' AND n.nspname = 'public' AND NOT c.relrowsecurity;
```

## 3. Testing row-level security

Policies are bypassed by superusers and, unless `FORCE ROW LEVEL SECURITY` is set, by the table's owner. Tests must switch to the role the application uses and set the same claims or session variables the app sets.

```sql
BEGIN;
SELECT plan(4);

-- data set up as the test's privileged role
INSERT INTO public.projects (id, tenant_id, name) VALUES
  ('11111111-1111-1111-1111-111111111111', 'acme', 'Acme roadmap'),
  ('22222222-2222-2222-2222-222222222222', 'globex', 'Globex secrets');

-- become an Acme user, the way the app does
SET LOCAL ROLE app_user;
SELECT set_config('app.tenant_id', 'acme', true);

SELECT results_eq(
  $$ SELECT name FROM public.projects ORDER BY name $$,
  $$ VALUES ('Acme roadmap') $$,
  'an acme user sees only acme projects'
);

SELECT is_empty(
  $$ SELECT 1 FROM public.projects WHERE tenant_id = 'globex' $$,
  'filtering by another tenant returns nothing'
);

-- writes: USING controls which rows you can target, WITH CHECK controls the new row
SELECT throws_ok(
  $$ INSERT INTO public.projects (tenant_id, name) VALUES ('globex', 'planted') $$,
  '42501',
  NULL,
  'cannot insert into another tenant'
);

UPDATE public.projects SET name = 'hijacked' WHERE tenant_id = 'globex';
RESET ROLE;
SELECT is((SELECT name FROM public.projects WHERE tenant_id = 'globex'), 'Globex secrets', 'update of another tenant changed nothing');

SELECT * FROM finish();
ROLLBACK;
```

For every table with RLS, test each operation (select, insert, update, delete) for:

- The owner or member: allowed.
- Another user in the same tenant, where rules differ by user.
- A user in another tenant: sees and changes nothing.
- The anonymous role: whatever the product allows, usually nothing.
- An update that tries to move a row into another tenant (needs a `WITH CHECK` clause).

Note that a forbidden `UPDATE` or `DELETE` under RLS usually affects zero rows rather than raising an error, so assert the data afterwards, as above.

Views run with the view owner's rights by default and can bypass RLS; in PostgreSQL 15 and later, create them with `security_invoker = true` and test them like tables. Test `SECURITY DEFINER` functions too: they run as their owner.

## 4. Grants and roles

- Application roles have only the privileges they need (no `CREATE` on `public`, no superuser).
- `table_privs_are`, `schema_privs_are` and `function_privs_are` in pgTAP make this explicit.
- Sequences and new tables get the right grants (`ALTER DEFAULT PRIVILEGES`).
- Read-only reporting roles can't write.

## 5. Supabase specifics

From Supabase's testing guides:

- Put pgTAP tests in `supabase/tests/database/` and run `supabase test db` against the local stack (`supabase start`). The pgTAP extension must be enabled in the local database.
- Clients connect as the `anon` or `authenticated` role, and policies read the JWT through `auth.uid()` and `auth.jwt()`. In a test, become that user:

```sql
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', json_build_object('sub', '5a3b...-user-a', 'role', 'authenticated')::text, true);
```

  Then run the same assertions as above. Helper libraries such as the community "Supabase test helpers" wrap this into functions for creating test users and switching between them.
- Test the `anon` role separately: it is what an unauthenticated browser uses.
- Test storage policies (`storage.objects`) the same way if the app stores files.
- Run `supabase test db` in CI after starting the local stack, alongside the database linter (`supabase db lint`).

## 6. Running in CI

```bash
# plain PostgreSQL with pgTAP installed in the test image
psql "$DATABASE_URL" -c 'CREATE EXTENSION IF NOT EXISTS pgtap;'
pg_prove -d "$DATABASE_URL" --recurse t/
```

Install pgTAP in the test image or container (it is packaged for most Linux distributions and available as an extension in Supabase). Never install it in production just for tests.
