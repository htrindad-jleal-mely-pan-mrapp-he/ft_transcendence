---
paths:
  - "backend/poker/**"
---

# Poker engine rules

- Read `.claude/docs/project/poker-domain.md` before changing game rules. Use its terminology.
- `backend/poker/` is **pure**: no imports from `flask`, `flask_socketio`, `sqlalchemy`, or `app/`. No network, DB, files, clocks or global state.
- Shape: `state + action → new state` (or a clear error for illegal actions). Deterministic given the same RNG.
- The RNG is a parameter. Production passes `random.SystemRandom()`; tests pass `random.Random(seed)`. Never call module-level `random.*`.
- Chips are `int`. Raise amounts mean "raise **to**", never "raise by".
- Illegal actions (wrong player, wrong street, amount below the minimum raise, more chips than the stack) are rejected by the engine itself, not only by callers.
- Every rule change or bug fix comes with a unit test in `backend/poker/tests/`. Cover the checklist at the end of `poker-domain.md`.
- Expose a function that builds **a single player's view** of the state (own hole cards only), so callers never have to filter.
