# Decision log

What the team has decided, why, and what was rejected. Check this before proposing a stack or structure change: don't reintroduce a rejected option without a new reason.

Status: **Decided** = agreed, apply it. **Direction** = agreed in discussion, not yet in the repo. **Open** = see the list at the bottom.

## Product

**D-01 Theme: No-Limit Texas Hold'em poker server, play money only.** *Decided.*
Why: the theme naturally covers many gaming modules (see `modules.md`). Play money only: no purchase, no cash-out. The Terms of Service must say so.

## Stack

**D-02 Frontend: Angular (the current TypeScript framework). Not AngularJS.** *Decided, not negotiable.*
AngularJS is the 1.x framework, end-of-life since January 2022 (final version 1.8.3, repo archived). Never use AngularJS APIs or patterns (`angular.module`, `$scope`, controllers).
Why Angular: the PO is targeting an internship (Caixa Geral de Depósitos) that asks for Angular. It also fits the problem: the socket stream maps to RxJS, UI state maps to signals.

**D-03 Backend: Flask (Python).** *Decided.*

**D-04 Real-time: Flask-SocketIO, `async_mode="threading"` + `simple-websocket`, served by gunicorn with ONE worker and many threads.** *Decided.*
- Why threading: the Flask-SocketIO docs call it the easiest and most compatible mode. eventlet is no longer actively maintained, so don't use it.
- Why one worker: live tables live in that process's memory. More workers would put players of the same table in different processes, which needs a message queue. Not worth it.
- Consequence: many threads means concurrent actions on the same table. **Every mutation of a table's state happens under that table's lock** (see `architecture.md`).
- Rejected: eventlet, multiple workers, raw WebSockets without Socket.IO (reconnection and rooms come built in, and the Remote players module requires reconnection logic).

**D-05 Database: MariaDB, via SQLAlchemy (Flask-SQLAlchemy) + Flask-Migrate, driver PyMySQL.** *Decided.*
- Why MariaDB: the team already ran it in Inception. Justify it this way in the README.
- Why PyMySQL: pure Python, installs with plain pip. `mysqlclient` needs a C compiler and MariaDB headers in the slim image.
- Version: repo currently pins `mariadb:11.4` (an LTS). Whether to move to `12.3` (newest LTS) is **open (Q2)**.

**D-06 Images: official images, Debian-based variants. Not `debian:bookworm` built by hand.** *Decided.*
- Inception's "build from Debian/Alpine" rule does **not** exist in this subject.
- bookworm's `nodejs` package is 18.x. Angular dropped Node 18 in v20.
- Use: `node:26-slim` (build stage only; Node 26 is the newest LTS line and Angular 22 supports it), `python:3.13-slim`, `nginx:stable` → pin an exact version once chosen, `mariadb:<pinned>`.
- Never use floating tags (`latest`, `lts`, `lts-slim`). Pin the major/LTS line by number.
- Rejected: Alpine for Python (some packages compile from source), `debian:bookworm` + apt-installed Node.

## Infrastructure

**D-07 Hostname `https://localhost`, self-signed certificate with SAN.** *Decided.*
The subject requires no domain. No `/etc/hosts` edits (evaluators have no sudo). Chrome ignores CN, so the cert needs `-addext "subjectAltName=DNS:localhost,IP:127.0.0.1"`. The README must warn that Chrome shows "not private" on first visit (self-signed).

**D-08 Published port comes from `.env`: `HTTPS_PORT`, default 8443.** *Decided.*
Rootless Docker can't bind ports below 1024 by default. Campus Docker is rootless (D-17).

**D-09 Compose conventions.** *Decided.*
Top-level `name: transcendence`; no `container_name`; no fixed volume `name:`; named volumes only (no bind mounts to `/home/<login>/data`); DB healthcheck gates the backend (`depends_on: condition: service_healthy`); **only the edge nginx publishes a port**, so nothing can bypass TLS.

**D-10 Layout: `deploy/nginx/` (edge), `frontend/`, `backend/`, each with its own Dockerfile and build context.** *Direction (2026-12-08), not yet in the repo.*
- `deploy/nginx`: the only exposed service. TLS + routing: `/` → `frontend:80`, `/api/` and `/socket.io/` → `backend:8000`.
- `frontend`: multi-stage. A Node stage runs `ng build`, then an internal nginx (port 80, no TLS) serves the files with `try_files $uri $uri/ /index.html`.
- Replaces the earlier `nginx/` folder that built Angular with the repo root as context.
- Rejected: `ng serve` in production; sharing the build through a named volume (Docker only fills a named volume on first creation → stale builds after rebuild).

