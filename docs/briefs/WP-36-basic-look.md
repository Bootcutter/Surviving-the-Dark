# WP-36: basic textures and models

**Goal:** A simple first look for the town, the base and the figures, so the game is nicer to test in. It is not the final art, which still waits for M3.

**Depends on:** WP-21, and WP-22's branch, which it builds on. **Milestone:** M2. **Size:** M.

**Files you may change:** `art/`, `world/`, `maps/`, `tests/`.

**Out of scope:** the style guide (WP-24), animations beyond a simple stride (WP-25), final art (WP-26 to WP-35), bought or downloaded assets.

**Acceptance criteria:**

- Everything in the town and the base has a texture, and furniture, houses and cars can be recognised.
- What you see matches what you bump into. Layouts, walk times and sight lines are unchanged.
- The frame rate stays high while hosting. Report the number and the computer.

**Tests to add:** every look can be built and fits its collision box.

**Handover notes:**

- `look` on a block names a surface or a model in `world/objects/look.gd`. The collision box never changes. The town script picks the look by part name.
- Textures come from `art/tools/make_textures.js`. Things that move carry their texture; everything else shares one world grid.
- 110 pines were added in the yards. Only the trunk is solid. Walk times stay within 30 to 60 seconds.
- Measured while hosting the town with 40 attackers at 1920x1080 on an RTX 5080: about 200 frames per second, longest frame 6.5 ms. Not measured on a slower computer.
- Known gaps: arms do not grip the pipe or carried things exactly, and everyone has the same body (WP-25, WP-26). Roofs reach above their collision box.
