# WP-42: worn gear and slung weapons

**Goal:** Some finds are worn or slung instead of pocketed or carried. Asked for by the owner after the first playtest.

**Depends on:** WP-40. **Milestone:** M2. **Size:** M.

**Read first:** Player actions and Worn gear in the plan.

**Out of scope:** more weapons, sound, final looks (WP-26, WP-34), improving gear at the workbench (WP-44).

**Acceptance criteria:**

- Three slots: coat, helmet and sling. Picking gear up puts it on if the slot is free. In the inventory it can be put on, taken off and swapped.
- Everyone sees what others wear, also those who join late.
- A coat slows the cold and a helmet softens hits.
- The rifle can be fired through boards but not through walls, costs cartridges, and draws zombies. It is rare.
- Clients agree with the host on a slow line.

**Handover notes:**

- Gear has `wear` (body, head or shoulder) in `data/items.json`, with `warmth_factor`, `damage_factor` and `rounds`. Worn things have the place `WORN`, so everyone sees them. How many rounds are left is told only to the owner.
- `Q` takes the rifle in hand or slings it. It is a command, so it is predicted like movement. The click after the last round loads the next cartridges.
- `Combat.shoot` follows the bullet on the host, with zombies where the shooter saw them. A shot can kill a walker and draws up to 10 zombies within 70 m, and each shot adds one to that night. The numbers are in `data/combat.json` and `data/attackers.json`.
- In town for 4 players: 3 coats, 2 helmets, 1 rifle and 2 boxes of cartridges.
- The inventory pictures, start screen and joining picture are the owner's; see `art/README.md`.
- Known gaps: no sound, no aiming down the sights and no picture for cartridges. A coat is only a colour on other players.
