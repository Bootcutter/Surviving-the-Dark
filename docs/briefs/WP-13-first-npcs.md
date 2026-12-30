# WP-13, first part: people in the base, and The Flock

**Goal:** A few NPCs live in the base from the start, more or fewer depending on the mission. In the new mission The Flock, enough of them must live through night 5. Asked for by the owner on 2026-12-30.

**Depends on:** WP-09, WP-49. **Milestone:** M2. **Size:** L.

**Out of scope:** trust, loyalty, hidden traits beyond "helps or not", witnessing, stealing, leaving the base, being led or examined, sending people away, and players hurting NPCs. The last one waits for [how a match ends](../ending-the-game.md).

**Acceptance criteria:**

- The mission sets how many there are: 2, or 4 to 8 in The Flock.
- They walk about, open inner doors and close them behind them, and stay in the base.
- They eat like everyone else. Half of them do one job a day if something is missing. Nobody is told who.
- They run from zombies they see. Zombies hunt them as they hunt players. They can be hurt, treated in the sick bay, and killed.
- Numbers, names and texts are in `data/npcs.json`.

**Handover notes:**

- The names and remarks are drafts from `docs/story/people.md` (pull request 2), which the owner has not reviewed.
- For one player The Flock starts with 4 people, so that it can be tried alone. The story draft had 8 whatever the size of the group.
- Helpers use up supplies without asking: food at dusk if meals are missing, fuel if the generator has stopped, and one part a day for an opening below 60%.
- NPCs do not freeze yet, do not lie down in the beds, and cannot be stopped or told what to do.
- An NPC passes through an open inner door instead of around it, because they got caught on it.
- With The Flock, 10 players and 40 zombies, a host tick took about 3 ms on average, but the slowest took 19 and 22 ms in two runs. The limit is 16.7 ms, so look at this before adding more people.
- The balance is not tested by people. Nobody knows yet if keeping 6 of 8 alive is hard.
