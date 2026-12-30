# WP-48: character cards

**Goal:** Players choose who they are from cards with the owner's portraits, or take a random one. Asked for by the owner on 2026-12-29 and 2026-12-30.

**Depends on:** WP-42. **Milestone:** M2. **Size:** M.

**Read first:** [the character list](../characters.md).

**Out of scope:** names and backstories (written separately), secret abilities (WP-11), skills (WP-46), bodies that match the portraits closely (WP-26).

**Acceptance criteria:**

- You are dealt 3 cards that only you see, and choose one or take a random one. Everyone then sees who you are.
- Nobody plays the same character at the same time, and nobody comes back as someone who died in this match, unless all 10 are used up.
- Before the bell you can ask for new cards. Whoever has not chosen 45 seconds after the bell gets a random one.
- Every trait that is not marked "Not in the game yet" on its card works.
- All numbers and card texts are in `data/characters.json`.

**Handover notes:**

- A trait named after a number in `data/player.json` multiplies it, on the host and in the player's own prediction. The others are looked up with `Player.factor()` or `Player.traits`. `cards_dealt` can be set to 10 to try everyone out.
- The rifle now spreads by up to 1.4 degrees, so that the hunter has an edge.
- The teacher has no traits yet, because teaching needs skill books and the weakness alone would be unfair.
- Bodies: 4 models for 10 characters, told apart by clothes and build. Closer likenesses need more free models, which the owner must approve.
