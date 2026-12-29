# WP-21: base layout

**Goal:** The inside of the base in plain shapes: rooms, doors, furniture and a spot for every job.

**Depends on:** WP-20. **Milestone:** M2. **Size:** M.

**Read first:** Resources and base, Betrayer actions and Meetings in the plan.

**Files you may change:** `maps/`, `tests/`.

**Out of scope:** making the jobs work (WP-09), stock and lockers that hold things (WP-06, WP-10), final art.

**Acceptance criteria:**

- One player cannot watch every entrance or the whole stockroom.
- Every base job in the plan has its spot.
- 6 entrances.

**Tests to add:** sight lines from anywhere inside, every job spot reachable from every entrance.

**Handover notes:**

- The base is generated with the town: edit `maps/tools/small_town_layout.js`, then run `node maps/tools/small_town_layout.js`. Do not edit `small_town.tscn` by hand.
- Rooms: hall, stockroom, kitchen, generator, sleeping area, lockers, sick bay, tool room and two passages. Four of the doorways have doors.
- Job spots are the `Job*` marks: `JobCook`, `JobRefuel`, `JobTreat`, `JobTools`, `JobSleep`, `JobCrate`, `JobBell`, `JobRadio`, `JobStock0-2`, `JobLocker0-9` and `JobBarricade0-5`. They do nothing yet.
- With every door open, no spot sees more than 3 of the 6 entrances or more than 54% of the stockroom. The doorway between the hall and the sick bay sets the first number: moving it 1.3 m made 4 entrances visible.
- Layout tests share `tests/support/town_case.gd`.
