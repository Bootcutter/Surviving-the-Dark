# WP-04: first attacker, melee, damage and revive

**Goal:** Players can fight one kind of attacker together, get hurt, go down and be helped up.

**Depends on:** WP-03. **Milestone:** M1. **Size:** L.

**Read first:** Combat, Meetings, exile and death, and Engine choice in the plan.

**Files you may change:** `world/`, `net/`, `data/`, `maps/test_room.tscn`, `ui/hud.*`, `tests/`, `load_test.ps1`.

**Out of scope:** more attacker types, guns, night waves, noise and breaking barricades (WP-09), bodies with clues (WP-11), final art and sound.

**Acceptance criteria:**

- Light attack, heavy attack and shove. No fighting while carrying a large item. Friendly fire is on.
- Attackers are slow alone and dangerous in groups.
- A downed player can be revived for 45 seconds, then dies. Until there is a day cycle, a dead player returns after a short wait instead of at dawn.
- 40 attackers meet the M1 engine test with 10 clients.

**Tests to add:** each attack, damage, going down, reviving, dying and returning, walls blocking hits, hits under network delay, many attackers seen by every client.

**Handover notes:**
