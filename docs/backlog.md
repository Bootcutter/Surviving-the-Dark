# Backlog

What we work on, in order. The [production plan](production-plan.md) is the baseline: it holds the vision, mechanics, milestones and the full acceptance criteria of WP-01 to WP-18. This file holds status, order, and everything added or changed since.

**Current milestone:** M1 Online first-person test. It closes when the engine test passes and the engine is confirmed.

## Work packages

Take the first item marked Ready, unless the owner picks another.

| ID | Milestone | Work | Depends on | Status |
| --- | --- | --- | --- | --- |
| WP-01 | M0 | [Project setup, tests, automatic check](briefs/WP-01-project-setup.md) | None | Done |
| WP-02 | M1 | [First-person movement and interaction](briefs/WP-02-first-person-movement.md) | WP-01 | Done; feel approved by the owner 2026-12-29 |
| WP-03 | M1 | [Hosting, joining and sync](briefs/WP-03-hosting-and-sync.md) | WP-02 | Done; accepted by the owner 2026-12-29 |
| WP-04 | M1 | [One attacker type, melee, damage, revive](briefs/WP-04-first-attacker.md) | WP-03 | Review: waiting for the owner to judge how fighting feels |
| WP-05 | M1 | Automated test clients for load and stability | WP-03 | Partly built in WP-03; the 60-minute run is left |
| WP-06 | M2 | [Rules core: stock, day cycle, crises, win logic](briefs/WP-06-rules-core.md) | WP-01 | Ready |
| WP-07 | M2 | Data schemas and content validator | WP-06 | Waiting |
| WP-08 | M2 | Grey-box base, 3 locations, item placement. **Changed:** build the small map, for about 4 players | WP-02 | Ready |
| WP-09 | M2 | Base jobs, warmth, food, night waves | WP-04, WP-06, WP-08 | Waiting |
| WP-10 | M3 | Roles, secret goals, lockers, end screen | WP-06, WP-07, WP-09 | Waiting |
| WP-11 | M3 | Betrayer actions and evidence | WP-10 | Waiting |
| WP-12 | M3 | Proximity voice, meeting bell, exile vote | WP-03, WP-10 | Waiting |
| WP-13 | M4 | NPC movement, jobs, traits, witnessing, trust | WP-07, WP-09 | Waiting |
| WP-14 | M4 | Morale, theft, desertion, riots | WP-13 | Waiting |
| WP-15 | M4 | Event system and first 12 events | WP-07, WP-13 | Waiting |
| WP-16 | M5 | Art direction, audio and tutorial | M3 passed, WP-15 | Waiting |
| WP-17 | M6 | Remaining content and balance passes | WP-11, WP-14, WP-15, WP-16 | Waiting |
| WP-18 | M7 | Reconnect, settings, accessibility, release build | WP-10, WP-12 | Waiting |
| WP-19 | After the small map is fun | Medium and large maps (owner's decision, 2026-12-29) | WP-08, M3 passed | Waiting |

## Proposed

Not approved yet. Nothing here is built until the owner accepts it; it then gets a WP number and a place above.

| Proposal | Why | From |
| --- | --- | --- |
| Shareable Windows build | Friends need the project folder and Godot today, which makes playtests hard to arrange. Suggested place: before M1 closes | Claude, 2026-12-29 |
| Agree the minimum PC | The M1 engine test needs 60 frames per second on an agreed minimum PC, and none has been chosen | Claude, 2026-12-29 |
| Joining over the internet without router setup | Hosts must forward a port today. Needs a relay or a platform such as Steam, which may cost money | Claude, 2026-12-29 |

## Milestone gates still open

- **M0:** the owner reviews the open decisions in the [decision log](decision-log.md).
- **M1:** WP-03 to WP-05 accepted; the engine test passes with 10 players, 8 simple NPCs and 40 attackers; the engine is confirmed; people have tested it together.

## How we work

1. **New or changed features start here.** When the owner asks for one, add it with its reason, dependencies and suggested milestone, and say what it affects. A request to build it counts as acceptance. An idea being discussed goes under Proposed.
2. **Changes to an existing package** are marked **Changed** in its row, with the date and reason in the decision log. If a change alters the plan's mechanics or scope, update the plan in the same commit.
3. **Before starting,** check the dependencies, write a brief from the [template](briefs/TEMPLATE.md), and set the status to In progress.
4. **One package, one branch,** named after it, such as `wp-04-first-attacker`.
5. **When finished,** meet the plan's definition of done, fill in the handover notes and set the status to Review. It becomes Done, and is merged into `main`, when the acceptance criteria are met and the owner has accepted anything that depends on feel, looks or sound.
6. **Bugs** in finished work go to the top of the list as `BUG-01` and so on. Bugs in the current package are fixed there.
7. **A milestone closes** only when all of its exit criteria in the plan are met.

Statuses: Waiting (for dependencies), Ready, In progress, Review, Done.
