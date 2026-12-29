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

**Handover notes:** Damage, timing and reach are in `data/combat.json` and `data/attackers.json`. The test room keeps 4 attackers alive; `play.cmd --attackers=40` changes that. A strike hits an attacker where the player saw it, up to half a second ago. Tests are in `tests/unit/test_combat.gd`.

**Engine test so far (2026-12-29, owner's PC with an RTX 5080):** 10 players and 48 attackers, 8 of them standing in for NPCs.

- With 150 ms each way and 2% loss: in sync, 2.5 ms average and 3.1 ms slowest server tick of the 16.7 ms available, about 1.1 Mbit/s server upload before UDP/IP headers.
- Hosting and drawing the game at 1920x1080 on one computer, without added delay: about 200 frames per second, longest frame 6.2 ms.

**Known gaps:** not measured on a minimum PC, because none is agreed; grey-box art and one small room; no sound; attackers stop at closed doors (WP-09); bodies leave no clues (WP-11); players and attackers do not block each other's way.
