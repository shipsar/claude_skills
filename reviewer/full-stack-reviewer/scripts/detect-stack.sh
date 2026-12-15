#!/usr/bin/env bash
# detect-stack.sh - list the stacks in a repository and the review skills to run.
# Usage: scripts/detect-stack.sh [repo-root] [--diff BASE]
#   --diff BASE   only consider files changed since BASE (for example origin/main)
# Needs: bash, find, grep, sed. Reads files only; changes nothing.

set -u
ROOT="${1:-.}"
BASE=""
if [ "${2:-}" = "--diff" ] && [ -n "${3:-}" ]; then BASE="$3"; fi

if [ ! -d "$ROOT" ]; then echo "Not a directory: $ROOT" >&2; exit 1; fi
cd "$ROOT" || exit 1

PRUNE='-name node_modules -o -name .git -o -name dist -o -name build -o -name .next -o -name vendor -o -name .venv -o -name venv -o -name Pods -o -name .expo'

# Files to look at
if [ -n "$BASE" ]; then
  FILES=$(git diff --name-only "$BASE"...HEAD 2>/dev/null)
  if [ -z "$FILES" ]; then echo "No changed files against $BASE (or not a git repo)."; exit 0; fi
else
  FILES=$(eval "find . \\( $PRUNE \\) -prune -o -type f -print" | sed 's|^\./||')
fi

# Manifest contents (dependency names) always come from the whole repo
MANIFESTS=$(eval "find . \\( $PRUNE \\) -prune -o -type f \\( -name package.json -o -name requirements.txt -o -name pyproject.toml -o -name Pipfile -o -name go.mod -o -name Gemfile -o -name pom.xml -o -name 'build.gradle*' -o -name Cargo.toml -o -name composer.json -o -name schema.prisma \\) -print")
DEPS=""
for m in $MANIFESTS; do DEPS="$DEPS
$(cat "$m" 2>/dev/null)"; done

has_dep()  { printf '%s' "$DEPS" | grep -Eqi "$1"; }
has_file() { printf '%s\n' "$FILES" | grep -Eqi "$1"; }

declare -a STACK SKILLS
add_stack() { STACK+=("$1"); }
add_skill() { for s in "${SKILLS[@]:-}"; do [ "$s" = "$1" ] && return; done; SKILLS+=("$1"); }

# Always
add_skill "backend/security/backend-security-audit"
add_skill "testing/qa/testing-qa"

# Mobile
if has_dep '"(react-native|expo)"' || has_file '(^|/)(app\.json|eas\.json|metro\.config\.js)$'; then
  add_stack "React Native / Expo"
  add_skill "react-native/debugging/frontend-expo-bug-analyse"
  add_skill "react-native/ui-ux/react-native-ui-ux"
  add_skill "react-native/ui-ux/react-native-humanizer-ui-ux"
  add_skill "react-native/testing/react-native-testing"
  add_skill "accessibility/audit/accessibility-audit"
fi

# Web
if has_dep '"next"' || has_file '(^|/)next\.config\.(js|mjs|ts)$'; then
  add_stack "Next.js"
  WEB=1
elif has_dep '"(react-dom|vite|@remix-run/[a-z]+|astro|vue|svelte|@angular/core|nuxt)"'; then
  add_stack "Web frontend (React/Vue/Svelte/Angular)"
  WEB=1
else
  WEB=0
fi
if [ "$WEB" = 1 ]; then
  add_skill "web/nextjs/debugging/frontend-nextjs-bug-analyse"
  add_skill "web/nextjs/ui-ux/nextjs-ui-ux"
  add_skill "web/nextjs/testing/nextjs-testing"
  add_skill "react-native/ui-ux/react-native-humanizer-ui-ux"
  add_skill "accessibility/audit/accessibility-audit"
  if has_file '(robots\.(txt|ts|js)|sitemap\.(xml|ts|js)|/blog/|/docs/|generateMetadata|/\(marketing\)/)' || has_dep '"(next-sitemap|@astrojs/sitemap)"'; then
    add_stack "Public website (SEO-relevant)"
    add_skill "seo/audit/seo-audit"
  fi
fi

