# WP-22: first three places

**Goal:** The insides of the petrol station, school and market in plain shapes, each with its own layout and risk.

**Depends on:** WP-20. **Milestone:** M2. **Size:** M.

**Read first:** Locations in the plan.

**Files you may change:** `maps/`, `tests/`.

**Out of scope:** items and searching (WP-08), attackers in the town (WP-09), strangers (WP-13, WP-15), final art.

**Acceptance criteria:**

- One player can search each place in 2-3 minutes.
- Petrol station: medium risk, open sight lines. School: low risk, many rooms, somewhere for a stranger to shelter. Market: high risk, most attackers.

**Tests to add:** search time, how much can be seen at once, every search spot free and reachable.

**Handover notes:**

- Paused on 2026-12-29: the owner wants basic textures and models first (WP-36). The insides are built and the layout tests pass. The full check, pictures and the owner's walk-through are still to do.
- Marks for later work: `Search*` (13 to 15 a place), `Lurk*` for attackers, `ShelterSchool` for a stranger.
- The search time assumes 8 seconds a spot. WP-08 sets the real number.
