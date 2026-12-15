# Containers and images

## A good production Dockerfile

```dockerfile
# syntax=docker/dockerfile:1
# 1. Build stage: full toolchain, cached dependency layer
FROM node:22-bookworm-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci
COPY . .
RUN npm run build && npm prune --omit=dev

# 2. Runtime stage: only what runs
FROM node:22-bookworm-slim AS runtime
ENV NODE_ENV=production
WORKDIR /app
COPY --from=build --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
COPY --from=build --chown=node:node /app/package.json ./
USER node
EXPOSE 8080
CMD ["node", "dist/server.js"]
```

The same shape works for any language: a build stage with compilers and dev dependencies, a small runtime stage with only the artifact.

## Rules

- **Pin the base image** to a version (and in production pipelines, a digest). Rebuild regularly to pick up security patches.
- **Small base:** slim or distroless images for runtime; fewer packages means fewer vulnerabilities.
- **Multi-stage builds:** compilers, dev dependencies and source never reach the runtime image.
- **Layer order for caching:** copy dependency manifests and install before copying the rest of the source.
- **`.dockerignore`:** exclude `.git`, `node_modules`, local env files, test data, build outputs, credentials.
- **Non-root user:** `USER` with a fixed UID; files owned by that user; no `sudo` in the image.
- **No secrets in the image:** never `COPY .env`, never `ARG`/`ENV` with secret values (they persist in layers and history). Use build secrets mounts for private registries at build time, runtime secrets from the platform.
- **Exec-form `CMD`/`ENTRYPOINT`** (`["node","server.js"]`) so the app is PID 1 and receives signals; or use a minimal init (`tini`, `--init`) if the app spawns children.
- **Listen on `0.0.0.0`** and the port from `PORT` env where the platform sets it.
- **Log to stdout/stderr**, not files inside the container.
- **Healthcheck:** expose `/healthz` (liveness) and `/readyz` (readiness) endpoints; let the orchestrator call them.
- **Read-only root filesystem** where possible; write temp files to a mounted temp dir.
- **One process per container**; run workers and web servers as separate containers from the same image with different commands.
- **Reproducible builds:** lockfiles, pinned tool versions, no `apt-get upgrade` drift; label images with the git SHA.

## Image security

- Scan images in CI (Trivy, Grype, Docker Scout, the registry's scanner); fail on critical, fixable vulnerabilities.
- Generate an SBOM and sign images (cosign / Sigstore) for production.
- Pull only from trusted registries; mirror public base images into your registry.
- Drop Linux capabilities you don't need; no privileged containers; no Docker socket mounted into app containers.

## Signals and shutdown

On `SIGTERM` the app should:

1. start failing readiness so the load balancer stops sending new requests,
2. stop accepting new connections and jobs,
3. finish in-flight requests and jobs (or requeue them) within the platform's grace period,
4. close database pools and flush telemetry,
5. exit 0.

Set the platform's termination grace period longer than your longest normal request.

## Resource limits

- Set CPU and memory requests/limits. Memory limit too low → OOM kills; no limit → noisy neighbours.
- Make the runtime aware of container limits (modern JVMs, Node and Go mostly are; check heap settings such as `--max-old-space-size` or `-XX:MaxRAMPercentage`).
- Watch for CPU throttling when limits are tight; latency spikes often come from throttling, not load.

## docker compose for local development

- Mirror production services (same database engine and major version, same cache, same queue).
- Use named volumes for data; seed scripts for test data.
- Keep a separate `compose.override.yml` for developer conveniences (hot reload, debug ports).
- Never put production credentials in compose files.
