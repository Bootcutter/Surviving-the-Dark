# Game design

What the game is today: every mechanic, why it is there, which numbers and files it uses, and how far it has been tested. This version is a prototype, and the design will probably move to a friend's Godot project (owner, 2026-12-30). Someone who has never seen this repository should be able to rebuild a mechanic from its section.

Plans that are not built are in the [backlog](backlog.md), decisions with dates in the [decision log](decision-log.md), and the original plan in [production-plan.md](production-plan.md). Where they differ from this file, this file says what the game does now.

**Keep it current.** Every package that changes how the game plays updates its section in the same commit.

**Tested** means:
- **Owner:** the owner has played it and said what they think.
- **Automatic:** only tests and simulated players have tried it.

## In short

2 to 10 players survive 5 days and nights in a snowed-in town, in first person and real time. By day they search the town, at night they hold an old depot against zombies. The group has one shared mission. Each player also has a secret goal, and one of them may want the group to fail.

Not a copy of any board game: rules, names, texts and art are our own.

## Moving it to another project

| Part | Where | How it moves |
| --- | --- | --- |
| Numbers and texts | `data/*.json` | As they are. Nothing in them depends on Godot |
| Rules of a match | `rules/*.gd` | As they are, if the other project uses GDScript. They know nothing about scenes, and have their own tests. In C# they are a rewrite of about 600 lines |
| What the host does with the rules | `net/match_host.gd` | The best description of how rules meet the world. Needs new connections to the other project's players, zombies and items |
| Joining, prediction, messages | `net/`, `world/player/` | Only if the other project has nothing of its own. Otherwise take the message list in `net/wire.gd` as a guide to what must be shared, and with whom |
| Screens | `ui/` | Made in code without scenes, so they can be moved one by one |
| Zombie behaviour | `world/attacker/attacker.gd` | The states and numbers move. Finding the way depends on the map |
| Map | `maps/tools/small_town_layout.js` | The layout as numbers. The rules only need named spots, listed below |
| Tests | `tests/unit/` | Those for `rules/` move with them |

Made with Godot 4.8 stable, GDScript, the built-in physics and ENet networking. **The other project** also uses Godot 4.8 and GDScript. It has multiplayer for up to 8 players, with Godot's own remote calls (RPCs) over ENet, where we send our own messages and support 10. Its host decides everything except movement, which each player's computer reports; ours decides movement too (see "Who decides" below). Both projects have classes named `MatchRules`, `Game` and `Player`, so those must be renamed in one of them before the code can meet.

**Named spots the rules need in a map:** `JobBell`, `JobCook`, `JobRefuel`, `JobTreat`, `JobCrate`, `JobRadio`, search spots for each place in town (`SearchMarket0` and so on), spots where zombies wait (`Lurk…`), boarded openings with a spot just inside, a stockroom area, and a base area that can be heated.

## In the friend's game

The first systems were moved on 2026-12-30 (MG-01 to MG-05 in the [backlog](backlog.md)). The full account is `MERGE.md` on the branch `merge-surviving-the-dark` of the friend's repository. **The rule for both:** their game supplies the engine, this design decides how it plays (the owner, 2027-01-01). Where their rules are still in the basic loop is listed under MG-22 in the backlog.

What works differently there than in the sections below, and why:

