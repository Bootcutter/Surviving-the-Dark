# WP-20: town layout

**Goal:** A small town in plain shapes, for about 4 players, that is interesting to cross and easy to find your way in.

**Depends on:** WP-02. **Milestone:** M2. **Size:** M.

**Read first:** Town locations, Core loop and Night attack in the plan.

**Files you may change:** `maps/`, `net/level.gd`, map choice in `net/game.gd` and `ui/menu.*`, `tests/`.

**Out of scope:** the inside of the base (WP-21) and of the places (WP-22, WP-23), which are empty shells here; items (WP-08); final art.

**Acceptance criteria:**

- Every place is a 30-60 second walk from the base.
- Players can find their way without a map.
- Some spots cannot be seen from the base.

**Tests to add:** walk times, hidden spots, a landmark in view from the streets.

**Handover notes:** Host a game with the map "Small town". The layout comes from `maps/tools/small_town_layout.js`; change it there until the owner accepts it. Tests are in `tests/unit/test_small_town.gd`; run one file with `-- test_small_town.gd` after the test command.

**Measured from the nearest base entrance, walking:** pharmacy 32 s, market 37 s, workshop 38 s, petrol station 39 s, school 39 s, police station 40 s. 14 sheds cannot be seen into from any base entrance. A landmark shows from 201 of 202 street spots checked.

**Finding the way:** a water tower to the north, a radio mast to the east, a chimney to the south and grain silos to the west; house colours differ by side of town; each place has its own colour and sign.

**Known gaps:** the base and places are empty shells; house blocks are plain and evenly spaced; no items; attackers are off here unless started with `--attackers=N`.
