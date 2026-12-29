# WP-09: a full day and night

**Goal:** A co-op match in the town that can be won and lost online: base jobs, warmth, food and night attacks.

**Depends on:** WP-04, WP-06, WP-08, WP-39. **Milestone:** M2. **Size:** L.

**Read first:** Core loop, and Resources and base in the plan.

**Out of scope:** roles and lockers (WP-10), sabotage (WP-11), the meeting bell (WP-12), strangers (WP-13), more morale causes (WP-14), the final light (WP-35).

**Acceptance criteria:**

- A full co-op match can be won and lost online.
- Scaling is tested at 4, 7 and 10 players.

**Handover notes:**

- `net/match_host.gd` connects `MatchRules` to the host's world. The bell in the hall starts the match, for as many players as are there. Clients get one `MATCH` message with everything that is public; never put the true stock or the contents of the crate in it.
- Jobs use what you carry: `data/jobs.json` says what each needs, `rules/jobs.gd` answers for host and clients alike.
- Warmth is in `data/warmth.json`, night waves in `data/night.json`, what failed crises do in `data/effects.json`.
- At dawn, zombies from the night walk off and vanish once nobody is within 30 m. Zombies in the town wait at the `Lurk*` marks and are topped up each dawn.
- To try a match quickly: `play.cmd --speed=6`. For tests: `--start`, and `load_test.ps1 -HostOptions`.
- Choices the plan leaves open: when everyone is dead at once, the match is lost; the generator starts with fuel for day 1; one spare part mends half of the boards; the radio at the base stands in for the mast in the "deliver parts" goal.
- Fixed on the way: with more than 20 items coming to rest at once, clients saw some of them a few centimetres off.
- Known gaps: the balance is untested by people, and tests only show that nights bring the right numbers and that both endings work. A new match needs leaving and hosting again. "Shelter five strangers" waits for WP-13. Noise does not draw more zombies yet. Scripted players in the town need about 19 small position corrections a minute at 150 ms each way, against 6 in the test room.