**D-11 Dev workflow: the frontend developer runs `ng serve` outside Docker with `proxy.conf.json`** pointing `/api` and `/socket.io` at the backend. Docker for the full stack. *Decided.*

**D-17 Campus Docker is rootless and stores its data on local disk in `goinfre`.** *Decided (checked 2026-12-10 on one campus machine).*
- `docker info`: data-root `/goinfre/<login>/docker`, `rootless` in security options. `df -T`: `ext4` (local disk).
- Rootless → ports below 1024 can't be published → `HTTPS_PORT` default 8443 stays (confirms D-08).
- Data-root on local `ext4` → named volumes (including the DB) are on local disk. No change needed. - Consequence: images, build cache and volumes exist per machine and disappear when `goinfre` is wiped. Every new machine means a full first build, the same as for the evaluator. Treat DB data as disposable during development.
- Re-check on a second machine during the first fresh-clone test.

## Game design

**D-12 Poker engine is a pure, framework-free, deterministic state machine in `backend/poker/`.** *Decided.*
State + action → new state. No sockets, DB, HTTP or Flask imports. RNG injected: secure in production (`random.SystemRandom` / `secrets`), seeded in tests.

**D-13 Hole cards go only to their owner's connection.** Never broadcast full state for the client to filter. Spectators never see hole cards before showdown. *Decided.*

**D-14 Server-authoritative game.** The client sends intentions ("raise to 400"). The server validates turn, amount and legality, and broadcasts the result. The client never decides outcomes. *Decided.*

## Team / tooling

**D-15 `CLAUDE.md` and `.claude/` are gitignored** (local per member). The subject PDF lives in gitignored `subject/`. *Decided.*

**D-16 One clone per member, each in their own `sgoinfre`; git is the only sync mechanism.** *Decided.*

---

## Open questions

- **Q1** Answered 2026-12-10 → D-17.
- **Q2 MariaDB 11.4 vs 12.3.** Both LTS. No practical difference for this project.
- **Q3 Roles.** Team: htrindad, mely-pan, jleal, mrapp-he, skuhlcke. PO = htrindad (also a developer). PM, Tech Lead and folder ownership: mely-pan. The README must document all roles.
- **Q4 Final module list.** Proposed in `modules.md` (17 points). Needs team sign-off, and the poker interpretation of the Tournament module's "bracket" needs agreeing.
- **Q5 CSS framework / styling solution.** Mandatory, not chosen yet.
- **Q6 Auth mechanism** for REST + Socket.IO (session cookie vs token). Not chosen.
- **Q7 Commit message convention.** Proposed in `conventions.md`, not adopted yet.

## Known issues at last review (repo HEAD `342e061`, 2026-12-08)

1. `docker-compose.yml`: `ports: [${HTTPS_PORT:8443}:443]` is invalid YAML (braces inside a flow list) and invalid interpolation (`:` instead of `:-`). Must be `ports: ["${HTTPS_PORT:-8443}:443"]`. Verified with `docker compose config`.
2. `nginx` service uses `build: ./nginx`, but its Dockerfile copies `frontend/...` and `nginx/nginx.conf`, which aren't in that context. Resolved by moving to the D-10 layout.
3. `nginx/Dockerfile`: `-addtext` must be `-addext` (openssl rejects the unknown option). Also `node:24-slim` → `node:26-slim`; drop `apt upgrade -y`; use `apt-get`, not `apt`.
4. Missing files: `frontend/` (`ng new frontend`), nginx config(s), `backend/requirements.txt`, `backend/entrypoint.sh` (commit it executable: `chmod +x`), `.env.example`, `Makefile`, `.dockerignore` per build folder.
5. `README.md` first line must be **italic**: `*This project has been created as part of the 42 curriculum by htrindad, mely-pan, jleal, mrapp-he, skuhlcke.*`. The required sections are all still missing.
6. `.gitignore` lacks `__pycache__/` and `.venv/`. (`ng new` writes its own `.gitignore` inside `frontend/`.)
7. All commits so far are from one member, with messages like `fc` and `baby steps`. The subject requires commits from all members and clear messages.
