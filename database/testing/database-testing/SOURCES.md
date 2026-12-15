# Sources and credits

`database-testing` merges the testing guides and skills below, ranked by how much they shaped it. All text is written fresh in our own words; no source file was copied. Code examples are our own, written against the documented APIs.

Read on 15 December 2026 from the published repositories and pages. "How read" says whether the full source or only a listing was available.

## Ranked sources

| # | Source | Publisher | Link | License | How read |
| --- | --- | --- | --- | --- | --- |
| 1 | Testing Rails migrations at GitLab | GitLab | [docs.gitlab.com/development/testing_guide/testing_migrations_guide](https://docs.gitlab.com/development/testing_guide/testing_migrations_guide/) | CC BY-SA 4.0; ideas only, no text reused | Full page |
| 2 | Testing your database; pgTAP extension; testing overview | Supabase | [supabase.com/docs/guides/database/testing](https://supabase.com/docs/guides/database/testing), [supabase.com/docs/guides/local-development/testing/overview](https://supabase.com/docs/guides/local-development/testing/overview) | Supabase docs; ideas and command names | Full pages |
| 3 | pgTAP | pgTAP project (David E. Wheeler and contributors) | [pgtap.org](https://pgtap.org/), [github.com/theory/pgtap](https://github.com/theory/pgtap) | PostgreSQL-style permissive license; ideas and function names | License from the README; function names checked against the SQL source |
| 4 | strong_migrations | Andrew Kane | [github.com/ankane/strong_migrations](https://github.com/ankane/strong_migrations) | MIT | Full README |
| 5 | squawk | squawk project | [github.com/sbdchd/squawk](https://github.com/sbdchd/squawk) | GPL-3.0 tool; ideas and rule topics only | Full README |
| 6 | mongodb-memory-server | typegoose | [github.com/typegoose/mongodb-memory-server](https://github.com/typegoose/mongodb-memory-server) | MIT | Full README |
| 7 | MongoDB agent skills | MongoDB | [github.com/mongodb/agent-skills](https://github.com/mongodb/agent-skills) | Apache-2.0 | README and skill listing |
| 8 | Testcontainers best practices and modules | Docker and the Testcontainers project | [docker.com/blog/testcontainers-best-practices](https://www.docker.com/blog/testcontainers-best-practices/), [testcontainers.com](https://testcontainers.com/) | Blog: ideas only; libraries MIT | Shared with `backend-testing` |
| 9 | `test-driven-development` | obra/superpowers | [github.com/obra/superpowers](https://github.com/obra/superpowers) | MIT | Full SKILL.md |

## What came from each

1. **GitLab:** test migrations that have logic, conditions or data, and rely on CI running the rest; migrate to the version before, insert with a table helper instead of models or factories, migrate, assert; the before, up, after, down, before cycle for reversible migrations; don't depend on transactions in migration tests.
2. **Supabase:** pgTAP tests in `supabase/tests/database` run with `supabase test db`; each test file in a transaction that rolls back; testing RLS by switching to the `authenticated` and `anon` roles and setting the JWT claims; running the local stack and tests in CI.
3. **pgTAP:** the assertion catalogue (schema, privileges, policies, `throws_ok`, `results_eq`) and `pg_prove`.
4. **strong_migrations:** the catalogue of dangerous operations (removing, renaming and retyping columns, blocking index and foreign key creation, `NOT NULL` changes, backfills) and the safe alternatives, and writing down why a suppressed check is safe.
5. **squawk:** linting PostgreSQL migrations in CI for blocking operations and missing lock timeouts.
6. **mongodb-memory-server:** it runs a real `mongod` binary; the replica set mode needed for transactions; version pinning of the downloaded binary.
7. **MongoDB agent skills:** schema design and indexing guidance that the MongoDB checks here point to; checking plans with `explain`.
8. **Testcontainers:** real engine at the production version in a throwaway container, pinned images, wait strategies, start once per run.
9. **obra/superpowers:** write the failing test first, including for constraints and policies.

## Where the sources disagreed

- **Which migrations to test.** GitLab tests only migrations with logic or data; some teams test every migration's up and down. We run every migration in CI, require tests for data and logic migrations, and add an up, down, up check for all migrations where the tool supports down migrations.
- **mongodb-memory-server or a container.** mongodb-memory-server is convenient for Node.js; Testcontainers works for every language and matches a production image exactly. Both run a real server, so either is fine; we prefer whichever the project already uses, pinned to production's version.
- **Rollback of migrations.** Some tools (Prisma) have no down migrations and recommend forward fixes. We test down migrations where they exist and otherwise ask for a written rollback plan.