| System | There | Why | Files there |
| --- | --- | --- | --- |
| Characters | The friend's 6 skills belong to the cook, mechanic, nurse, hunter, police officer and driver, and the betrayer's extra sabotage follows the skill. Strengths are named numbers in the data. The teacher keeps books after reading, the electrician and the vagabond differ only in cold and the radio | Their game already has skills on a key, so ours were fitted to them instead of standing beside them | `rules/characters.gd`, `scripts/casting.gd`, `data/characters.json` |
| Missions | The same three, plus Hold Out. Fuel for The Long Count lies on the ground inside the fence, or on the fuel rack on Bus Depot. The radio stands in the cabin. Matches shorter than 5 days need less | The host can choose 3 to 10 days there | `rules/missions.gd`, `scripts/mission.gd` |
| Crises | The same six. A failed fence crisis opens the gate, and a cold night means that the cabin gives no warmth | These are the friend's own consequences | `rules/crises.gd`, `data/crises.json` |
| Events | 11, up to 3 a day, and at most one more each evening and night. 5 come from our [list](events.md); strangers at the gate and the five things that people sent away may do in the evening were rules of their own in the friend's game. News from home only reaches those at home or near the gate | The owner wants one system for all that happens. Staying home now has a use | `rules/event_rules.gd`, `scripts/happenings.gd`, `data/events.json` |
| Food | Shared, and only for dinner. The camp votes: extra (half a can more each, +5 morale), normal (one can each), or rations (half a can each, −5 morale, −10 the second night in a row). If anybody gets nothing: −20 once, however many. A tie or no votes is normal. The cook eats two | The owner: food should be kept as a resource, and there were too many systems to balance | `rules/match_rules.gd`, `scripts/needs.gd`, `scripts/dinner_board.gd`, `data/balance.json` |
| The day as a turn | Dawn 0:30, day 7:00, dusk 2:30, night 2:00. The crate closes and the crisis is settled 30 s into dusk. When dusk ends: exile, dinner, beds. Morale at 0 ends the match only after the night | The owner sees a day as a full turn in a board game, with time to prepare after the crisis | `scripts/game.gd`, `data/balance.json` |
| Votes | Nothing is voted on until someone asks for it at the ballot box in the base, by day or at dusk. Voting works only there, and only there is the count shown. It takes effect when dusk ends. One exile vote a day, more than half of the players. Names are never shown | The owner: votes are not automatic, belong to the evening, and should not be magic from anywhere. So one has to come home for them | `scripts/votes.gd`, `scripts/dinner_board.gd` |
| Morale | One fixed amount for the whole camp each time, never for each person. Anybody without dinner −20, a dead NPC −8, a dead player −10, fever −8, crisis −10 or +5, events −5 and −3, a stranger let in +4 | The owner: for each person was too much of a penalty. It also hit big groups harder | `data/balance.json`, `scripts/wounds.gd`, `rules/match_rules.gd` |
| Death | As below under Fighting: 45 s to be helped up, then dead for good and back at dawn as someone new, with the same side and goal. New: the cards are dealt while you wait, an exile returns outside, and the clock runs fast if everybody is dead | The owner: permanent death should be in. An exile who came back inside could undo the vote by dying | `scripts/wounds.gd`, `scripts/casting.gd`, `rules/characters.gd` |
| Notice board | One board in the base with the mission and its progress, and today's crisis with what is in the crate | The owner wants boards that show both. The idea is from our own game | `scripts/notices.gd` |
| Packs and zombie loot | A player has 3 places, the driver 4 and the runner 2. At most 2 packs in a match, and each adds 2. Zombies carry only hats, boots, books and ammunition, in 18 of 100 | The owner: little room is important for the balance, packs should be rare, and zombies never give what a crisis or the mission needs, unless a special mission calls for it | `rules/finds.gd`, `scripts/pack.gd`, `data/balance.json` |
| Strangers and NPCs | Whoever is at the gate decides alone, and everyone hears who. NPCs rest, guard or mend, and never leave the base | The owner: strangers are events, handled when they happen, and NPCs do not gather | `scripts/npcs.gd`, `rules/strangers.gd` |
| Beds | 8 at the start. Too few cost 5 morale a night, however many are missing. 2 wood builds one | The owner: one more person should cost something, without a hard limit | `scripts/npcs.gd`, `rules/plans.gd` |
| Fighting at the boards | Gaps to hit and shoot through within 1.8 m. A hit sends a zombie away for 30 s, and 1 in 4 hurts you back (15). Standing close costs 15 every 2 s. Walls stop blows | The owner asked how to fight with the boards up. Defending now costs something and earns quiet time | `scripts/zombies.gd`, `scripts/base.gd`, `scripts/depot.gd` |
| Nights | Nobody can sleep through them. No waves: at most 3 in 10 zombies go for the boards at the same time, few in the evening and more at night, and they leave again after a minute. The others walk faster and find people outside more often | The owner wants the evening, night and morning for planning and talking, with some pressure | `scripts/zombies.gd`, `data/balance.json` |
| Our town and base | An extra map, Bus Depot, built from the friend's models. The base is one building with 6 boarded openings and 3 steel doors that never break. Boards use the friend's weak places in the fence. New are racks for fuel, medicine, parts and weapons (12 places each, hold E to drop off, anyone may take), and a stove with a serving table (6 s a can, the cook half). On this map only cooked meals feed people at night, and an empty can makes an empty bowl that is noticed at dinner. The generator is scenery | The owner found that the friend's maps have no boarding, drop-off or cooking spots for our missions. Cooking for others is a chance to help, and to cheat | `scripts/depot.gd`, `data/depot.json`, `maps/depot.tscn`, `maps/depot_rooms.tscn` |

