# WP-38: darker survival look

**Goal:** The owner asked for "less gimmicky humory, more dark and survival mode style".

**Depends on:** WP-37. **Milestone:** M2. **Size:** M.

**Files you may change:** `art/`, `world/`, `maps/`, `tests/`.

**Acceptance criteria:**

- Nothing looks like a toy.
- Players can still find their way by the landmarks and see attackers.
- Layouts, collisions and sight lines are unchanged; the frame rate stays high.

**Steps:**

1. Done: dusk light, fog and dim lamps in `maps/tools/small_town_layout.js`; snowfall that roofs stop in `world/snowfall.gd`; greyer colours through `Look.grim()`; our own houses, cars, trees and furniture back in place of the toy-like Kenney ones; smaller heads and winter clothes on the survivors.
2. Waiting for the owner's OK to download: realistic furniture and equipment (Poly Haven, CC0) and people (Microsoft Rocketbox, MIT, so its licence text must be kept).
3. Remove pack files that are no longer used.
