---
paths:
  - "docker-compose.yml"
  - "**/Dockerfile"
  - "**/.dockerignore"
  - "deploy/**"
  - "Makefile"
  - ".env.example"
  - "**/entrypoint.sh"
---

# Docker / deployment rules

Full reference: `.claude/docs/project/docker-and-evaluation.md`.

- The evaluator runs `make` on a **fresh clone in an empty `goinfre`**, under another login, without sudo. Everything must work from zero.
- No absolute paths, no login names, no bind mounts to host data dirs. Named volumes only.
- Compose: `name: transcendence`; no `container_name`; no fixed volume names; only `deploy/nginx` publishes a port, as `ports: ["${HTTPS_PORT:-8443}:443"]` (quoted, with `:-`).
- Each service builds from its own folder. Each build folder has a `.dockerignore`.
- Official images, Debian-based variants, tags pinned by number. Never `latest` or `lts`.
- `RUN` = build time (no DB). Migrations and servers go in `CMD`/`ENTRYPOINT`.
- Official nginx image: config in `/etc/nginx/conf.d/default.conf`, files in `/usr/share/nginx/html`.
- `apt-get` (not `apt`), no `apt upgrade`, clean `/var/lib/apt/lists/*`.
- Certificate: `-subj "/CN=localhost" -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"`.
- Scripts used as `CMD` are committed executable.
- After editing `docker-compose.yml`, run `docker compose config` and fix any error before moving on.
