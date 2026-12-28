# Docker conventions and evaluation conditions

## How the project will be evaluated

- Each member develops in their **own** `sgoinfre` (per intra login, network storage).
- The evaluator clones the repo into an **empty `goinfre`** (local disk) on a campus machine, under a **different login**. Nothing exists there: no images, no DB data, no `node_modules`, no `.env`.
- So `make` must work **from zero**. Only what's committed in git counts (Chapter VIII).
- Evaluators have no sudo: no `/etc/hosts` edits, no system config.
- During evaluation the team may be asked to make a small live modification. Every member must understand their code.

## Rules that follow from that

1. **No absolute paths, no login names** anywhere (Inception's `/home/htrindad/data` bind mounts must not come back). Named volumes only.
2. **`.env` is created by the Makefile** from `.env.example` when missing, filling random secrets (e.g. `SECRET_KEY` via `openssl rand -hex 32`). Real third-party credentials (e.g. 42 OAuth keys, if that module is done) can't be generated. They are handed to the evaluator at evaluation time.
3. **The DB schema creates itself**: `backend/entrypoint.sh` runs `flask db upgrade` before starting gunicorn.
4. **Everything pinned**: `package-lock.json` + `npm ci`; exact versions in `requirements.txt`; image tags by number. No `latest`, no `lts` tags.
5. **Fresh-clone test every week** once the skeleton exists: another machine, clone into `goinfre`, `make`, time the first build (Angular builds take minutes).

## Compose conventions

- Top-level `name: transcendence`. No `container_name`. No fixed volume `name:`.
- Only the edge nginx (`deploy/nginx`) publishes a port: `ports: ["${HTTPS_PORT:-8443}:443"]`. **Quote it.** Braces inside a YAML flow list break parsing, and the default needs `:-`.
- Each service builds from its own folder (`build: ./frontend`, `build: ./backend`, `build: ./deploy/nginx`).
- `db` uses the official image's healthcheck: `["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]`. `backend` waits with `depends_on: { db: { condition: service_healthy } }`.
- Official MariaDB image env vars: `MARIADB_DATABASE`, `MARIADB_USER`, `MARIADB_PASSWORD`, `MARIADB_ROOT_PASSWORD`. It does what Inception's hand-written `entrypoint.sh` did.
- After **every** change to `docker-compose.yml`: run `docker compose config`. It takes a second, builds nothing, and catches YAML/interpolation errors.

## Dockerfile conventions

- **Build time vs run time**: `RUN` lines execute when the image is built. There's no DB and no other container then. Install packages, `npm ci`, `ng build` and generate the certificate there. `CMD`/`ENTRYPOINT` run at container start. Migrations and the server go there. A `RUN flask db upgrade` would fail.
- `docker compose up --build`: without `--build`, Compose reuses old images and ignores Dockerfile changes.
- Official nginx image: config goes in `/etc/nginx/conf.d/default.conf` (**not** Debian's `sites-available/default`, which this image ignores); files are served from `/usr/share/nginx/html`; the image already starts nginx (no `CMD` needed).
- Debian-based images: `apt-get update && apt-get install -y --no-install-recommends <pkg> && rm -rf /var/lib/apt/lists/*`. Use `apt-get` (not `apt`, which warns in scripts). No `apt upgrade`.
- Certificate (edge nginx):
  ```sh
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
      -keyout /etc/nginx/ssl/transcendence.key \
      -out    /etc/nginx/ssl/transcendence.crt \
      -subj   "/CN=localhost" \
      -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"
  ```
- Scripts used as `CMD` must be committed executable (`chmod +x`; git keeps the bit). Otherwise the container fails with "permission denied".
- Every build folder has a `.dockerignore`. `frontend/.dockerignore`: `node_modules`, `dist`, `.angular`. `backend/.dockerignore`: `__pycache__`, `.venv`, `*.pyc`.

## Storage on campus machines

- Code on `sgoinfre` (network storage) is fine.
- Databases and Docker's own storage must **not** be on network storage (locking/permission problems, and Docker's storage driver generally won't run there). Named volumes live wherever Docker's data-root is, so check where that is (open question Q1 in `decisions.md`):
  ```sh
  docker info --format 'root: {{.DockerRootDir}}  driver: {{.Driver}}  security: {{.SecurityOptions}}'
  df -T "$(docker info --format '{{.DockerRootDir}}')"
  ```
  `ext4`/`xfs` = local, fine. `nfs`/`nfs4`/`cifs` = network → point Docker's data-root at `goinfre`. `rootless` in security → ports below 1024 aren't allowed (hence 8443).
- `node_modules` is tens of thousands of small files: slow on network storage. Install inside images.

## Makefile targets (planned)

```make
all: .env
	docker compose up --build -d

.env:
	./scripts/make_env.sh      # copies .env.example, fills random secrets

down:
	docker compose down

fclean:
	docker compose down -v --rmi local

re: fclean all
```

`fclean` uses `docker compose down -v --rmi local` (never a hand-written `rm -rf` of a host path).

## Browser access

`https://localhost:8443` (or the `HTTPS_PORT` set in `.env`). Chrome shows a "not private" warning on first visit because the certificate is self-signed: expected. The README "Instructions" section must say so.
