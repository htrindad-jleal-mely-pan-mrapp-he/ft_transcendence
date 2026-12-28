# Stack and versions

Versions as checked in December 2026. **Don't rely on memory for versions**: before adding or upgrading anything, check the official source linked here.

| Layer | Choice | Version policy | Check before changing |
|---|---|---|---|
| Frontend framework | **Angular** (NOT AngularJS) | Current major from `ng new` (Angular 22 as of Dec 2026) | https://angular.dev/reference/versions |
| Build-time Node | `node:26-slim` image | Node 26 = newest LTS line (LTS since Oct 2026). Angular 22 supports Node `^22.22.3 \|\| ^24.15.0 \|\| ^26.0.0` | https://nodejs.org/en/about/releases/ |
| Backend framework | **Flask** | Pinned in `requirements.txt` | — |
| Real-time | **Flask-SocketIO** (`async_mode="threading"`) + `simple-websocket` | Pinned | https://flask-socketio.readthedocs.io/ |
| Browser socket client | `socket.io-client` | Must match the server's Socket.IO protocol version. Check the compatibility table in the python-socketio / Flask-SocketIO docs before pinning | — |
| WSGI server | **gunicorn**, `-w 1 --threads <N>` | Exactly one worker (see decisions D-04) | — |
| ORM / migrations | Flask-SQLAlchemy + Flask-Migrate | Pinned | — |
| DB driver | **PyMySQL** (`mysql+pymysql://…`) | Pinned | — |
| Database | **MariaDB** official image | `mariadb:11.4` now (LTS); `12.3` is the newest LTS (open question Q2) | https://mariadb.org |
| Python runtime | `python:3.13-slim` | Debian-based slim | — |
| Web server / TLS | `nginx:stable` official image | Pin an exact version once chosen | — |
| CSS / styling | **TBD** (mandatory) | — | — |

## Angular notes for this project

- `ng new` creates standalone components by default. Don't add NgModules.
- Signals are the default way to hold UI state. Zoneless change detection is the default since v21, and OnPush is the default change-detection strategy since v22. Practical consequence: **change UI state through signals**, or the view won't update.
- RxJS stays the right tool for the socket event stream. Fold it into signals for rendering.
- Vitest replaced Karma as the default test runner (v21).
- `ng build` output lands in `dist/<project-name>/browser/`. With `ng new frontend` that's `dist/frontend/browser`.
- Internationalization, if the i18n module is ever added: `@angular/localize`.
- Don't use `ng serve` in production. Only for local development.

## Python / Flask notes

- App factory pattern (`create_app()`), extensions in `extensions.py`.
- Flask can't do WebSockets by itself. Flask-SocketIO provides them. Don't start the app with `flask run` for real-time work, because it lacks WebSocket support.
- eventlet is not actively maintained. Don't add it. Threading mode needs `simple-websocket` installed to use real WebSockets instead of long-polling.
- Passwords: `werkzeug.security.generate_password_hash` / `check_password_hash` (salted). Never hand-rolled hashing.
- Secure randomness for shuffling: `random.SystemRandom()` (or `secrets`). Never module-level `random.shuffle` in production. Tests inject `random.Random(seed)`.

## Why each choice (for the README's "Technical Stack" section)

- **Angular**: PO's career goal (internship asking for Angular) plus a good fit for stream-driven real-time UI (RxJS + signals). Counts as a frontend framework for the Web module.
- **Flask**: lightweight, the team knows Python, counts as a backend framework. Flask-SocketIO supplies rooms and automatic reconnection.
- **MariaDB**: team experience from Inception, relational data with clear relations (users, hands, actions, tournaments). SQLAlchemy keeps the code DB-agnostic.
- **nginx**: TLS termination and a single entry point, so nothing bypasses HTTPS.