All of this was chosen by Claude within the owner's list, and is not agreed in detail. **Tested:** automatic only, with 2 or 3 simulated players. The owner has started it and looked at characters and maps; nobody has reported a full round.

## Who decides, and who knows

**Rule:** one player's computer is the host, and only it decides what happens. The others send what they want to do. The host never sends anyone a secret that is not theirs.

**Why:** the game is about lying. If a secret reaches another computer, someone can read it there.

**Secret, and who is told:**

| Secret | Told to |
| --- | --- |
| What is in someone's pockets | Its owner |
| That food is spoiled | Whoever holds it |
| Cards someone was dealt | That player |
| Someone's secret goal, side and progress | That player, and everyone at the end |
| What really lies on the shelves | Nobody. Everyone hears the count made at dawn |
| What is in the crisis crate | Nobody, only how many things |
| That a cooked meal was spoiled | Nobody, until it is eaten |
| Tomorrow's crisis | An electrician, in the evening |

**Files:** `net/wire.gd`, `net/game_server.gd`, `net/match_host.gd` (`tell_all`). **Tested:** automatic, with 10 simulated players on bad connections.

## The day

**Rule:** a day has four parts: dawn 60 s, day 7 min, dusk 90 s, night 2.5 min. A match is 5 days, about an hour.

| Part | What happens |
| --- | --- |
| Dawn | The shelves are counted aloud. A crisis is announced. The dead come back as someone new. Zombies fill the empty places in town |
| Day | Search the town, or work at home |
| Dusk | Colder. Last chance to fill the crisis crate |
| Night | The crate is opened. Zombies attack. At the end everyone eats |

**Why:** the clock forces choices about how far to go, and dusk makes people hurry home together.

**Numbers:** `data/match.json`. **Files:** `rules/match_rules.gd`. **Tested:** owner, as part of the first match.

## Number of players

**Rule:** amounts in the data are for 4 players and grow with the number of players, always rounded up. When people leave, demands shrink from the next dawn, and they never grow.

**Why:** one set of numbers is enough to tune.

**Files:** `rules/scaling.gd`. **Tested:** automatic.

## Mission

**Rule:** the host chooses the group's mission, or lets the game draw one. Its story and how to win hang on a board by the bell, next to the house rules, before the match starts. The mission must be done before the last night ends.

| Mission | To win, for 4 players |
| --- | --- |
| A Voice in the Static | Bring 12 parts to the radio, then hold one whole night |
| The Long Count | Have 14 food and 8 fuel on the shelves at dawn, after night 3 or later |
| The Flock | At least 6 of the 8 people who live here are alive after night 5. A small group starts with 4. The match is lost as soon as too many are dead |

Two more that need NPCs and one with signal fires are written but not built.

**Why:** the owner wanted a chosen or random mission with a story (2026-12-30). The Long Count used to need 20 food and 10 fuel with no earliest night: it could be won after one good day, and hardly at all at the end.

**Numbers and texts:** `data/group_goals.json`, `data/house_rules.json`. **Files:** `rules/match_rules.gd`, `net/match_host.gd`, `world/objects/notice_board.gd`. **Tested:** automatic.

## Secret goals and the betrayer

**Rule:** everyone gets a secret goal when the bell rings. Nobody is told whether there is a betrayer. The host chooses maybe (half of all matches, from 3 players), always, or none. There is one, or two from 7 players.

| Player | Full win | Half a win | Loss |
| --- | --- | --- | --- |
| Loyal | The mission and their own goal | Only the mission | The mission fails |
| Betrayer | The mission fails on day 3 or later, and their own goal is met | None | Anything else |

| Goal | Side | To do |
| --- | --- | --- |
| The Promised Dose | Loyal | Have 2 medicine on you at the end |
| No One Beside You | Loyal | Be alone for 60 s in each of three places, with nobody within 20 m |
| Packed for the Road | Loyal | At the end, wear a coat and have 2 good food and a found weapon |
| The Buyers | Betrayer | Have 6 supplies lying at a hiding place in town when the mission fails |

You keep your goal if you die and come back. Everything is told at the end. A private note opens at the start, and again while a key is held.

**Why:** nearly every loyal goal makes you do something a betrayer might do, so what you see someone do is never proof. The betrayer must prepare, so wrecking everything on day 1 is a loss for them too. 12 more hidden and 4 more betrayal missions are written; the owner wanted these first.

**How a goal works:** it wants facts to reach a number, such as `medicine: 2`. The host measures the facts, so most new goals are only data.

