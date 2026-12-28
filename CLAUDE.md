# ft_transcendence: No-Limit Texas Hold'em poker server

42 Lisboa Common Core final project (subject v21.2). Team of 5: htrindad, mely-pan, jleal, mrapp-he, skuhlcke.
I am **htrindad**, Product Owner and developer. Play money only: no purchases, no cash-out.

## How to work with me

1. **The subject is the source of truth.** When a requirement drives a choice, name the chapter (e.g. "III.2"). If a request conflicts with the subject, say so before doing it.
2. **Explain, don't just generate.** Every team member must be able to explain all of their code at evaluation, and evaluators may ask for a live modification. Keep changes small, explain non-obvious code briefly, and flag anything I must understand before committing. For core logic (poker engine, table manager, concurrency), prefer guiding and reviewing over writing it all.
3. **Check `.claude/docs/project/decisions.md` before proposing stack or structure changes.** Don't bring back rejected options: AngularJS, eventlet, more than one gunicorn worker, `debian:bookworm` base images, bind mounts to `/home/<login>/...`, `container_name`, floating image tags.
4. **Don't trust memory for versions.** Check the official sources listed in `.claude/docs/project/stack.md`.
5. **Never commit or push unless asked.** Never commit `.env`, `secrets/`, `CLAUDE.md`, `.claude/` or `subject/` (all gitignored). Commit messages follow `.claude/docs/project/conventions.md`.
6. Write code, comments, commits and docs in **English**.

## Stack (details and reasons: `.claude/docs/project/stack.md`)

| Layer | Choice |
|---|---|
| Frontend | **Angular** (current major; NOT AngularJS), signals, standalone components |
| Backend | **Flask** + Flask-SocketIO (`threading` mode + `simple-websocket`), gunicorn **1 worker**, many threads |
| DB | **MariaDB** via Flask-SQLAlchemy + Flask-Migrate, driver PyMySQL |
| Serving | Edge **nginx** (TLS, routing) → `frontend` (nginx serving the Angular build) and `backend` |
| Infra | Docker Compose, official Debian-based images, pinned tags. `https://localhost:${HTTPS_PORT:-8443}` |
| Styling | **Bootstrap 5.3.8** (compiled CSS) + **ng-bootstrap** for interactive widgets; component SCSS for the poker table |

## Repo layout (target; see `.claude/docs/project/architecture.md`)

```
Makefile  docker-compose.yml  .env.example  README.md
deploy/nginx/   edge nginx: Dockerfile (self-signed cert), nginx.conf (TLS, / → frontend, /api/ + /socket.io/ → backend)
frontend/       Angular app; Dockerfile = node build stage → internal nginx on :80
backend/        Flask; poker/ (pure engine) + app/ (models, schemas, api, realtime, services/table_manager.py)
```

The repo is still early. The current gaps and bugs are listed under "Known issues" in `.claude/docs/project/decisions.md`. Read that before working on Docker files.

## Commands (planned; some files don't exist yet)

| Task | Command |
|---|---|
| Run everything (the "single command") | `make` |
| Validate compose after any edit | `docker compose config` |
| Rebuild and start | `docker compose up --build -d` |
| Backend logs | `docker compose logs -f backend` |
| Full clean | `make fclean` (`docker compose down -v --rmi local`) |
| Frontend dev server | `cd frontend && npx ng serve --proxy-config proxy.conf.json` |
| New migration | `docker compose exec backend flask db migrate -m "<message>"` |
| Engine tests | `cd backend && python -m pytest poker/tests` |

## Rejection-level requirements (subject III.2 / III.3): never break these

- Web app with frontend, backend **and** database. Runs with **one command** (`make`) from a fresh clone.
- Works in the latest stable Chrome with **zero console warnings/errors**.
- **Privacy Policy + Terms of Service** pages, linked in the footer, real content.
- **HTTPS** for every connection to the backend. Only edge nginx publishes a port.
- Multi-user with **no race conditions**: every live-table mutation happens under that table's lock.
- `.env` gitignored + `.env.example` committed. Hashed, salted passwords. Validation in frontend **and** backend.
- Commits from **all** members, with clear messages.
- README first line italic and exact, plus all required sections (`.claude/docs/subject/06-readme-requirements.md`).

## Game invariants

- Server-authoritative. The client sends intentions; the server validates everything.
- Hole cards go **only** to their owner. Spectators never see them before showdown.
- Secure shuffle (`random.SystemRandom`); the deck never leaves the server.
- The poker engine (`backend/poker/`) is pure and deterministic with an injected RNG, and is unit-tested.

## Knowledge base: read the file when the task needs it

| When you're… | Read |
|---|---|
| Checking any requirement, or unsure what the subject says | `.claude/docs/subject/README.md` (index of chapters) |
| Working on or claiming a module | `.claude/docs/subject/04-modules.md` + `.claude/docs/project/modules.md` |
| Touching mandatory/technical requirements | `.claude/docs/subject/03-mandatory.md` |
| Editing the README | `.claude/docs/subject/06-readme-requirements.md` + `.claude/docs/project/conventions.md` |
| Thinking about AI usage or what to explain at evaluation | `.claude/docs/subject/01-ai-instructions.md`, `.claude/docs/subject/07-bonus-and-evaluation.md` |
| Roles, team process | `.claude/docs/subject/02-team-roles.md` + `.claude/docs/project/conventions.md` |
| Designing anything structural | `.claude/docs/project/architecture.md` + `.claude/docs/project/decisions.md` |
| Picking or upgrading a dependency | `.claude/docs/project/stack.md` |
| Docker, Makefile, nginx, evaluation setup | `.claude/docs/project/docker-and-evaluation.md` |
| Poker rules, betting, pots, hand ranking | `.claude/docs/project/poker-domain.md` |

Path-scoped rules in `.claude/rules/` load automatically when you open matching files (engine, backend, frontend, Docker, README).

## Open questions (don't assume answers; ask me)

MariaDB 11.4 vs 12.3, PM and Tech Lead roles, final module list, CSS framework, auth mechanism (cookie vs token), tournament "bracket" interpretation. Details: `.claude/docs/project/decisions.md`.
