---
paths:
  - "backend/**"
---

# Backend rules (Flask)

Full design: `.claude/docs/project/architecture.md`. Decisions and rejected options: `.claude/docs/project/decisions.md`.

- Layering: `api/` and `realtime/` → `services/` → `poker/` (pure) and `models/`. Handlers stay thin: authenticate, validate with `schemas/`, call a service, return/emit.
- Flask-SocketIO runs with `async_mode="threading"` and `simple-websocket`. gunicorn runs **one worker** with threads. Never add eventlet, and never raise the worker count.
- **Every read-modify-write of a live table happens under that table's lock** in `table_manager`. This is our answer to the subject's "no race conditions" requirement.
- Hole cards are emitted only to their owner. Table rooms get public state only. Spectators never get hole cards before showdown.
- On reconnect, send the player a full snapshot of their table view.
- Validate **every** REST body and socket payload server-side (the subject requires backend validation even when the frontend validates).
- Passwords: `werkzeug.security.generate_password_hash` / `check_password_hash`. Never log secrets or password hashes.
- Config and secrets come from environment variables (`.env` via compose). Nothing hard-coded. New variables must be added to `.env.example`.
- DB: SQLAlchemy models + Flask-Migrate. Schema changes = new migration (`flask db migrate -m "..."`, review it, `flask db upgrade`). Never edit a migration that has been shared. Driver URL: `mysql+pymysql://...`.
- Migrations run at container start (`entrypoint.sh`), never in a Dockerfile `RUN`.
- Pin exact versions in `requirements.txt`.
