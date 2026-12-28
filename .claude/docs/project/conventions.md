# Team conventions

## Team

Logins: htrindad, mely-pan, jleal, mrapp-he, skuhlcke (5 people).

| Role (Chapter II) | Who |
|---|---|
| Product Owner | htrindad (also a developer) |
| Project Manager / Scrum Master | mely-pan |
| Technical Lead / Architect | jleal |
| Developers | everyone |

Proposed folder ownership (TBD; the README must state who did what):
- `deploy/`, `docker-compose.yml`, `Makefile`: htrindad (did Inception)
- `backend/poker/`: htrindad
- `backend/app/services/table_manager.py` + `realtime/`: mely-pan
- `backend/app/api/` + `models/`: jleal
- `frontend/`: mrapp-he, skuhlcke

## Language

English for code, comments, commits, docs and the README (the subject requires an English README).

## Git

- One clone per member (own `sgoinfre`). Git is the only sync.
- Commits from **all** members are a rejection-level requirement, so everyone commits their own work.
- **Commit messages** (proposed, adopt before the history grows): `type(scope): summary`, imperative, specific.
  - Types: `feat`, `fix`, `refactor`, `test`, `docs`, `build`, `chore`.
  - Scopes: `engine`, `table`, `realtime`, `api`, `auth`, `db`, `frontend`, `docker`, `readme`.
  - Good: `feat(engine): split pot into side pots on multiple all-ins`, `fix(auth): reject expired session on socket connect`.
  - Bad: `fc`, `baby steps`, `update`, `wip`.
- Branches: `feat/<scope>-<short-name>`, `fix/<scope>-<short-name>`. Important changes get a review from at least one other member (recommended by the subject).
- Never commit: `.env`, `secrets/`, `node_modules/`, `dist/`, `__pycache__/`, `.venv/`, `CLAUDE.md`, `.claude/`, `subject/`.

## AI usage (team rule, from Chapter I and the evaluation)

- **Nothing gets merged that its author can't explain** line by line. An evaluator may ask any member to explain or live-modify any part.
- Use AI to explain, review, find bugs, write tests, and do repetitive work. Core logic (poker engine, table manager, concurrency) must be understood and owned by a person.
- Keep a short note of what AI was used for (task + part of the project). The README "Resources" section must describe it.

## Definition of Done (any change)

- Works from a fresh clone with `make` (no manual steps).
- No warnings or errors in the Chrome console.
- User input validated in the frontend **and** the backend.
- Engine changes come with unit tests (see the checklist in `poker-domain.md`).
- DB changes come with a migration.
- README updated if the change touches setup, features, modules, schema or contributions.

## README must-haves (Chapter VI)

First line, italic, exactly: `*This project has been created as part of the 42 curriculum by htrindad, mely-pan, jleal, mrapp-he, skuhlcke.*`
Sections: Description (with project name and key features), Instructions (prerequisites, versions, `.env` setup, steps; mention the self-signed certificate warning), Resources (references + how AI was used), Team Information, Project Management, Technical Stack (with justifications, DB choice), Database Schema, Features List (with who did what), Modules (points, justification, implementation, who), Individual Contributions.
