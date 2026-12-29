# WP-06: rules core

**Goal:** Stock, day cycle, crises and win logic, running without a 3D scene.

**Depends on:** WP-01. **Milestone:** M2. **Size:** M. Can run alongside WP-02.

**Read first:** Core loop, Scaling with player count, Who wins, and Resources and base in the plan.

**Files you may change:** `rules/`, `data/` (balance values), `tests/`.

**Out of scope:** roles and secret goals (WP-10), NPCs (WP-13), events (WP-15), schemas (WP-07).

**Acceptance criteria:**

- Runs without a scene.
- Every rule has a test.
- Scaling is covered at 4, 7 and 10 players.

**Tests to add:** day phases, stock changes, crisis success and failure, every way a match can end.

**Handover notes:**
