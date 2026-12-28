# Architecture

Target design. Parts marked *(planned)* don't exist in the repo yet. `decisions.md` has the reasons behind each choice.

## Containers and request flow

```
Browser ──HTTPS :${HTTPS_PORT:-8443}──▶ deploy/nginx   (edge: TLS, routing; the ONLY published port)
                                          ├─ /            → frontend:80   (nginx serving the Angular build)
                                          ├─ /api/        → backend:8000  (Flask REST)
                                          └─ /socket.io/  → backend:8000  (Flask-SocketIO, WebSocket upgrade)
backend ──▶ db:3306   (MariaDB; internal Docker network only)
```

- Traffic between containers is plain HTTP/TCP. The subject allows this ("connections inside the backend itself ... can be without encryption").
- `backend` and `db` publish no ports. Nothing reaches them except through the edge nginx.
- The edge nginx's `/socket.io/` location needs `proxy_http_version 1.1` plus the `Upgrade` and `Connection "upgrade"` headers.

## Repository layout (target)

```
ft_transcendence/
├── Makefile                 # `make` = the single command: creates .env if missing, docker compose up --build
├── docker-compose.yml
├── .env.example             # committed; .env is gitignored
├── README.md                # required sections: see subject/06-readme-requirements.md
├── deploy/
│   └── nginx/               # Dockerfile (cert generation) + nginx.conf (TLS, routing)
├── frontend/                # Angular workspace (ng new frontend)
│   ├── Dockerfile           # stage 1 node:26-slim → ng build; stage 2 nginx serves dist/frontend/browser
│   ├── nginx.conf           # listen 80; try_files $uri $uri/ /index.html
│   ├── proxy.conf.json      # dev only: ng serve → backend
│   └── src/app/
│       ├── core/            # AuthService, HTTP interceptor, SocketService, guards
│       ├── shared/          # cards, chip stacks, seat, action timer, avatar …
│       └── features/        # auth/ lobby/ table/ tournaments/ profile/ legal/
└── backend/
    ├── Dockerfile           # python:3.13-slim; CMD entrypoint.sh
    ├── entrypoint.sh        # flask db upgrade, then exec gunicorn -w 1 --threads N
    ├── requirements.txt     # pinned
    ├── wsgi.py
    ├── migrations/          # Flask-Migrate (Alembic)
    ├── poker/               # pure engine; imports NOTHING from app/ or flask
    │   └── tests/
    └── app/
        ├── __init__.py      # create_app() factory
        ├── extensions.py    # db, socketio, migrate
        ├── models/          # SQLAlchemy models
        ├── schemas/         # input validation for REST and socket payloads
        ├── api/             # REST blueprints
        ├── realtime/        # Socket.IO handlers (thin)
        └── services/
            └── table_manager.py
```

## Backend layering

Dependencies point one way only:

```
api/ , realtime/   →   services/   →   poker/  (pure)
                                   →   models/ (DB)
```

- **`poker/`**: the rules. Pure functions/state machine, deterministic, RNG injected. No I/O. Fully unit-tested. See `poker-domain.md`.
- **`services/table_manager.py`**: owns the live tables in memory. One `threading.Lock` per table; **every read-modify-write of a table's state happens under its lock**. Runs the action timers. Calls the engine. Builds the per-player view of a state (own hole cards only). Persists finished hands to the DB.
- **`realtime/`**: Socket.IO event handlers. Authenticate the connection, validate the payload with `schemas/`, hand off to `table_manager`, emit results. No game logic here.
- **`api/`**: REST for everything that isn't live: auth, profile, friends, lobby listing, hand history, stats, tournament registration.
- **`models/`**: SQLAlchemy models. Schema changes go through `flask db migrate` + review + `flask db upgrade`. Never edit a migration that has already been applied/shared.

## REST or socket?

Ask: *did this user's own click cause it, and are they the only one who needs the answer?*
- **Yes → REST**: login, sign-up, profile, friends, hand history, lobby list, registering for a tournament.
- **No → socket**: another player acted, cards dealt, timer expired and the server auto-acted, someone joined/left/disconnected, showdown, blinds went up.

## Real-time design

- One Socket.IO **room per table** (players + spectators) for public state: stacks, pot(s), board, whose turn, timer.
- **Hole cards are emitted only to the owner's own connection/room**, never to the table room.
- **Reconnection**: on reconnect, the server sends the player a full snapshot of their table (their view). The client never needs to replay missed events. Required by the Remote players module.
- Server-authoritative: clients send intentions; the server validates turn, amount and legality. A duplicate click must not act twice: validate that it's still that player's turn, or attach an action id.
- Action timer is server-side. On expiry: check if legal, otherwise fold. Disconnected players are treated the same way.
- Socket connections must be authenticated on connect. Reject anonymous connections except where spectating is explicitly allowed.

## Concurrency (mandatory multi-user requirement)

The subject requires "no data corruption or race conditions occur with simultaneous user actions". Our answer, which evaluators will likely ask about:
- One gunicorn worker → one process holds all live tables.
- Many threads → concurrent events are possible → per-table lock in `table_manager`.
- DB writes for finished hands happen after the state transition, from inside the table's critical section or from a queue fed by it, so hands are persisted in order.

## Frontend structure

- Standalone components (the Angular default). No NgModules.
- `core/SocketService` wraps `socket.io-client`. It exposes events as RxJS observables, and table state is folded into **signals**.
- Recent Angular versions use zoneless change detection and OnPush by default, so **UI updates must go through signals** (or other explicit notification). Mutating plain fields won't re-render.
- `features/legal/`: Privacy Policy and Terms of Service, linked from the footer (rejection criterion if missing).
- Forms validate on the client **and** the server validates again.
- Zero warnings or errors in the Chrome console (rejection criterion).

## Data model (draft, to be designed by the team)

Starting point only; the README needs the final schema with relations, key fields and types.
- `users` (email unique, password hash, display name, avatar path, created_at)
- `friendships` (user_id, friend_id, status)
- `hands` (id, table/tournament reference, started_at, ended_at, board)
- `hand_players` (hand_id, user_id, seat, hole cards (revealed or not), net result)
- `actions` (hand_id, sequence, user_id, street, type, amount): the action log gives hand history for free
- `tournaments`, `tournament_entries` (registration, finishing position)
- Stats (wins, hands played, net chips…) can be derived from the tables above or cached in `user_stats`.
