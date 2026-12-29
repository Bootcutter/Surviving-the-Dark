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

- `MatchRules` runs a match: create it with the number of players, a group goal and a seed, connect to its signals, call `start()`, then `advance(seconds)` every tick on the host. `Stock` and `Scaling` are its parts.
- Numbers are in `data/match.json`, crises in `data/crises.json`, group goals in `data/group_goals.json`. Amounts are for 4 players and always round up.
- **Secret, host only:** the true stock between counts, and what is in the crate. Send clients `stock.counted`, never `stock.amount()`.
- Choices the plan leaves open: the crate opens when night begins; each bad item ruins one good one, so spares protect you; everyone needs 1 meal a night; the stockpile goal is checked each morning; shelter is decided after the last night; delivered parts must be followed by one whole night.
- Not connected to the game yet. WP-09 does that, and gives the `effects` of failed crises (`cold_night`, `weak`, `sick`, `more_attackers`) their meaning.
- Who wins personally depends on roles, so it is in WP-10. Other morale causes come with WP-14.
