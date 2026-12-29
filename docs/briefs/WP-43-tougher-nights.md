# WP-43: tougher zombies and bigger nights

**Goal:** Fights that a careless player loses. The owner found the first match too easy.

**Depends on:** WP-09. **Milestone:** M2. **Size:** S.

**Read first:** Night attack in the plan; the decision log entries of 2026-12-30.

**Out of scope:** the final look of the three types (WP-28), guns (WP-42).

**Acceptance criteria:**

- Runners outrun a walking player, but not a sprinting one. Brutes are not stopped by quick hits and tear down boards much faster.
- Players can tell the three apart by size and movement.
- Each night brings the plan's number of attackers, with more runners and brutes each day.
- 10 players against 40 attackers stay in sync and within the time of a tick.

**Handover notes:**

- Kinds and their numbers are in `data/attackers.json`; how many of each come is under `shares` in `data/match.json`. `poise` is how long a stagger must be before it does anything.
- Night 1 for 4 players: 15 attackers, was 9. Night 5: 35, was 21.
- Measured with a scripted fighter who only uses quick hits: beats 3 walkers with 83 health left, wins 2 of 6 fights against 3 walkers and 2 runners, and loses to a lone brute. Brutes need hard hits, shoves or a second player.
- Food in town for 4 players: 34, was 48. With the 6 at the start that is 40. Five nights take 20, the stockpile goal 20 and the food crisis 6, so nobody can have it all.
- Known gaps: people have not judged the difficulty. The kinds differ in size and movement only.