# Backend
BACKEND=0
if has_dep '"(express|fastify|@nestjs/core|hono|koa|@hapi/hapi|bullmq|bull)"'; then add_stack "Node.js backend"; BACKEND=1; fi
if has_dep '(django|flask|fastapi|celery|starlette|sqlalchemy)'; then add_stack "Python backend"; BACKEND=1; fi
if has_dep '(gin-gonic|labstack/echo|gofiber|go-chi|net/http|grpc)' && has_file '\.go$'; then add_stack "Go backend"; BACKEND=1; fi
if has_dep '(spring-boot|quarkus|micronaut)'; then add_stack "JVM backend"; BACKEND=1; fi
if has_dep '(rails|sinatra|sidekiq)'; then add_stack "Ruby backend"; BACKEND=1; fi
if has_dep '(axum|actix-web|rocket|warp)'; then add_stack "Rust backend"; BACKEND=1; fi
if has_dep '(laravel/framework|symfony)'; then add_stack "PHP backend"; BACKEND=1; fi
if has_file '(^|/)app/api/.*route\.(ts|js)$|(^|/)pages/api/|actions?\.(ts|js)$|(^|/)netlify/functions/|(^|/)wrangler\.toml$|(^|/)serverless\.ya?ml$'; then add_stack "Serverless / route handlers"; BACKEND=1; fi
if [ "$BACKEND" = 1 ]; then
  add_skill "backend/bugs/backend-bug-hunter"
  add_skill "backend/code-quality/senior-code-review"
  add_skill "backend/architecture/backend-architecture"
  add_skill "backend/testing/backend-testing"
fi

# Databases
DB=0
if has_dep '("pg"|postgres|psycopg|asyncpg|jackc/pgx|lib/pq|@supabase/supabase-js|@neondatabase|provider *= *"postgresql")'; then add_stack "PostgreSQL"; add_skill "database/postgresql/postgresql-issues"; DB=1; fi
if has_dep '(mysql2|"mysql"|mysqlclient|pymysql|go-sql-driver/mysql|@planetscale|provider *= *"mysql")'; then add_stack "MySQL"; add_skill "database/mysql/mysql-issues"; DB=1; fi
if has_dep '(mongodb|mongoose|pymongo|motor|mongo-driver|spring-boot-starter-data-mongodb|provider *= *"mongodb")'; then add_stack "MongoDB"; add_skill "database/mongodb/mongodb-issues"; DB=1; fi

# Hosting and ops
if has_file '(^|/)(Dockerfile|docker-compose[^/]*\.ya?ml|fly\.toml|render\.yaml|vercel\.json|netlify\.toml|wrangler\.toml|Procfile|app\.yaml)$|(^|/)\.github/workflows/|(^|/)(k8s|kubernetes|helm|charts|terraform|pulumi|infra)/|\.tf$'; then
  add_stack "Deploy / infrastructure config"
  add_skill "backend/hosting/backend-hosting"
  add_skill "backend/server/backend-server-ops"
fi

# Process
add_skill "workflow/git-pr/git-pr-workflow"
add_skill "workflow/docs/technical-docs"
if has_file '(SPEC\.md|docs/specs/|/spec/|PRD)'; then add_skill "workflow/planning/spec-plan-build"; fi

# Migrations always worth a look
MIGR=$(printf '%s\n' "$FILES" | grep -Ei '(^|/)(migrations|prisma/migrations|drizzle|alembic|db/migrate)/' | head -5)
if [ "$DB" = 1 ] || [ -n "$MIGR" ]; then add_skill "database/testing/database-testing"; fi

echo "Scope: ${BASE:+changes since $BASE in }$(pwd)"
echo
echo "Detected:"
if [ "${#STACK[@]}" -eq 0 ]; then echo "  (nothing specific; general checks only)"; else for s in "${STACK[@]}"; do echo "  - $s"; done; fi
if [ -n "$MIGR" ]; then echo "  - Database migrations, e.g.:"; printf '%s\n' "$MIGR" | sed 's/^/      /'; fi
echo
echo "Specialists to run (in risk order is up to the reviewer; see SKILL.md step 4):"
for s in "${SKILLS[@]}"; do echo "  - $s"; done
echo
echo "Confirm each by looking at the code: a dependency that is never imported doesn't need its review."