**Numbers and texts:** `data/secret_goals.json`. **Files:** `rules/secrets.gd`, `net/secret_keeper.gd`, `ui/secret_note.gd`. The map needs `Hideout…` spots. **Tested:** automatic.

## Morale

**Rule:** starts at 65, ends the match at 0. Hungry person −5, death of a player −8, death of someone who lives here −8, failed crisis −10, solved crisis +5, sick from spoiled food −2 each, and the priest's gathering +1 for each listener. The end screen lists what changed it most.

**Why:** it ties the group's mood to what people do, and gives a betrayer a slow way to win.

**Numbers:** `data/match.json`. **Tested:** owner has played with it, no opinion yet.

## Crisis

**Rule:** each day asks for something, such as 6 fuel, before night. Anyone can put anything into the crate, unseen by the game's messages, and nothing can be taken out. A harmful thing cancels one spare good one. Everyone learns whether something harmful was in it, never who did it.

| Crisis | Needs, for 4 players | If it fails |
| --- | --- | --- |
| Heating | 6 fuel | No heat tonight |
| Larder | 6 food | Everyone loses 20 health |
| Fever | 3 medicine | Everyone loses 35 health |
| Roof | 5 parts | No heat tonight |
| Great crowd | 2 weapons, 2 parts | Half again as many zombies |

**Why:** it makes people give something up each day, and gives them something to accuse each other of. A spoiled tin can end up there by mistake, so it is never proof.

**Numbers:** `data/crises.json`, `data/effects.json`. **Files:** `rules/match_rules.gd`, `ui/inventory_screen.gd`. **Tested:** the first version by the owner, who asked for the board and for dragging things in. The new version is not judged yet.

## Food

**Rule:** everyone eats 1 food a night. Someone has to carry it to the kitchen and cook it for 20 s. A fifth of the food found in town is spoiled. Only the one who holds it can see that. Spoiled meals feed nobody, make one person each sick (−30 health) and lower morale.

**Why:** the owner wanted food to be scarce, and spoiled food as something that happens by mistake or on purpose.

**Numbers:** `data/match.json`, `data/loot.json`, `data/effects.json`. **Tested:** automatic.

## Cold and power

The owner thinks cold should matter more (2026-12-30); see Proposed in the backlog.

**Rule:** warmth falls outdoors, fastest at night, and to about a third of that under a roof. In a heated base it comes back quickly. At 0 you slowly lose health. One fuel runs the generator for a day; without it the base is not heated.

**Why:** it limits how long anyone stays out, and makes fuel worth stealing.

**Numbers:** `data/warmth.json`. **Files:** `net/match_host.gd`. **Tested:** owner, no opinion yet.

## Searching the town

**Rule:** hold a key for 8 s at a search spot. Small finds go straight into the pockets, so others do not see what it was. Large ones land on the floor. A spot is used up for everyone. What lies where differs each match, but the places have their own character:

| Place | Mostly |
| --- | --- |
| Market | Food |
| Petrol station | Fuel, parts, the rifle |
| School | Medicine, helmets. Later books |

**Why:** the owner wants a reason to visit each place, and hidden finds make hoarding possible.

**Numbers:** `data/loot.json`, `data/items.json`. **Files:** `rules/loot.gd`. **Tested:** the first version by the owner, who asked for bigger differences.

## Locked rooms

**Rule:** two of three rooms in town are locked, others in each match. Bolt cutters open one in 3 seconds, silently. Without them you strike the door until it breaks, which takes about half a minute, and every blow is heard 40 m away. 70% of the best finds in a place, such as guns, medicine and crates, lie behind its lock, but there is no more in town than before.

**Why:** the owner wanted locked doors with a quiet way and a loud way. The loud way needs someone on guard, so it is a reason to go together.

**Numbers:** `data/locks.json`. **Files:** `world/objects/door.gd`, `net/game_server.gd`, `rules/loot.gd`. **Tested:** automatic only.

## Carrying, shelves and gear

**Rule:** 4 pockets for small things, both hands for one large thing, and three places for gear: coat (cold bites 60% slower), helmet (35% less damage) and a slung rifle. Pockets are secret; hands and gear can be seen. The stockroom has one shelf for each kind of supply, and only what lies there counts as stock.

**Why:** shelves and gear were the owner's wishes after the first match, when supplies on the floor were confusing. Seen and unseen ways of carrying let people lie, and be caught.

**Numbers:** `data/items.json`, `data/player.json`. **Files:** `world/player/player.gd`, `world/objects/rack.gd`, `ui/inventory_screen.gd`. **Tested:** automatic.

