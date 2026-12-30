# WP-41: spoiled food

**Goal:** Food that looks fine but is not, so that a bad meal can be a mistake or a betrayal.

**Depends on:** WP-40. **Milestone:** M2. **Size:** S.

**Read first:** Spoiled food and Betrayer actions in the plan.

**Out of scope:** food that spoils over time.

**Acceptance criteria:**

- Some of the food in town is spoiled, differently each match. Only the one who has it can tell, in the inventory screen.
- Cooked, it feeds nobody, makes people sick and lowers morale. The number of cooked meals does not give it away beforehand.
- In the crate, each one ruins one good item, and nobody can tell who put it in.
- The count at dawn says how much spoiled food is in the stockroom, but not which.
- No other client is told that a thing is spoiled.

**Handover notes:**

- `Item.spoiled` is known to the host. A client is told only about what its own player has, in the `INVENTORY` message, and forgets it when the thing leaves their hands.
- `spoiled_share` in `data/loot.json` (20% of the food in town), `spoiled_food` in `data/match.json` (2 morale for each sick person, or once for a spoiled crate) and `bad_meal` in `data/effects.json` (30 health).
- Meals cooked from spoiled food are counted as meals until they are eaten. The truth comes out at dawn.
- Known gaps: finding food does not hint that it is spoiled; you have to look in the inventory (Tab), where it says "smells off". There is no lasting sickness to nurse yet (WP-44).
