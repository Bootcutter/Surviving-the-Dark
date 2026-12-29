# WP-39: boarded openings and sturdy doors

**Goal:** The owner asked for openings that are boarded up and that zombies can break through, and for a few sturdy doors that players can open but nothing can break, so zombies do not camp them and players keep a couple of ways out to town.

**Depends on:** WP-04, WP-21. **Milestone:** M2. **Size:** M.

**Read first:** Resources and base in the plan.

**Files you may change:** `maps/`, `world/`, `net/`, `data/`, `ui/`, `tests/`.

**Out of scope:** what boards cost, the day cycle and night waves (WP-06, WP-09), loosening boards as sabotage (WP-11), inner doors that break.

**Acceptance criteria:**

- Zombies on their way in attack the boards, and come through once they are gone.
- Zombies never stand at a closed sturdy door, and cannot open or break it.
- Every sturdy door leads out to town, on a different side of the base.
- Everyone sees the same boards, also someone who joins late.
- Players can board an opening up again.

**Handover notes:**

- Boarded openings: kitchen, generator room, hall (5 m wide), lockers, sick bay and sleeping area. Sturdy doors: west and east passages and the hall.
- `world/objects/boards.gd`: 6 planks that fall one by one. They block bodies but not sight, so both sides can hit each other through the gaps. The host keeps the exact health; clients are told how many planks are left.
- Hold E to board up: 10 seconds from nothing, free until WP-09. It refuses while someone stands in the opening.
- Routes: boards and sturdy doors are gaps in the walkable map, bridged by links. The link of a sturdy door only works while the door is open. The link of standing boards costs an extra 10 m, so zombies rather take a broken opening nearby.
- Until night waves exist (WP-09), 6 zombies in the town walk to the base one after another: `stand_in_raid` in `data/base.json`, `raid_seconds` in `GameServer`.
- Known gap: zombies still stop at closed inner doors, which they can neither open nor break.
