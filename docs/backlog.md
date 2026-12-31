# Backlog

What we work on, in order. The [production plan](production-plan.md) is the baseline: it holds the vision, mechanics, milestones and the full acceptance criteria of WP-01 to WP-18. This file holds status, order, and everything added or changed since.

**Current milestone:** M1 Online first-person test. It closes when the engine test passes and the engine is confirmed.

## Work packages

**Now (owner, 2026-12-30):** the first playable match (WP-08, WP-09, WP-39) is in `main` as a base to evaluate. What the owner found too easy or confusing in the first playtest comes before roles: WP-43, then WP-40, WP-41, WP-42 and WP-44. The proposals below still wait for the owner.

Take the first item marked Ready, unless the owner picks another.

| ID | Milestone | Work | Depends on | Status |
| --- | --- | --- | --- | --- |
| WP-01 | M0 | [Project setup, tests, automatic check](briefs/WP-01-project-setup.md) | None | Done |
| WP-02 | M1 | [First-person movement and interaction](briefs/WP-02-first-person-movement.md) | WP-01 | Done; feel approved by the owner 2026-12-29 |
| WP-03 | M1 | [Hosting, joining and sync](briefs/WP-03-hosting-and-sync.md) | WP-02 | Done; accepted by the owner 2026-12-29 |
| WP-04 | M1 | [One attacker type, melee, damage, revive](briefs/WP-04-first-attacker.md) | WP-03 | Done; accepted by the owner for now, 2026-12-29 |
| WP-05 | M1 | Automated test clients for load and stability | WP-03 | Partly built in WP-03; the 60-minute run is left |
| WP-06 | M2 | [Rules core: stock, day cycle, crises, win logic](briefs/WP-06-rules-core.md) | WP-01 | Done; no screen for it yet, that comes with WP-09 |
| WP-07 | M2 | Data schemas and content validator. **Changed:** the event schema must allow actions in the world as triggers, such as handing something over, leading someone out or ignoring them for a while, and not only a list of choices | WP-06 | Ready |
| WP-08 | M2 | [Put the small map together:](briefs/WP-08-supplies.md) item placement, walk times, playable online. **Changed:** for about 4 players; the building work moved to WP-20 to WP-22 | WP-20, WP-21, WP-22 | Done; accepted by the owner as a base to evaluate, 2026-12-30 |
| WP-09 | M2 | [Base jobs, warmth, food, night waves.](briefs/WP-09-day-and-night.md) **Changed:** breaking and mending boards moved to WP-39; here mending starts to cost parts, and the night waves replace WP-39's stand-in . **Night waves (2026-12-31):** the owner is not sure about them and wants the zombies more active in their place. Done in the merged game (MG-13), not here | WP-04, WP-06, WP-08, WP-39 | Done; accepted by the owner as a base to evaluate, 2026-12-30. Difficulty is not judged yet |
| WP-40 | M2 | [Clear supplies in the base.](briefs/WP-40-clear-supplies.md) A marked shelf for each kind of supply instead of the floor, a board by the crate with the crisis of the day, a board with the stock, and an inventory screen where you drag things into the crate | WP-09 | Review: waiting for the owner to try it |
| WP-41 | M2 | [Spoiled food.](briefs/WP-41-spoiled-food.md) Some food in town is spoiled. It feeds nobody, makes people sick, lowers morale and ruins the crate. Only someone who looks at it in their own inventory can tell | WP-40 | Review: waiting for the owner to try it |
| WP-42 | M2 | [Worn gear and slung weapons.](briefs/WP-42-worn-gear.md) Slots for a warm coat, a helmet and a weapon on a sling, all visible to others. Coats slow the cold, helmets soften hits, and a rare, loud rifle can be slung or fired | WP-40 | Review: waiting for the owner to try it |
| WP-43 | M2 | [Tougher zombies and bigger nights.](briefs/WP-43-tougher-nights.md) Runners are fast and frail, brutes slow and sturdy, and more zombies come each night. There is also less food in town: 34 instead of 48 for 4 players. Only basic looks; the final ones are WP-28 | WP-09 | Review: waiting for the owner to play a night |
| WP-44 | M2 | Work for those who stay home. Enough useful work by day for 1 or 2 people in a group of 4: reinforce boards beyond their normal strength, improve weapons and worn gear at the workbench, improve the generator so fuel lasts longer, and nurse people who are sick. Cooking, refuelling, treating wounds and boarding up exist already. Staying home stays a choice, and being home alone gives a betrayer an opening | WP-40, WP-41, WP-42 | Waiting |
| WP-48 | M2 | [Character cards.](briefs/WP-48-character-cards.md) The 10 characters of the [list](characters.md) with the owner's portraits: you are dealt 3, choose one or take a random one. Strengths and weaknesses that fit today's game work now. Taken out of WP-10, because the owner looked for it (2026-12-30) | WP-42 | Review: waiting for the owner to try it |
| WP-49 | M2 | [Missions](briefs/WP-49-missions.md). The host chooses the group's mission at the start, or draws a random one. Its story and what it takes to win are shown on a board in the base. Suggested by the owner: "protect the flock", which starts with many NPCs, of whom a number must live until day 5. Texts come from the mission list that is being written | WP-48 | Review: waiting for the owner to try it |
| WP-50 | M2 | [Pistols, two more characters and how characters are given out](briefs/WP-50-pistol-and-people.md) (owner, 2026-12-30). Pistols become an item. The police officer starts with one and a limited number of shots, instead of doing more damage with weapons. New: a firefighter who is tough, and a vagabond who resists the cold. Suggested by Claude, not confirmed: 6 shots; the firefighter walks slowly; NPCs trust the vagabond more slowly. The owner also has 10 more ideas to choose from, which are not part of this. **Added (owner, 2026-12-30):** the host chooses how characters are given out: open pick, 1 of 3 or fully random. Suggested: 1 of 3 is the default, and in open pick a character is gone once someone confirms it | WP-48 | Review: waiting for the owner to try it |
| WP-51 | M2 | [Locked doors](briefs/WP-51-locked-doors.md) (owner, 2026-12-30). Some places in town are locked. Bolt cutters open them; you can also break them, which takes time and makes a lot of noise. Suggested by Claude, not agreed: cutters are fast and quiet, better finds lie behind the locks, and a crowbar breaks doors faster than other weapons | WP-13 first version | Review: waiting for the owner to try it |
| WP-52 | M2 | Dark places, torch and batteries (owner, 2026-12-30), built together. Some insides are dark even by day, so a torch makes sense. Suggested, not agreed: the market's storeroom, a school basement and the petrol station's workshop; without light you search slower and see zombies late; batteries drain; zombies notice the light from further away; one torch is enough for a group that stays close | WP-51 | Waiting |
| WP-53 | M2 | Alarm clock and padlock (owner, 2026-12-30). The clock lures zombies to where it is left. A padlock locks a locker, a shelf or a door in town, also with someone inside: the owner's trap is to lock a player in, leave an alarm clock outside and run. Suggested, not agreed: whoever is locked in can break out slowly and loudly, bolt cutters open it from outside, everyone can see that a lock was cut, and the clock rings after a short delay | WP-51 | Waiting |
| WP-54 | M2 | More finds (owner, 2026-12-30): backpack, binoculars, guitar, diary page, baseball bat, knitted cap, ammunition. Suggested, not agreed: the backpack gives 2 more slots and shows how full it is; binoculars show from afar how many zombies are at a place; the guitar gives a little morale each evening; a diary page hints at where something is hidden; the bat hits harder than the crowbar but opens nothing; the cap slows the cold a little and takes the helmet's slot. Ammunition is already separate for rifle and pistol | WP-13 first version | Ready |
| WP-46 | M2 | Skill books. Found mostly at the school, carried home and read at the base, which takes time. Each gives one reader a small bonus, such as sprinting longer, boarding up faster, treating wounds better, or searching faster or more quietly (the last two are the owner's). At most 2 for each player in a match, and each book works once | WP-42 | Waiting |
| WP-45 | M2 | Half rations. Asked for by the owner: 1 food feeds 2 people, for a smaller loss of morale than going hungry. **Proposed numbers, not approved yet:** anyone can turn a sign by the cooking pot to "half rations", which everyone sees. Morale drops 1 per person on the first night and 2 per person on each further night in a row; whoever still gets nothing costs 5, as today | WP-41 | Waiting |
| WP-47 | M2 | Difficulty levels. The host picks easy, normal or hard for everyone. Suggested: normal is today's `data/`, and the others are small files that replace some of the numbers | WP-42 | Waiting |
| WP-10 | M3 | [Roles and secret goals](briefs/WP-10-secret-goals.md), lockers, end screen. The player characters moved to WP-48. **Changed (owner, 2026-12-30):** 15 hidden missions and 5 betrayal missions are written, but only 3 hidden and 1 betrayal are built first; the rest come later. Everyone can look up their own hidden mission at any time | WP-06, WP-07, WP-09 | Review: the first 3 + 1 are built and wait for the owner. Lockers and the other 16 are left |
| WP-11 | M3 | Betrayer actions and evidence. **Changed:** loosened boards still look whole but break sooner, and leave tool marks for whoever inspects them. Each character also gets a secret ability if its player is the betrayer: see the [character list](characters.md). The owner wants an ability for each character. Suggestion 40 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz) has the full table, with one for the firefighter, limits on the strongest ones and a building order; the details are not agreed | WP-10 | Waiting |
| WP-12 | M3 | Proximity voice, meeting bell, exile vote | WP-03, WP-10 | Waiting |
| WP-13 | M4 | **Changed (owner, 2026-12-30):** a [first version](briefs/WP-13-first-npcs.md) comes right after WP-10: a few NPCs live in the base from the start, more or fewer depending on the mission. NPC movement, jobs, traits, witnessing, trust. The owner confirmed on 2026-12-30: NPCs must be kept happy and partly follow their own will. The events also need NPCs who can be examined, led, held still and infected, and who keep their identity, looks and memory while away from the base | WP-07, WP-09 | Review: the first version is built, with The Flock, and waits for the owner to try it. Traits, witnessing and trust are left |
| WP-14 | M4 | Morale, theft, desertion, riots | WP-13 | Waiting |
| WP-15 | M4 | Event system and first 12 events. **Changed (owner, 2026-12-29):** events happen in the 3D world as much as possible, and are answered by what players do, not in popups. The 12 events marked First and Early in the [event list](events.md); the numbers in it are starting guesses. Events come in chains that bring back the same people. **On hold (owner, 2026-12-29):** do not start, even when the dependencies are done, until the owner brings events up again | WP-07, WP-13 | Waiting |
| WP-16 | M5 | Vertical slice: bring the final look together, audio and tutorial. **Changed:** the art work moved to WP-24 and WP-26 to WP-35 | M3 passed, WP-15, WP-26 to WP-32, WP-34, WP-35 | Waiting |
| WP-17 | M6 | Remaining content and balance passes. Includes the 18 events marked Later in the [event list](events.md) | WP-11, WP-14, WP-15, WP-16, WP-23, WP-33 | Waiting |
| WP-18 | M7 | Reconnect, settings, accessibility, release build | WP-10, WP-12 | Waiting |
| WP-19 | After the small map is fun | Medium and large maps (owner's decision, 2026-12-29) | WP-08, M3 passed | Waiting |

## Merge with the friend's game

The owner asked on 2026-12-30 to bring characters, events, crises, missions and the starting screen with options and hosting into the friend's game, and to see from there what else to add or change. The work is in the friend's private repository Winter-night, on the branch `merge-surviving-the-dark`. The friend's `main` is untouched. What was changed, how and why is written there, in `MERGE.md`, and in short in [game-design.md](game-design.md). The friend's art must not be copied into this public repository.

**What belongs in the merged game** (the owner, 2026-12-31): this branch is the board game version, a short game of social deduction with a clear goal. The friend's longer game can become a game mode of its own later. Test for anything that is added or kept: does it pay off within 5 days, does it give people something to argue about, and does it serve the goal?

| ID | Work | Status |
| --- | --- | --- |
| MG-01 | Characters instead of the friend's 6 roles: our 12, with portraits, dealt as 1 of 3, open pick or by chance | Review: waiting for the owner to play it |
| MG-02 | Missions: A Voice in the Static, The Long Count and The Flock, plus Hold Out, which is the friend's own rule. Morale comes along, because missions and crises need it | Review: waiting for the owner to play it |
| MG-03 | Our 6 crises, with a ruined item spoiling a good one | Review: waiting for the owner to play it |
| MG-04 | Event system with a first 6 events, all in the world and without popups: the voice, the one you sent away, Back on Thursday, a debt repaid, knocking after dark, and signs of a bite. This takes events off hold for the merge only; WP-15 here stays on hold | Review: waiting for the owner to play it |
| MG-05 | Starting screen: our pictures behind the friend's menu, and options for mission and characters, also between rounds | Review: waiting for the owner to play it |
| MG-06 | The other events of the [event list](events.md) | Waiting for the owner to try the first ones |
| MG-07 | Room for Five, once its text and rules are ready | Waiting |
| MG-08 | Secret abilities of the betrayer for the 6 characters that have no skill of the friend's: teacher, priest, runner, electrician, firefighter, vagabond | Waiting, see WP-11 |
| MG-09 | What happens when a player dies. For now as in the friend's game: you wake up in the camp with an empty bag | Not decided |
| MG-10 | Our town and base as an extra map in the friend's map selector, built from the friend's models and textures (the owner, 2026-12-30: "import our map as a third option but make it use his resources"). With the stations our missions need: openings to board up, racks to drop supplies off, a stove for cooking, crisis crate, radio, workbench, lockers and beds. The friend's own maps stay as they are | Built as "Bus Depot"; waiting for the owner to play it |
| MG-11 | Food is a shared resource: no food meter, no eating by day, one meal each at dinner, 5 morale for each one missing, and the cook eats two. With a vote on extra, normal or rationed food in place of the friend's vote on who eats | Built; waiting for the owner to play it. The amounts for extra food are Claude's |
| MG-12 | One event system: strangers at the gate and what those sent away do in the evening are events like the others, 11 in all. What happens at home is only told to those at home | Built; waiting for the owner to play it |
| MG-13 | Nights: nobody can sleep through them. Zombies are more active at night, without waves, a few at a time at the boards | Built; waiting for the owner to play it. Measured with a simulated player only |
| MG-14 | Upgrades (the friend's camp plans) balanced for a short game. The owner is not against them, "but it has to be balanced versus other things". See the proposed numbers below | Proposed numbers, not approved, not built |
| MG-15 | Votes belong to the evening (the owner, 2026-12-31: "votes and stuff like that should perhaps be handled not spontaneously but in the evening"). See the proposal below | Proposed, not approved, not built |
| MG-16 | Defending the base with the boards up (the owner, 2026-12-31: "how are players supposed to fight zombies if the boards are up?"). See the proposal below | Proposed, not approved, not built |

**MG-14, proposed numbers.** All of them are Claude's suggestions, except where it says the owner. Materials are the same ones that the crises, the boards and the missions need, so every upgrade is something to argue about.

| Upgrade | Now, in the friend's version | Proposed | Pays off when |
| --- | --- | --- | --- |
| Beds | 4 wood: 2 more strangers may come. A hard limit | Not a limit (the owner). The base starts with 8 beds, the owner's example. Each person without one costs 1 morale a night. 2 wood builds 1 bed. A stranger still gives +4 morale when let in and eats 1 food | The bed is built with 2 or more nights left |
| Kitchen | 2 wood, 1 part, 1 fuel: one more person eats when food runs out | Cooks faster (the owner's idea): 3 s a can in place of 6, the cook 1.5 s. Costs 1 wood and 1 part. **Open:** only Bus Depot has a stove, so it does nothing on the friend's maps | The cook's time is worth more than a mended board |
| Infirmary | 2 wood, 2 medicine: wounds treated at home do not reopen, medicine works 15 points better on a bite | Keep, but for 1 wood and 1 medicine | Two or more wounds are treated |
| Spikes | 5 wood: a zombie at the boards takes 2 damage every 4 s | 3 wood. Fewer zombies stand at the boards at once since MG-13 | Built by day 2 |
| Alarm wires | 2 parts, 1 wood: tells which side they beat on | 1 part, 1 wood. Worth more in a small group | Any night |
| All of them | +5 morale each when finished | +2, or building becomes the cheapest way to raise morale | |

Anyone can build all of these, as the owner wants for spikes and alarms. Each could be started by one person and finished by another, as now.

**MG-15, proposal: the day as one full turn.**

From the owner (2026-12-31): the day is like a full turn in a board game, but does not have to copy Dead of Winter. The first dawn starts the main mission and every dawn starts a crisis. The day is the main loop: gathering, repairing, cooking. Zombies get a bit more active when dusk starts. The owner leans towards settling the crisis 30 seconds into dusk, which leaves time to prepare for the night, and wants the checks of food and beds and the food vote to belong together.

**Votes (the owner, 2026-12-31, later the same day):** nothing is voted on by itself. Anyone can start a vote, such as to exile someone or to change the food, during the day or dusk. The result takes effect at the end of dusk. This replaces the fixed voting times that were proposed before.

Suggested by Claude, not approved: strangers use the same kind of vote. Everyone sees the count, not who voted for what. One exile vote a day. Without a food vote dinner is normal. A day stays 12 minutes.

| When | What |
| --- | --- |
| Dawn, 0:30 | New crisis, supplies counted, who goes where. The first dawn starts the main mission |
| Day, 7:00 (now 8:00) | Town and base jobs. Votes can be started. A warning one minute before dusk |
| Dusk, 2:30 (now 1:30) | Zombies get a bit more active. Last deliveries. At 0:30 the crisis is settled and everybody hears the result. Then argue, vote, cook, board up |
| End of dusk | In this order: exile, strangers, food, dinner, beds, and then the mission's supplies are counted |
| Night, 2:00 | Hold the boards, talk |
| End of the night | Morale at 0 ends the match, otherwise the mission is checked |

**What has to change for it, from the code:**

- Crate, dinner and report are settled in one go at nightfall and have to be split. The crate must refuse deliveries after 0:30, also from NPCs.
- Morale at 0 ends the match at once by day and at dusk. Only the end of the night should. Then a camp at 0 can still save itself before dawn.
- The bell opens a 45-second exile vote at once. It becomes a vote that stays open until the end of dusk, next to the ones for food and strangers. Strangers leave when dusk begins, and have to stay until it ends.
- The evening events come 8 to 45 seconds into dusk, and one steals food. Suggested: before 0:30.
- On Bus Depot only cooked meals feed people, and one cook makes 7 in 45 seconds. The food vote has to show raw cans too.
- Beds need MG-14.

What cannot wait is decided by whoever is there, without a vote: somebody met in town, and somebody who knocks at night with zombies behind them.

**How a match ends now, in the merged game**

| | Now |
| --- | --- |
| A Voice in the Static | Won at the end of the night after the last part is in, on any day. The night of the same day is enough |
| The Long Count | Won at the end of night 3, 4 or 5, after dinner. Empty cans do not count, nor do cooked meals |
| The Flock | Judged only after night 5 |
| Hold Out | Won after night 5 |
| Betrayer | Wins whenever the mission fails or morale reaches 0, on any day, also when exiled. Has no goal of their own |
| Loyal | Full win with the mission and their goal, half a win with only the mission |
| Exiled, loyal | The goal becomes 3 cans in their own bag at the end. A full win is still possible if the mission succeeds |
| Last night | Like any other. There is no sixth dawn. Morale at 0 loses even a finished mission |

**Not settled for the last night:**

- The Long Count and the radio can be won before day 5, so supplies have to be counted at every dusk from the first night that can win, not only on day 5. After dinner, or the camp counts food it is about to eat.
- Once they are counted, a betrayer has little left to do in the last night. Suggested: each opening that is down at the last dawn costs 5 morale, so that the base must be held.
- The rule that a betrayer needs day 3 and a goal of their own is from our game. The merged game has neither. The Buyers needs hiding places on every map. Suggested: day 3 first, the goal as a package of its own.
- Someone exiled on the last evening has 2 minutes, outside, to find 3 cans. Suggested: they keep the goal they had.
- An exiled betrayer still wins with a failed mission. Suggested: keep it, or an exile on day 1 ends their game.

**MG-16, proposal: fighting at the boards.** Suggested by Claude. In the merged game today a player inside can hit a zombie through standing boards (2.2 m reach, nothing checks for a wall in between), and the zombie cannot hit back. One blow pushes it off, and it forgets the boards for a while. Pistols cannot shoot through. Nobody would guess the first part, and it is free. Our own game was made for fighting through the gaps, in both directions.

1. Real gaps in the boards: see, hit and shoot through them, but not through walls. Zombies can hit back at anyone who stands close. So defending costs health, and mending needs someone to hold them off.
2. A zombie that has been hit through the gaps leaves the boards for about 30 seconds, so a defender earns quiet time to talk. A shot does it at once, and the noise brings others.

Going out through a steel door to clear them stays possible, as the bold way.

## World and art

Added at the owner's request on 2026-12-29. The plan allows no final art before the betrayal test (M3) passes, so this work comes in two parts. Everything is original: our own places, characters and look.

### Before the betrayal test: plain shapes that play well

| ID | Milestone | Work | Depends on | Size | Accepted when | Status |
| --- | --- | --- | --- | --- | --- | --- |
| WP-20 | M2 | [**Town layout.**](briefs/WP-20-town-layout.md) Streets, blocks, landmarks, shortcuts and hiding places for the small map, in plain shapes | WP-02 | M | Every place is a 30-60 second walk from the base; players can find their way without a map; some spots cannot be seen from the base | Done; accepted by the owner for now, 2026-12-29 |
| WP-21 | M2 | [**Base layout.**](briefs/WP-21-base-layout.md) Stockroom, kitchen, sleeping area, sick bay, generator, lockers, meeting bell and 6 entrances | WP-20 | M | One player cannot watch every entrance or the whole stockroom; every base job in the plan has its spot | Done; accepted by the owner for now, 2026-12-29 |
| WP-22 | M2 | [**First three places.**](briefs/WP-22-first-places.md) Petrol station, school and market, each with its own layout and risk | WP-20 | M | Each can be searched in 2-3 minutes and matches its row in the plan | Done; accepted by the owner for now, 2026-12-29 |
| WP-23 | M4 | **Other three places.** Pharmacy, police station and workshop | WP-22 | M | As WP-22; the police station has locked rooms that need parts or two players | Waiting |
| WP-24 | M2 | **Style guide.** One page on shapes, colours, light, materials and level of detail, with a few test images | None | S | Follows the owner's direction: dark, serious survival (WP-38 is the first example) | Ready |
| WP-25 | M2 | **Placeholder body and basic animations.** One simple jointed figure: walk, sprint, crouch, carry, search, repair, strike, fall, help up | WP-04 | M | From 15 m away, players can tell what someone is doing. The betrayal test needs this, because suspicion comes from what you saw | Waiting |
| WP-36 | M2 | [**Basic textures and models.**](briefs/WP-36-basic-look.md) A simple first look for the town, base and figures. Not the final art | WP-21 | M | Things can be recognised and match what you bump into; layouts and sight lines are unchanged; the frame rate stays high | Done; mostly replaced by WP-37 at the owner's request |
| WP-37 | M2 | [**Free models and textures.**](briefs/WP-37-free-packs.md) Replace the script-made look with free packs, licensed CC0 so they can be in our public repository. List every pack and its licence in `art/README.md`. Still not the final art | WP-36 | M | Things match what you bump into; layouts and sight lines are unchanged; the frame rate stays high; every file has a known licence | Done; the owner found the look too cartoonish, see WP-38 |
| WP-38 | M2 | [**Darker survival look.**](briefs/WP-38-dark-look.md) Dusk, fog, snowfall, dim lamps, worn surfaces and normal body proportions, then realistic free models. Still not the final art | WP-37 | M | Nothing looks like a toy; players can still find their way and see attackers; layouts are unchanged; the frame rate stays high | Done; accepted by the owner for now, 2026-12-29 |
| WP-39 | M2 | [**Boarded openings and sturdy doors.**](briefs/WP-39-base-openings.md) Zombies break through the boarded openings of the base. A few sturdy doors open for players only and cannot be broken, so zombies have no reason to wait there | WP-04, WP-21 | M | Zombies attack boards on their way in and never stand at a closed sturdy door; every sturdy door leads out to town; everyone sees the same boards; players can board an opening up again | Done; accepted by the owner as a base to evaluate, 2026-12-30 |

### After the betrayal test: the final look

| ID | Milestone | Work | Depends on | Size | Accepted when | Status |
| --- | --- | --- | --- | --- | --- | --- |
| WP-26 | M5 | **Player characters.** The 10 survivors in the [character list](characters.md), each a little like their portrait: age, hair, beard, clothes and one telling detail, not the same face. May need more free body models, which the owner must approve first | M3 passed, WP-24, WP-25 | L | Each can be told apart by outline alone, in the dark and in snow | Waiting |
| WP-27 | M5 | **NPC characters.** A mix of bodies, faces and clothes for up to 8 at once | M3 passed, WP-13, WP-24 | M | No two in a match look the same; looks do not give away a hidden trait | Waiting |
| WP-28 | M5 | **Attacker looks.** 3 types of zombie; the first basic ones came with WP-38 | M3 passed, WP-24 | M | Players can tell the types apart at night; 40 at once meet the frame rate target | Waiting |
| WP-29 | M5 | **Final animations.** Players, NPC jobs, early trait clues, sabotage, attackers | WP-25 to WP-28 | L | Repairing and sabotaging look alike from afar but differ up close | Waiting |
| WP-30 | M5 | **Textures and materials.** One shared set: snow, ice, brick, wood, metal, cloth | M3 passed, WP-24 | M | Everything uses the shared set; memory use fits the minimum PC | Waiting |
| WP-31 | M5 | **Building kit.** Walls, roofs, doors, windows and barricades that snap together | WP-30 | L | The base and every place can be built from it without changing their layout | Waiting |
| WP-32 | M5 | **Final look for the base and 2 places** | WP-21, WP-22, WP-31, WP-34 | L | The owner approves; walk times and sight lines are unchanged | Waiting |
| WP-33 | M6 | **Final look for the other 4 places and the streets** | WP-23, WP-32 | L | Same as WP-32 | Waiting |
| WP-34 | M5 | **Items and props.** Food, fuel, medicine, parts, weapons, furniture and clutter | WP-30 | M | Large items can be recognised in someone's hands from across the street | Waiting |
| WP-35 | M5 | **Weather and light.** Snowfall, wind, footprints, day turning to night, firelight | M3 passed, WP-09, WP-24 | M | Dusk is a clear warning; players still see enough to play at night | Waiting |

## Proposed

Not approved yet. The proposals from 2026-12-29 are **on hold** at the owner's request. Nothing here is built until the owner accepts it; it then gets a WP number and a place above.

| Proposal | Why | From |
| --- | --- | --- |
| Cold as a bigger mechanic | The owner thinks that "maybe cold should be a thing" (2026-12-30). Already built in WP-09: warmth falls outdoors, faster at dusk and night, you freeze at 0, coats help, and the base is not heated without fuel or on a cold night. Suggested on top: days with snowstorms, and cold hands that make searching and boarding slower before any damage. It should also be clearer in play, since the owner may not have noticed it | The owner and Claude, 2026-12-30 |
| More things to find | Ideas from Claude that the owner has not picked. **Police station:** walkie-talkies (two people talk at any distance), flare (scares zombies for a moment, and everyone sees it). **School:** sledge (two large things at once, but leaves tracks), fire axe (hits hard and tears down boards, takes both hands), wool blanket (keeps one person warm overnight), painkillers (ignore an injury for a while), sleeping pills (rest for a patient, or make someone sleep). **Market:** kitchen knife (weak, silent, easy to hide), thermos (warms once outdoors, can be shared), bottle of spirits (morale, wounds or a fire bottle), coffee (stay on watch without tiring). **A hunter's cabin, if one is added:** bear trap (stops one zombie or player) | Claude, 2026-12-30 |
| Hoarding is a risk | The owner's idea: events, crises and wounds can use up resources, so waiting until the last night with a stockpile is risky, and taking things early fills your inventory. Replaces an idea of having to hold something for three dawns. Details in suggestion 6 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed | The owner, 2026-12-30 |
| Hard versions of missions | The owner's idea: the first version of a mission is fairly easy, and winning it unlocks a hard one that needs more and punishes more. Belongs with Unlocks. Details in suggestion 29 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed | The owner, 2026-12-30 |
| Start supplies by mission | The owner's idea: what is in the base at the start depends on the mission, such as medicine in a mission that starts with sick NPCs. Amounts in suggestion 30 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed. Today only the food changes, with the number of NPCs | The owner, 2026-12-30 |
| Crises that matter more than the mission | The owner's idea: the daily crisis should sometimes have to come first. Possible ways: morale must be at a certain level to win, or low morale makes NPCs get sick, stop working or run away. Limits in suggestion 31 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed. Touches WP-14 | The owner, 2026-12-30 |
| Wounds and spreading sickness | The owner's idea: being hurt by zombies can wound you or make you sick, and sickness can spread and use up more food and medicine. Limits in suggestion 32 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed | The owner, 2026-12-30 |
| Win rate targets | The owner's rough targets for all missions, for balancing. No betrayer: easy 70%, hard 40%. With a betrayer: easy 50% loyal win, 30% betrayer win, 20% full loss; hard 30%, 30% and 40%. Hard to measure, since social skill matters. Belongs with WP-47. Suggestion 33 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz) compares them with simulations, and proposes that the game saves each match's result, which is not agreed | The owner, 2026-12-30 |
| The Buyers in two deliveries | Our proposal, not the owner's: the betrayer's goal is met with two separate deliveries instead of one stockpile. Suggestion 33 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed. Touches `data/secret_goals.json` | Rules review, 2026-12-30 |
| Harder when it goes too well | The owner's idea, not decided: when things go too well for the group, bad events get likelier or more zombies come. The owner asked whether that is bad game design. Suggestion 34 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed: a visible price for success instead of a hidden one, with a limit and an off switch, built after the first playtests | The owner, 2026-12-30 |
| Holster and sling | The owner asked whether a holster and a rifle sling are separate items that save an inventory slot. Suggestion 17 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed: a holster is an item that shows everyone that you have a gun and lets you draw faster, but no longer saves a pocket (changed by suggestion 38); the sling stays part of the rifle; the backpack uses the same shoulder place as the rifle. The last part affects the backpack in WP-54 | The owner, 2026-12-30 |
| Mission: repair the heater | The owner's idea: the group finds different repair materials and fuel, and until the heater works they keep warm with firewood, roughly 10 a night for 4 players. Firewood is easy to get, but takes time and is less efficient. Steps and numbers in suggestion 35 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed; its simulation says the mission is still far too hard with a betrayer. Open question for the owner: do other missions need firewood too? Belongs with WP-49 | The owner, 2026-12-30 |
| Larger or more places | The owner's idea: the places in town should perhaps be larger, so that one person can't finish one in a day, or there should be more of them. The owner points out that the town already has six places, and that three are not filled yet: the pharmacy, the police station and the workshop. The advice is to fill those (WP-23) before making any place bigger; whether WP-23 moves up in the order is for the owner to say. Suggestion 36 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed: 50% bigger places for 4 players, with a locked or dark section in each, and extra places for groups of 7 and 10. Fits with WP-51 and WP-52. Today a place takes 2 to 3 minutes to search, which a test checks | The owner, 2026-12-30 |
| Dangerous places and loud searching | The owner's idea: more zombies close to the places in town, and searching makes more sound, so being there is dangerous, and defending or sneaking takes time from searching. Suggestion 37 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed: a fast loud search, or a slow quiet one while crouching, and about 23 zombies in and around the places instead of 14. It suggests trying this before "Larger or more places", because both use up the same time | The owner, 2026-12-30 |
| Gear limits what you carry | The owner's idea: carrying equipment severely limits how much else you can carry, and the number of bags in a match is limited. Details in suggestion 38 of the [review of the rules](https://claude.ai/artifact/18jbBgHzjnCRjqhKnFpBBz), not agreed. Affects the backpack in WP-54 | The owner, 2026-12-30 |
| Character stats | The owner raised the question; the details are our suggestion, not agreed. Five visible stats from 1 to 5 on the character card, where 3 is today's normal: strength, speed, stamina, toughness and searching. About 8% per point, and the same total for every character. No dice or initiative, because the game is real time. The special abilities stay. The stats would feed the trait multipliers in `data/characters.json`. Touches WP-48 and WP-50. Open question for the owner: which stats to use | The owner, 2026-12-30 |
| Ending the game | How a match ends when someone betrays openly, and whether killing the betrayer saves it. The whole [discussion is saved](ending-the-game.md), and nothing in it is decided. Settle it before players can kill NPCs | The owner, 2026-12-30 |
| Unlocks | **For later** (owner). Save a person in an event, and if they survive the match, they can be played in later games. Special missions could unlock the same way, by completing something or having certain events. Unlocks come from events, not from a ladder: what you can unlock depends on which event you happen to get, in no fixed order, and never by reaching a level. Suggested by Claude, not agreed: the first 10 characters are always available; everyone in the match gets the unlock, also those who died; one person in the lobby who has it is enough; unlocks give variety and never strength; the host can open everything for testing | The owner, 2026-12-30 |
| Missions with preselected characters | **For later** (owner). Some missions could decide who is in them, so that the story can be about those people | The owner, 2026-12-30 |
| Playing as a bandit | **For later** (owner). If a betrayer wins as part of a cult or a bandit group, that unlocks a special game: either one player is a bandit among normal players, or the whole group plays the bandits. Suggested by Claude: the single bandit first, since it can use the betrayer and secret goal systems, and the bandit group as a separate, larger item | The owner, 2026-12-30 |
| Zombie bites and infection | The owner wants someone at home to examine NPCs for bites. That needs a new mechanic: a bitten person hides it or does not know, gets worse, and may turn inside the base unless found and treated. It fits "kindness is a gamble" and gives a betrayer something to stay silent about, but it adds a new way to lose. Suggested: NPCs only at first, one check of 5 seconds, medicine cures it early. Suggested place: with or after WP-13. "The bite" in the [event list](events.md) works it out further | Owner, 2026-12-30 |
| Turning people away costs morale | 3 points if someone at home sees it, 1 if there is no food for tonight, nothing if you give them food or a coat first. Suggested place: WP-14 | Claude, 2026-12-30 |
| Take over an NPC after death | The owner's idea, worded as "perhaps". Today the dead wait for dawn and return as a new survivor. Instead they could at once take over an NPC in the base, who can do less: for example, fewer pockets, no weapons and no votes. It cuts waiting, and makes every death cost the colony a helper. It changes the plan's rule for dead players and needs WP-13. Suggested: keep the same role and goal, and fall back to waiting for dawn when no NPC is left. Suggested place: after WP-13 | Owner, 2026-12-30 |
| Shareable Windows build | Friends need the project folder and Godot today, which makes playtests hard to arrange. Suggested place: before M1 closes | Claude, 2026-12-29 |
| Inner doors that zombies can break | Zombies stop at a closed wooden door inside the base, so hiding behind one is safe for now. Suggested place: WP-09 | Claude, 2026-12-29 |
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
