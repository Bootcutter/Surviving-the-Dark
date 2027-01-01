# Decision log

Newest entries override the production plan. Add a date, the decision, and who made it.

## Decided by the owner

| Decision | Note |
| --- | --- |
| 3D, first person, real time, multiplayer | Replaced the first draft, which used timed phases |
| Not a copy of the board game | Inspiration only |
| Supports at least 10 players | The plan designs and tests for 10 as the version 1 maximum |
| Betrayer can be possible or guaranteed | Alongside a shared goal and secret personal goals |
| Players scavenge outside the base, defend it and build defences | Locations such as a petrol station, school and market |
| Helping strangers can turn out well or badly | A rescued person may be a helper or a freeloader |
| Colony morale matters | NPC acts should mostly result from player actions |
| Small, medium and large maps, starting with small (2026-12-29) | The small map is designed for about 4 players. The plan describes one town |
| Repository: github.com/Bootcutter/Surviving-the-Dark (2026-12-29) | Public |
| Work runs from a backlog based on the production plan (2026-12-29) | See [backlog](backlog.md). New and changed features go there first |
| Town, places, characters, animation and texture work get their own packages (2026-12-29) | WP-20 to WP-35, split out of WP-08 and WP-16. The plan's rule stands: no final art before M3 passes |
| Licensed asset packs are fine for buildings, props and textures; characters are made for this game (2026-12-29) | Adjusted to our style guide. Nothing is bought without asking the owner |
| Basic textures and models come before the first three places (2026-12-29) | WP-36, a simple first pass made by our own scripts. The plan's rule on final art stands |
| Use free libraries for models and textures (2026-12-29) | WP-37, asked for by the owner after seeing WP-36. Only packs whose licence allows public redistribution |
| The look is dark, serious survival, not cartoonish or humorous (2026-12-29) | Said after seeing WP-37. Dusk, fog, snow, worn surfaces, normal body proportions. Replaces "stylised, low detail" as the direction for WP-24 |
| The attackers are zombies (2026-12-29) | Made from the same realistic people as the survivors. Replaces the "Infected" placeholder |
| The base has boarded openings that zombies can break through, and a few sturdy doors that only players can open and nothing can break (2026-12-29) | WP-39. Zombies should not camp the sturdy doors, so players keep a couple of ways out to town. Changes the plan's 6 equal entrances: now 6 boarded openings and 3 sturdy doors |
| Rough win rate targets for all missions (2026-12-30) | Replace the 50–60% in the plan for co-op matches. No betrayer: easy 70%, hard 40%. With a betrayer, easy: 50% loyal win, 30% betrayer win, 20% full loss. Hard: 30%, 30% and 40%. The owner notes that matches with a betrayer are hard to measure |

