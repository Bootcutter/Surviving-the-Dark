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
| WP-09 | M2 | [Base jobs, warmth, food, night waves.](briefs/WP-09-day-and-night.md) **Changed:** breaking and mending boards moved to WP-39; here mending starts to cost parts, and the night waves replace WP-39's stand-in | WP-04, WP-06, WP-08, WP-39 | Done; accepted by the owner as a base to evaluate, 2026-12-30. Difficulty is not judged yet |
| WP-40 | M2 | [Clear supplies in the base.](briefs/WP-40-clear-supplies.md) A marked shelf for each kind of supply instead of the floor, a board by the crate with the crisis of the day, a board with the stock, and an inventory screen where you drag things into the crate | WP-09 | Review: waiting for the owner to try it |
| WP-41 | M2 | [Spoiled food.](briefs/WP-41-spoiled-food.md) Some food in town is spoiled. It feeds nobody, makes people sick, lowers morale and ruins the crate. Only someone who looks at it in their own inventory can tell | WP-40 | Review: waiting for the owner to try it |
| WP-42 | M2 | [Worn gear and slung weapons.](briefs/WP-42-worn-gear.md) Slots for a warm coat, a helmet and a weapon on a sling, all visible to others. Coats slow the cold, helmets soften hits, and a rare, loud rifle can be slung or fired | WP-40 | Review: waiting for the owner to try it |
| WP-43 | M2 | [Tougher zombies and bigger nights.](briefs/WP-43-tougher-nights.md) Runners are fast and frail, brutes slow and sturdy, and more zombies come each night. There is also less food in town: 34 instead of 48 for 4 players. Only basic looks; the final ones are WP-28 | WP-09 | Review: waiting for the owner to play a night |
| WP-44 | M2 | Work for those who stay home. Enough useful work by day for 1 or 2 people in a group of 4: reinforce boards beyond their normal strength, improve weapons and worn gear at the workbench, improve the generator so fuel lasts longer, and nurse people who are sick. Cooking, refuelling, treating wounds and boarding up exist already. Staying home stays a choice, and being home alone gives a betrayer an opening | WP-40, WP-41, WP-42 | Waiting |
| WP-48 | M2 | [Character cards.](briefs/WP-48-character-cards.md) The 10 characters of the [list](characters.md) with the owner's portraits: you are dealt 3, choose one or take a random one. Strengths and weaknesses that fit today's game work now. Taken out of WP-10, because the owner looked for it (2026-12-30) | WP-42 | Review: waiting for the owner to try it |
| WP-49 | M2 | [Missions](briefs/WP-49-missions.md). The host chooses the group's mission at the start, or draws a random one. Its story and what it takes to win are shown on a board in the base. Suggested by the owner: "protect the flock", which starts with many NPCs, of whom a number must live until day 5. Texts come from the mission list that is being written | WP-48 | Review: waiting for the owner to try it |
| WP-50 | M2 | [Pistols, two more characters and how characters are given out](briefs/WP-50-pistol-and-people.md) (owner, 2026-12-30). Pistols become an item. The police officer starts with one and a limited number of shots, instead of doing more damage with weapons. New: a firefighter who is tough, and a vagabond who resists the cold. Suggested by Claude, not confirmed: 6 shots; the firefighter walks slowly; NPCs trust the vagabond more slowly. The owner also has 10 more ideas to choose from, which are not part of this. **Added (owner, 2026-12-30):** the host chooses how characters are given out: open pick, 1 of 3 or fully random. Suggested: 1 of 3 is the default, and in open pick a character is gone once someone confirms it | WP-48 | Review: waiting for the owner to try it |
| WP-51 | M2 | Locked doors (owner, 2026-12-30). Some places in town are locked. Bolt cutters open them; you can also break them, which takes time and makes a lot of noise. Suggested by Claude, not agreed: cutters are fast and quiet, better finds lie behind the locks, and a crowbar breaks doors faster than other weapons | WP-13 first version | Ready |
| WP-52 | M2 | Dark places, torch and batteries (owner, 2026-12-30), built together. Some insides are dark even by day, so a torch makes sense. Suggested, not agreed: the market's storeroom, a school basement and the petrol station's workshop; without light you search slower and see zombies late; batteries drain; zombies notice the light from further away; one torch is enough for a group that stays close | WP-51 | Waiting |
| WP-53 | M2 | Alarm clock and padlock (owner, 2026-12-30). The clock lures zombies to where it is left. A padlock locks a locker, a shelf or a door in town, also with someone inside: the owner's trap is to lock a player in, leave an alarm clock outside and run. Suggested, not agreed: whoever is locked in can break out slowly and loudly, bolt cutters open it from outside, everyone can see that a lock was cut, and the clock rings after a short delay | WP-51 | Waiting |
| WP-54 | M2 | More finds (owner, 2026-12-30): backpack, binoculars, guitar, diary page, baseball bat, knitted cap, ammunition. Suggested, not agreed: the backpack gives 2 more slots and shows how full it is; binoculars show from afar how many zombies are at a place; the guitar gives a little morale each evening; a diary page hints at where something is hidden; the bat hits harder than the crowbar but opens nothing; the cap slows the cold a little and takes the helmet's slot. Ammunition is already separate for rifle and pistol | WP-13 first version | Ready |
| WP-46 | M2 | Skill books. Found mostly at the school, carried home and read at the base, which takes time. Each gives one reader a small bonus, such as sprinting longer, boarding up faster, treating wounds better, or searching faster or more quietly (the last two are the owner's). At most 2 for each player in a match, and each book works once | WP-42 | Waiting |
| WP-45 | M2 | Half rations. Asked for by the owner: 1 food feeds 2 people, for a smaller loss of morale than going hungry. **Proposed numbers, not approved yet:** anyone can turn a sign by the cooking pot to "half rations", which everyone sees. Morale drops 1 per person on the first night and 2 per person on each further night in a row; whoever still gets nothing costs 5, as today | WP-41 | Waiting |
| WP-47 | M2 | Difficulty levels. The host picks easy, normal or hard for everyone. Suggested: normal is today's `data/`, and the others are small files that replace some of the numbers | WP-42 | Waiting |
| WP-10 | M3 | [Roles and secret goals](briefs/WP-10-secret-goals.md), lockers, end screen. The player characters moved to WP-48. **Changed (owner, 2026-12-30):** 15 hidden missions and 5 betrayal missions are written, but only 3 hidden and 1 betrayal are built first; the rest come later. Everyone can look up their own hidden mission at any time | WP-06, WP-07, WP-09 | Review: the first 3 + 1 are built and wait for the owner. Lockers and the other 16 are left |
| WP-11 | M3 | Betrayer actions and evidence. **Changed:** loosened boards still look whole but break sooner, and leave tool marks for whoever inspects them. Each character also gets a secret ability if its player is the betrayer: see the [character list](characters.md) | WP-10 | Waiting |
| WP-12 | M3 | Proximity voice, meeting bell, exile vote | WP-03, WP-10 | Waiting |
| WP-13 | M4 | **Changed (owner, 2026-12-30):** a [first version](briefs/WP-13-first-npcs.md) comes right after WP-10: a few NPCs live in the base from the start, more or fewer depending on the mission. NPC movement, jobs, traits, witnessing, trust. The owner confirmed on 2026-12-30: NPCs must be kept happy and partly follow their own will. The events also need NPCs who can be examined, led, held still and infected, and who keep their identity, looks and memory while away from the base | WP-07, WP-09 | Review: the first version is built, with The Flock, and waits for the owner to try it. Traits, witnessing and trust are left |
| WP-14 | M4 | Morale, theft, desertion, riots | WP-13 | Waiting |
| WP-15 | M4 | Event system and first 12 events. **Changed (owner, 2026-12-29):** events happen in the 3D world as much as possible, and are answered by what players do, not in popups. The 12 events marked First and Early in the [event list](events.md); the numbers in it are starting guesses. Events come in chains that bring back the same people. **On hold (owner, 2026-12-29):** do not start, even when the dependencies are done, until the owner brings events up again | WP-07, WP-13 | Waiting |
| WP-16 | M5 | Vertical slice: bring the final look together, audio and tutorial. **Changed:** the art work moved to WP-24 and WP-26 to WP-35 | M3 passed, WP-15, WP-26 to WP-32, WP-34, WP-35 | Waiting |
| WP-17 | M6 | Remaining content and balance passes. Includes the 18 events marked Later in the [event list](events.md) | WP-11, WP-14, WP-15, WP-16, WP-23, WP-33 | Waiting |
| WP-18 | M7 | Reconnect, settings, accessibility, release build | WP-10, WP-12 | Waiting |
| WP-19 | After the small map is fun | Medium and large maps (owner's decision, 2026-12-29) | WP-08, M3 passed | Waiting |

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
| Ending the game | How a match ends when someone betrays openly, and whether killing the betrayer saves it. The whole [discussion is saved](ending-the-game.md), and nothing in it is decided. Settle it before players can kill NPCs | The owner, 2026-12-30 |
| Unlocks | **For later** (owner). Save a person in an event, and if they survive the match, they can be played in later games. Special missions could unlock the same way, by completing something or having certain events. Suggested by Claude, not agreed: the first 10 characters are always available; everyone in the match gets the unlock, also those who died; one person in the lobby who has it is enough; unlocks give variety and never strength; the host can open everything for testing | The owner, 2026-12-30 |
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
