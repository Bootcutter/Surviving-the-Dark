# WP-49: missions

**Goal:** The host chooses the group's mission or draws one, and everyone can read its story and how to win on a board in the base. Asked for by the owner on 2026-12-30.

**Depends on:** WP-48. **Milestone:** M2. **Size:** M.

**Read first:** the mission texts in `docs/story/missions.md` (pull request 2, not yet reviewed by the owner).

**Out of scope:** missions that need NPCs (The Flock, Five Beds, Room for Five), Three Fires, and starting NPCs (WP-13).

**Acceptance criteria:**

- The menu lists the missions that are ready, with a random one at the top.
- The story, the way to win and the house rules can be read by the bell before the match starts, with the right numbers for the players who are there.
- All texts and numbers are in `data/group_goals.json` and `data/house_rules.json`.
- The game ends with the mission's own closing line.

**Handover notes:**

- `{names}` in a text are filled in from the mission's own numbers by `MatchRules.describe_goal()`.
- The stockpile mission now needs 14 food and 8 fuel instead of 20 and 10, and cannot be won before night 3 (`earliest_night`). Before, it could be won after one good day but hardly at the end.
- Also done here: names and backstories on the character screen, item descriptions in the inventory, and a new character screen after the owner lost the mouse pointer on it. The cause was a click beside the cards, which grabbed the mouse for looking around.