| The first playable match is a good base to start evaluating (2026-12-30) | WP-08, WP-09 and WP-39 went into `main` |
| Supplies must be clearer: shelves instead of the floor, a board with the daily crisis by the crate, and dragging from the inventory into the crate (2026-12-30) | WP-40. Comes before roles (WP-10) |
| Spoiled food feeds nobody, can make people sick and lowers morale (2026-12-30) | WP-41. It can be dumped in the crate, on purpose or by mistake |
| Some finds are worn or slung: warm clothes, a helmet, a rifle on a sling (2026-12-30) | WP-42. Adds worn slots to the plan's 4 pockets and one carried item |
| The first match was too easy: some zombies must be faster, some sturdier, and more must come at night (2026-12-30) | WP-43. Raises the plan's numbers: from 6 + 3 × day to 10 + 5 × day, for 4 players |
| Events happen in the 3D world as much as possible, not in popups, take cues from the board game's mood, and differ from the crises (2026-12-29) | WP-15. The originality rule stands |
| Events come in chains: some need earlier ones and bring back the same people (2026-12-29) | WP-13 and WP-15 |
| All 30 events in the [event list](events.md) stay, built in steps, but the other parts of the game come first (2026-12-29) | WP-15 is on hold until the owner brings events up again |
| Food must be scarcer, at 1 per person in the base each night, with half rations as a way out (2026-12-29) | The rule of 1 per person existed, but there was too much food in town, so WP-43 cuts that. Half rations are WP-45 |
| Someone may stay home by day, with enough useful work there (2026-12-30) | WP-44. Asked by the owner as a question; staying home is a choice, not a fixed role |
| Places must differ clearly in what they hold (2026-12-29) | Market: food. Petrol station: fuel and parts. School: medicine. Weapons mainly at the police station, once it is built (WP-23) |
| Skills are found as books, mostly at the school, and read at the base (2026-12-29) | WP-46. Small bonuses, 2 for each player in a match |
| Players choose from character cards with different skills, or take a random one (2026-12-29) | WP-10. The number of cards and the strengths and weaknesses are suggestions |
| Traits and balance numbers must be configurable, not hardcoded, so they are easy to tune and allow difficulty levels (2026-12-30) | A standing rule in `CLAUDE.md`. Difficulty levels are WP-47 |
| The 10 characters have their own strengths and weaknesses, and look a little like the owner's portraits (2026-12-30) | WP-10 and WP-26; see the [character list](characters.md) |
| A betrayer may get a secret ability that fits their character (2026-12-30) | WP-11; the abilities in the character list are suggestions |
| The group's mission is chosen or drawn at the start, and its story and winning rules are shown in the base (2026-12-30) | WP-49 |
| Matches start with a few NPCs, and how many depends on the mission (2026-12-30) | A first version of WP-13, after WP-49 and WP-10 |
| Characters have names and backstories, and items have descriptions (2026-12-30) | Written separately, then added to `data/` |
| This version is a prototype. Its design will probably move to a friend's Godot project, which is further along on engine, textures and animation (2026-12-30) | [game-design.md](game-design.md) records every mechanic, how it is built and why. Art, animation and engine work waits |
| Pistols are an item. The police officer starts with one and a few shots, instead of extra weapon damage (2026-12-30) | WP-50. The owner worded the change to the officer as "maybe" |
| More characters: a tough firefighter and a vagabond who resists the cold (2026-12-30) | WP-50. Their weaknesses are not decided |
| New items to find: backpack, bolt cutters, binoculars, alarm clock, guitar, padlock, diary page, torch, batteries, baseball bat, knitted cap, ammunition. Locked doors that can be broken, slowly and loudly. Some insides are dark by day (2026-12-30) | WP-51 to WP-54 |
| The host chooses how characters are given out: open pick, 1 of 3 cards, or fully random (2026-12-30) | WP-50 |
| Betrayers can weaken boards (2026-12-30) | Already in the plan as loosening a barricade; WP-11 now says how it works |
| Characters, events, crises, missions and the starting screen with options and hosting go into the friend's game first; more is decided after that (2026-12-30) | MG-01 to MG-05 in the [backlog](backlog.md). The friend's roles become our characters |
| The merge happens on a branch of its own, also on the friend's GitHub (2026-12-30) | `merge-surviving-the-dark` |
| The merged game uses the owner's Midjourney pictures, but not our textures (2026-12-30) | Portraits, menu and item pictures. The friend's models and textures stay |
| Our town and base become an extra map in the friend's game, made with the friend's models and textures (2026-12-30) | Asked for by the owner, so that our missions have places for boarding up, dropping off and cooking. The friend's maps stay as they are. Chosen by Claude and open to change: the name Bus Depot, that only cooked meals feed people there, 6 s a can, and racks anyone may take from |
| The merged game is the board game version: short, social deduction, a clear goal. The friend's longer game can be another mode later (2026-12-31) | The test for what belongs in that branch, see the [backlog](backlog.md) |
| Merged game: food is a resource for the camp and cannot be eaten by day. Too many systems were hard to balance (2026-12-31) | MG-11. No food meter and no health lost to hunger, only morale |
| Merged game: a vote on extra, normal or rationed food replaces the vote on who eats (2026-12-31) | MG-11. Starting numbers were shown to the owner but not approved one by one |
| Merged game: one system for events, ours, that also covers what the friend's game did outside it. Infection, sickness and skill books stay (2026-12-31) | MG-12 |
| Merged game: nobody sleeps through the night. Evening, night and morning are for planning and talking at the base (2026-12-31) | MG-13 |
| No waves at night; the zombies are more active in their place (2026-12-31) | MG-13, in the merged game. The owner was "not sure about the waves". Our own game still has 3 waves a night |
| Merged game: upgrades may stay if balanced for a short game. Beds are no hard limit: someone without a bed costs morale. The kitchen could cook faster (2026-12-31) | MG-14. Beds are built with proposed numbers, the kitchen is not |
| Merged game: a day is like a turn in a board game. The first dawn starts the mission, every dawn a crisis, and the crisis is settled about 30 seconds into dusk (2026-12-31) | MG-15. The lengths of day and dusk are Claude's suggestion |
| Merged game: votes are not automatic. Anyone can start one by day or at dusk, and it takes effect when dusk ends (2026-12-31) | MG-15 |
| Merged game: voting happens at a station in the base, not from anywhere, and a board there shows the crisis and the main mission (2026-12-31) | MG-18 |
| Merged game: at most one or two packs exist in a match, a pack adds at most 2 places, and zombies never drop anything a crisis or the mission needs, unless it is a special mission (2026-12-31) | MG-19 |
| Merged game: it must stay possible for a mission to last longer, such as 10 days (2026-12-31) | MG-20 |
| Merged game: morale changes by fixed amounts for the whole group, not for each person. A night where somebody starves costs about 20, and deaths and events cost morale too (2027-01-01) | MG-21 |
| Merged game: the friend's game supplies the engine, and our own design decides the gameplay (2027-01-01) | Direction for all MG packages; differences listed in MG-22 |
| Merged game: the framework of the basic loop first, then more events, items and missions, then balance (2027-01-01) | MG-23 waits |
| Merged game: permanent death, as in our own game, in place of waking up in the base (2027-01-01) | MG-09 |
| Merged game: letting a stranger in is an event, handled when it happens, not a vote (2026-12-31) | MG-15 |
| Merged game: NPCs never go outside the base. They help inside and do not gather (2026-12-31) | MG-15 |
| Merged game: the core gameplay loop comes first, mission specifics later (2026-12-31) | MG-17 is on hold |

## Open

Work continues on the recommendation until the owner decides.

| Question | Current recommendation |
| --- | --- |
| Engine | Godot 4, with a pass/fail test in M1; Unreal 5 if it fails |
| How realistic | Grim and believable, but not photorealistic, which keeps Godot suitable. Photorealism would point to Unreal |
| Importance of guns | Rare and simple; mostly melee |
| Medium and large maps | Only the small map is in the first version until the small one is fun; sizes and player ranges to be set then |
| How a match ends after open betrayal | Not decided. See [the discussion](ending-the-game.md) |
| Proximity voice | Yes, from M3 |
| Solo mode | Practice only, no betrayer |
| Hosting | Player-hosted, plus a separate server for large groups |
| Game name | "Surviving the Dark", from the repository name, is used as the working title |
