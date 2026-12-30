# WP-50: pistols, two more characters, and how characters are given out

**Goal:** Pistols are an item, the police officer starts with one, a firefighter and a vagabond join the characters, and the host chooses between open pick, 1 of 3 and fully random. Asked for by the owner on 2026-12-30.

**Depends on:** WP-48. **Milestone:** M2. **Size:** M.

**Out of scope:** the 10 further character ideas, portraits for the two new ones, unlocks.

**Acceptance criteria:**

- A pistol fits in a pocket, so nobody knows about it until it is drawn. Others then see it.
- The police officer has a pistol with 6 shots from the start, once in a match, whoever plays them.
- The firefighter takes a quarter less damage and is a little slower. The cold bites the vagabond half as fast.
- In open pick everyone sees all characters, and one is gone when someone confirms it. In fully random nobody chooses.

**Handover notes:**

- The officer's pistol replaces both damage bonuses. The owner only said "not more damage with ranged", and worded it as "maybe".
- The pistol from the start does not count as "found" for Packed for the Road.
- The firefighter's weakness, both backstories and the damage numbers are ours. The vagabond's weakness needs NPC trust and does nothing yet, so for now they are stronger than the others.
- One pistol lies in the market, and rounds for it in the market and the petrol station. They belong at the police station once it is built (WP-23).
- `traits.starts_with` in `data/characters.json` can give any character any item.
