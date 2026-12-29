# WP-37: free models and textures

**Goal:** Use free CC0 packs in place of the script-made look from WP-36. Still not the final art.

**Depends on:** WP-36. **Milestone:** M2. **Size:** M.

**Files you may change:** `art/`, `world/`, `maps/`, `tests/`.

**Acceptance criteria:**

- Every file has a known licence that allows sharing it in this public repository, listed in `art/README.md`.
- What you see matches what you bump into. Layouts, walk times and sight lines are unchanged.
- The frame rate stays high while hosting.

**Handover notes:**

- `look.gd` stretches a pack model to exactly fill a block's collision box, or repeats it along a long one. `flipped` turns furniture to face the room; the town script sets it.
- Shelves get a wooden back, because the pack's shelf is open and the stockroom must hide what someone does.
- `puppet.gd` plays the pack's idle and run, and points arms and legs itself for the pipe, carrying, crouching and strikes. The pack has no crouch or walk; WP-25 can replace this.
- Attackers keep our own figure until the owner decides what the threat is. The survivors pack also has two zombie skins.
- The nature pack was downloaded but nothing in it was needed.
- Measured while hosting the town with 40 attackers and one other player at 1920x1080 on an RTX 5080: about 200 frames per second, longest frame 6.7 ms. Not measured on a slower computer.
- Known gaps: tree trunks look a little wider than what you bump into, and the summer-dressed survivors do not suit the snow.
