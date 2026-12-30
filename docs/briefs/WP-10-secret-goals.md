# WP-10: secret goals, first part

**Goal:** Everyone gets a secret goal, one of them may be a betrayer, and the end screen tells who wanted what and who won. The owner asked for 3 hidden missions and 1 betrayal mission first, and a way to look up your own (2026-12-30).

**Depends on:** WP-49. **Milestone:** M3. **Size:** L.

**Read first:** `docs/story/secret-goals.md` (pull request 2, not yet reviewed by the owner), and "Goals, roles and the betrayer" in the plan.

**Out of scope:** the other 12 hidden and 4 betrayal missions, lockers, exile and meetings, betrayer actions (WP-11).

**Acceptance criteria:**

- Betrayers are as many as in the plan: at 3 to 6 players one, from 7 two, in half of all matches unless the host chooses always or none.
- Only the host and the player know that player's goal, side and progress until the match is over. A test reads every message sent to every client.
- The note opens when the match starts, and later while N is held or the mouse is held on it in the inventory. It looks the same for loyal players and betrayers.
- All texts and numbers are in `data/secret_goals.json`. A new goal that uses facts we already measure needs no code.

**Handover notes:**

- `rules/secrets.gd` has the rules and no scene. `net/secret_keeper.gd` measures the facts in the world.
- To try one: `--secret=the_buyers` gives it to everyone, and "Betrayer: always" in the menu works even alone.
- The betrayer sees a sign at their hiding place, drawn only on their own screen. The host tells nobody else which place it is.
- With only 3 loyal goals, two players share one from 4 loyal players on.
- Someone who joins after the start is always loyal.
- Spoiled food does not count, for the hiding place either.
