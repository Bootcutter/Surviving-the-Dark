# WP-08: supplies in the town

**Goal:** Supplies to find in the petrol station, school and market, and to carry home to the stockroom, playable online.

**Depends on:** WP-20, WP-21, WP-22. **Milestone:** M2. **Size:** M.

**Read first:** Resources and base, and Town locations in the plan.

**Out of scope:** the count at dawn, using supplies, zombies waiting in the places (WP-09); lockers (WP-10); the other three places (WP-23).

**Acceptance criteria:**

- Each place mainly gives what its row in the plan says, and differently each match.
- Every search spot and every find can be reached.
- Searching a place takes 2-3 minutes, and places are a 30-60 second walk away.
- Works online: everyone agrees on what was searched and where things lie, and nobody learns what is hidden or what someone else pocketed.

**Handover notes:**

- What each place gives is in `data/loot.json`, the kinds of item in `data/items.json`. `rules/loot.gd` deals them over the `Search*` marks.
- Hold E for 8 seconds at a spot. Small finds go straight into the finder's pockets, and only they are told what it was. Large ones, and what does not fit, land on the floor.
- **Secret, host only:** `GameServer._finds`. Clients know which kinds exist in the match, in shuffled order, but not where they are.
- `Level.supplies_in_stockroom()` counts what lies in the stockroom, for the count at dawn (WP-09). The area is `metadata/stockroom` in the map.
- Thin items sink about 2 cm into the floor, which the physics engine allows, so nothing should be thinner than 8 cm.
- Known gaps: the amounts are always for 4 players until a match has a clear start (WP-09); things dropped at a shelf land on the floor in front of it; the shelves look stocked although the stockroom starts empty; weapons are scarce until the police station exists (WP-23).
