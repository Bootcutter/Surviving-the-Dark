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
2. Done: realistic furniture and equipment from Poly Haven and people from Microsoft Rocketbox; zombies from the same people; a crowbar instead of the pipe.
3. Done: the Kenney files are gone from the game.

**Handover notes:**

- `art/tools/make_realistic.gd` slims models to a triangle budget and shrinks textures. Its header says how to run it.
- `Person` is the body that survivors and zombies share: four kinds, a coat colour, and arms that can be pointed. `person.gdshader` does the coat, dirt, grey skin and blood.
- Zombies far away or out of view are posed less often. Without that, 40 of them cut the frame rate from about 200 to 116.
- Measured while hosting the town with 40 zombies at 1920x1080 on an RTX 5080: about 200 frames per second, longest frame 9.8 ms. Not measured on a slower computer.
- Known gaps: walking while crouched is built from the normal walk and looks a little stiff; the people have no winter coats, only darker clothes; trees and houses are still our own simple models.
