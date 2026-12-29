# WP-40: clear supplies in the base

**Goal:** A new player can see what goes where. Asked for by the owner after the first playtest.

**Depends on:** WP-09. **Milestone:** M2. **Size:** M.

**Read first:** Resources and base in the plan; the decision log entries of 2026-12-30.

**Out of scope:** spoiled food (WP-41), worn gear (WP-42), private lockers (WP-10).

**Acceptance criteria:**

- Every kind of supply has its own marked shelf, and the first stock stands on it. Nothing starts on the floor.
- One key press puts everything of that kind on its shelf.
- A board by the crate shows today's crisis, what it needs and how many things are in the crate, but not what they are.
- An inventory screen shows pockets and hands. Things can be dragged into the crate when you stand at it, and to the ground anywhere. The crate takes anything, also what it does not need.
- Others never learn what is in your pockets, or what you put in the crate from them.

**Tests to add:** shelves, moving things, the crate with wrong items, messages from too far away, secrecy.

**Handover notes:**

- `world/objects/rack.gd` is a shelf for one kind; `world/objects/notice_board.gd` shows public match state on a wall; `ui/inventory_screen.gd` is opened with Tab, or with E at the crate.
- Dragging sends a `MOVE` message, and the host checks everything: that you have the thing, are on your feet and stand at an open crate.
- The keys are listed on screen until the match starts, and again while the mouse is free (Esc).
- Places now differ more (4 players): market 28 food, petrol station fuel, parts and 2 weapons, school 8 medicine and only 4 food.
- Known gaps: things have names but no pictures in the inventory. You stand still while it is open, and the game goes on around you.