## Fighting

**Rule:** quick hit, hard hit and shove, all of which cost stamina. The rifle does 130 damage, loads 3 rounds at a time, and up to 10 zombies within 70 m come to the shot. The pistol does 45, fires faster, holds 6, and brings up to 6 zombies from 45 m. It fits in a pocket, so nobody knows about it until it is drawn. Each shot also brings one more zombie that night. At 0 health you are down and can be helped up for 45 s. After that you are dead until dawn, and everything you had falls to the ground.

**Why:** melee comes first and guns are rare, so a shot is a decision. The dead come back so that nobody sits out for long.

**Numbers:** `data/combat.json`. **Files:** `world/combat.gd` and `world/player/player.gd`. **Tested:** owner: "killing zombies is a breeze", which led to the tougher nights below. The rifle and the pistol: automatic.

## Zombies

**Rule:** three kinds. They see, hear, forget after a while, and tear down boards.

| Kind | Health | Speed when chasing | Notes |
| --- | --- | --- | --- |
| Walker | 60 | 2.6 m/s | |
| Runner | 40 | 4.6 m/s | Faster than walking (3.5), slower than sprinting (5.6) |
| Brute | 240 | 1.9 m/s | Quick hits do not stop it. Three times the damage to boards |

For 4 players, 10 + 5 × day come each night, in 3 waves, at 1 to 4 of the 6 openings. There are more runners and brutes each night. **Changed by the owner, 2026-12-31:** not sure about waves, rather more active zombies. That is how the merged game works now (see "In the friend's game"); this game still has waves.

**Why:** the first version was too easy, and the owner asked for faster, sturdier and more of them.

**Numbers:** `data/attackers.json`, `data/night.json`, `data/match.json`. **Files:** `world/attacker/attacker.gd`, `net/match_host.gd`. **Tested:** automatic. The owner has not judged the new nights.

## The base

**Rule:** 6 boarded openings that zombies can break through, and 3 sturdy doors that only players can open and nothing can break. Zombies ignore the closed doors. Boards have 6 planks of 45 health. One part mends half an opening.

**Why:** the owner's design. The sturdy doors keep a way out that zombies do not camp.

**Numbers:** `data/base.json`. **Files:** `world/objects/boards.gd`, `world/objects/door.gd`. **Tested:** owner: "a pretty good base".

## People in the base

**Rule:** the mission decides how many NPCs live in the base from the start: 2, or up to 8 in The Flock. Each eats 1 food a night, and brings 2 food at the start and 3 more tins in the town. They walk between the kitchen, the hall, the beds and the workshop, and huddle by the beds at night. They never leave the base.

- **Helpers:** half of them do one job a day if it is needed: cook 2 meals at dusk, refuel a dead generator, or mend an opening below 60%. Nobody is told who helps, so you have to notice.
- **Danger:** they run from any zombie they see within 9 m. They have 60 health, a player has 100. Someone badly hurt goes to the sick bay and waits for a player with medicine.
- **Food:** they cannot tell spoiled food from good, so a helper may cook it. They can fall sick like anyone else.
- **Players cannot hurt them** for now. What open betrayal leads to [is not decided](ending-the-game.md).

**Why:** the owner wanted people in the base from the start, more or fewer depending on the mission. Hidden helpers give a reason to watch people, and later to trust or blame them. The food is matched to the extra mouths, so that they add work and danger more than hunger.

**Numbers, names and texts:** `data/npcs.json`, and `people` in `data/group_goals.json`. **Files:** `world/npc/npc.gd` (walking and fear), `net/npc_keeper.gd` (what they do all day), `world/npc/npc_puppet.gd` (looks). **Tested:** automatic only.

## Characters

**Rule:** the host chooses how the 12 characters are given out. **1 of 3** (usual): you are dealt three and choose one, or take a random one. **Open pick:** everyone sees all of them, and one is gone when someone confirms it. **Fully random:** you get someone and cannot choose. Everyone sees who you are. Nobody plays the same one at the same time, or comes back as someone who died. Each has a strength and a weakness: [the list](characters.md).

A trait multiplies the number it is named after. `"stamina_drain_per_second": 1.35` makes someone tire faster. A few have their own code. `starts_with` gives an item from the start: the police officer has a pistol.

**Why:** the owner wanted different people with different skills, chosen or random.

**Numbers and texts:** `data/characters.json`. **Files:** `rules/characters.gd`, `ui/character_screen.gd`. **Tested:** the owner has tried the first card screen, which led to the present one. The traits: automatic.
