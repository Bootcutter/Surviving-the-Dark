# Winter colony game: production plan

Dec 28, 2026 · @M

## Vision and scope

A real-time, first-person co-op survival game for 2–10 players who defend a shared winter base, while each hides a personal goal and one or two of them may be working against the rest. The tension comes from one question: was that selfish, unlucky, or betrayal?

**Design pillars.** A feature that serves none of these is cut.

1. **What you saw matters.** Suspicion comes from who was where, what they carried and what they said.
2. **Everyone looks a little guilty.** Loyal players have secret goals that make them act suspiciously.
3. **Kindness is a gamble.** Helping strangers can save the colony or drain it.
4. **The colony remembers.** NPCs react to what players did, not to dice alone.

**Working assumptions.** The ones worth challenging are listed under Open decisions.

| Topic | Assumption |
| --- | --- |
| View | 3D, first person |
| Pace | Real time throughout, on a day and night cycle |
| Players | 2–10 online, tested at 4, 7 and 10; betrayer modes need at least 3 |
| Match length | 5 days of 12 minutes, about 60 minutes |
| Map | One small handmade town with the base in the middle |
| Combat | Simple melee, with rare and noisy firearms |
| Look | Stylised, low detail, strong light and weather |
| Engine | Godot 4, confirmed or replaced at the end of M1 |
| Platform | PC first |

**Out of scope for version 1:** large open world, generated maps, vehicles, realistic graphics, deep gunplay, free-form building, public matchmaking, consoles and progression between matches.

**Originality rule.** The game has its own setting, rules, characters, text and art. Dead of Winter is only a reference for the feeling of shared survival under suspicion.

## Core loop

The world never pauses. Each 12-minute day moves from planning, to splitting up, to regrouping, to holding the base through the night.

1. **Dawn (1 min).** The stock is counted, damage is found, and the day’s crisis is announced, such as “6 fuel or the heating fails”.
2. **Day (7 min).** Players scavenge, repair, help strangers and pursue secret goals. Going out alone is quick; going in pairs is safer and gives each an alibi.
3. **Dusk (1.5 min).** The light fades and the cold gets worse. Players return, put supplies in the crisis crate and prepare defences.
4. **Night (2.5 min).** Attackers come at the base from several sides. Survivors eat, and unhappy NPCs may act.

The match ends when the group goal is met, the last night passes, or the colony collapses.

**What splits the group.** Several urgent jobs exist at any time, in different places, and larger groups get more of them. A player who stays with the group is safe, but the colony falls behind.

**Pressure while outside.** Warmth drains outdoors, faster at dusk and at night. Fires, shelter and warm clothing restore or slow it.

### Scaling with player count

The match adjusts to the number of players at the start. Quantities elsewhere in this plan are for 4 players unless stated.

|  | 4 players | 7 players | 10 players |
| --- | --- | --- | --- |
| Betrayers, when present | 1 | 2 | 2 |
| Urgent jobs at once | 3 | 5 | 6 |
| Supplies, crisis demands and stockpile goals | ×1 | ×1.75 | ×2.5 |
| Attackers on night 1, before noise | 15 | 27 | 38 |
| Attackers on night 5, before noise | 35 | 62 | 88 |

No more than 40 attackers are alive at once; the rest arrive in later waves. If players leave mid-match, demands shrink at the next dawn.

## Goals, roles and the betrayer

Every match has one public group goal, and every player has one secret goal that is either loyal or treacherous.

### Betrayer modes

| Mode | Rule |
| --- | --- |
| Co-op | No betrayer |
| Possible (default) | 50% chance that the match has betrayers; nobody is told whether any exist |
| Guaranteed | The match always has betrayers |

Matches with betrayers have one at 3–6 players and two at 7–10. Two betrayers are not told about each other, have separate goals and win or lose separately.

### Who wins

| Player | Full win | Partial win | Loss |
| --- | --- | --- | --- |
| Loyal | Group goal and own secret goal | Group goal only | Group goal fails |
| Betrayer | Group goal fails and betrayer goal is met | None | Any other result |

Betrayer goals always need preparation, so wrecking the colony on day 1 is a loss for them too.

### Example goals

| Type | Goal |
| --- | --- |
| Group | Repair the radio mast: deliver 12 parts and hold the base for the following night |
| Group | Stockpile 20 food and 10 fuel by the end of day 5 |
| Group | Find and shelter 5 strangers, with at least 4 alive at the end |
| Loyal secret | Hoarder: end with 3 medicine in your private stash |
| Loyal secret | Protector: no NPC you brought home dies |
| Loyal secret | Explorer: visit every town location |
| Betrayer | Raider contact: stash 6 supplies and have the colony collapse on day 3 or later |
| Betrayer | Cult leader: have 3 NPCs secretly loyal to you when the group goal fails |

### Betrayer actions

Betrayal happens physically in the world, so it can be seen, overheard or interrupted. Every action also has an innocent explanation.

| Action | How it works | Evidence left | Innocent explanation |
| --- | --- | --- | --- |
| Skim supplies | Carry shared items to a personal locker or a hiding place | Stock count is short at dawn | Loyal hoarder or NPC thief |
| Sabotage | Hold to loosen a barricade or damage the generator | Tool marks, noise while working | Wear, or a failed repair |
| Spoil the crate | Put a harmful item in the crisis crate | The bad item is found, without a name | Mistake or selfishness |
| Recruit | Talk privately with an unhappy NPC | They were seen together; NPC acts differently | Ordinary conversation |
| Spread rumours | Tell an NPC something about another player | NPCs repeat the rumour | Real grudge |
| Lure attackers | Leave a noise-maker near the base, or open a gate | Object or open gate is found | Careless scavenging |

**Shared access rule.** All players can skim, sabotage and add bad items, so being caught never proves the role. Only recruiting and betrayer goals are exclusive.

### Meetings, exile and death

- A player can ring the base bell once a day to call a 60-second meeting. The world keeps running.
- Exile needs a strict majority of all living players, including the accused. The exiled player has 30 seconds to leave before NPC guards turn hostile.
- An exiled loyal player gets a new secret goal that can be won outside. An exiled betrayer can still raid and lure attackers.
- Friendly fire is on. A downed player can be revived for 45 seconds; after that they die and leave a body with clues.
- A dead player watches only until the next dawn, then returns as a new survivor with the same role and goal.
- Roles are revealed only at the end.

## Mechanics

All numbers here are starting values for tuning, stored in data files and never in code.

### Player actions

Players can walk, sprint, crouch, carry, search, repair, fight, talk and revive. Each has health, stamina and warmth.

**Carrying.** A player has 4 pocket slots, which others cannot see, and can carry one large item in both hands, which everyone can see. Carrying a large item prevents fighting and sprinting.

**Worn gear.** Three more slots hold a warm coat, a helmet and a weapon on a sling. Everyone can see what is worn. (Added by the owner, 2026-12-30.)

**Combat.** Melee has a light attack, a heavy attack and a shove. Attackers are slow alone and dangerous in groups. Gunshots attract more of them, at once and that night.

### Resources and base

The five resources are food, fuel, medicine, parts and weapons. They are physical items on stockroom shelves, one marked shelf for each kind, counted publicly at dawn.

**Spoiled food.** Some of the food found in town is spoiled, and only someone who looks at it in their own inventory can tell. Cooked, it feeds nobody and makes people sick. In the crisis crate, it ruins one good item. Either way it lowers morale. (Added by the owner, 2026-12-30.)

| Base job | Time and cost | Effect |
| --- | --- | --- |
| Board up an opening | 10 s, 2 parts | Blocks one boarded opening |
| Repair | 5 s, 1 part | Restores half of the boards |
| Refuel generator | 3 s, 1 fuel | Heat and light for one day |
| Cook | 20 s, food | Meals for the night |
| Treat wounded | 8 s, 1 medicine | Heals one person |
| Inspect damage | 5 s | One clue about cause and rough time |
| Break open a locker | 10 s, loud | Reveals a player’s stash and leaves damage |

**Ways in and out.** The base has two kinds, and they work differently:

- **Boarded openings (6).** Zombies tear the boards down and come in. Players can see, and fight, through the gaps, and can board an opening up again.
- **Sturdy doors (3).** Only players can open them and nothing can break them. Zombies ignore a closed one, so they do not wait outside it. One left open lets them in.

Building uses fixed spots only. Free-form construction would add a large amount of work without helping the suspicion.

**Night attack.** Attackers = 10 + 5 × day number + noise made that day, for 4 players, scaled by player count. Most are walkers. Runners are faster than a walking player but frail; brutes are slow, hard to stop and quick to tear down boards. Both become more common each day. (Raised by the owner, 2026-12-30.) They come in waves at 2 of the base’s 6 boarded openings for small groups and up to 4 for large ones, so players must split up. (The owner, 2026-12-31: not sure about waves, make the zombies more active in their place. See the decision log.)

### Town locations

Every location is a 30–60 second walk from the base and small enough to search in 2–3 minutes.

| Location | Mainly gives | Risk | Character |
| --- | --- | --- | --- |
| Petrol station | Fuel, some parts | Medium | Open sight lines; noise carries |
| School | Medicine, some food, skill books | Low | Many rooms; strangers often shelter here |
| Market | Food | High | Best food, most attackers |
| Pharmacy | Medicine | Medium | Small; easy to be trapped |
| Police station | Weapons | High | Locked rooms need parts or two players |
| Workshop | Parts | Medium | Heavy items that need carrying |

Supplies are placed differently each match and do not return, so the group must spread out as days pass.

### Events

Events happen in the world as a sound, a light or a person, and players answer by acting instead of choosing from a menu or popup. See the [event list](events.md). Two or three start each day, chosen from those that match the current game state.

| Event | Choices | Possible results |
| --- | --- | --- |
| Mystery radio signal | Answer, trace, ignore | Supply drop, a new location, or raiders learn where the base is |
| Fire in the distance | Investigate, watch, ignore | Survivors, burnt-out loot, or attackers drawn away tonight |
| Someone calls for help | Rescue and give 1 food, question first, walk away | A helper, a freeloader, a wounded guest, or an ambush |

**Event rules**

- Players can always walk away, and ignoring an event counts as a choice.
- Clues hint at the risk before players commit: a voice, a blood trail, a door that is already open.
- Past actions change the odds. A colony known for turning people away meets more hostile strangers.
- Only players who were there know what happened. What they tell the others is up to them.
- Bad results still give something: information, a story thread or a small resource.
- Follow-up events must refer to the earlier choice that caused them.

### NPCs

NPCs walk around the base, do jobs, and notice what happens in front of them. Each has a skill, one hidden trait, loyalty to the colony, trust in each player and a memory of what they witnessed. The base holds at most 8.

| Trait | Behaviour | Early clue |
| --- | --- | --- |
| Helper | Works a job every day | Asks what needs doing |
| Freeloader | Eats, and works one day in three | Always tired |
| Fighter | Strong guard, expects weapons | Checks the exits |
| Healer | Treats one wound a day | Asks about medicine |
| Thief | Steals only when hungry or distrustful | Watches the stockroom |
| Agitator | Doubles nearby morale losses | Complains about the leaders |

A freeloader can improve: loyalty of 70 or more makes them work every other day.

### Morale and moral choices

Morale is one visible number for the colony, from 0 to 100, starting at 65. Loyalty and trust belong to each NPC and are shown only as hints.

| Event | Morale | Trust in the player responsible |
| --- | --- | --- |
| Someone goes unfed | −5 each | None |
| Survivor dies in an attack | −8 | None |
| Innocent killed, witnessed | −20 | −40 from every witness |
| Proven thief or killer killed | −8 | −10 from every witness |
| Exile | −6 | −10 from friends of the exiled |
| Crisis failed | −10 | None |
| Crisis solved | +5 | None |
| Stranger rescued | +4 | +10 from the rescued NPC |

An unwitnessed killing leaves a body. Finding it costs 10 morale and starts an investigation event.

| Morale | Colony state |
| --- | --- |
| 60–100 | Stable: NPCs work normally |
| 40–59 | Uneasy: NPCs refuse dangerous jobs |
| 20–39 | Desperate: theft and desertion become possible |
| 1–19 | Riot risk: NPCs may seize supplies or attack a hated player |
| 0 | Collapse: the match ends and the group goal fails |

**Cause rule.** Each hostile NPC act needs at least one recorded cause, such as hunger, a witnessed killing or a rumour. Randomness may shift a decision score by at most 20%. The end screen shows the main causes, so players can see how their choices led there.

## Technical direction

Real-time multiplayer is the largest technical risk, so it is built first and everything else is added to a working online game.

### Engine choice

Godot is the starting recommendation because agents can read and edit its text-based scripts and scenes. Unreal is a serious alternative for this kind of game.

| Factor | Godot 4 | Unreal 5 |
| --- | --- | --- |
| Agents editing the project | Strong: mostly text files | Weaker: Blueprints and levels are binary |
| First-person networking | Basics included; movement prediction must be built | Mature movement and replication included |
| Enemy and NPC AI | Navigation included; behaviour built by us | Extensive tools included |
| Realistic visuals | More effort | Strong |
| Learning and build time | Lighter | Heavier, with slower C++ builds |

**M1 decides.** Keep Godot if the online test passes: 10 players, 8 simple NPCs and 40 attackers, 60 frames per second on the agreed minimum PC, and playable at 150 ms delay. If it fails after one round of fixes, move to Unreal before making any content.

### Architecture rules

1. **The host decides.** Damage, items, doors, NPCs and roles are all resolved by the host.
2. **Own movement feels instant.** Clients move their own character at once; the host checks and corrects it. Other characters are smoothed.
3. **Rules are separate from the 3D world.** Roles, stock, morale, trust and events live in `rules/`, which runs and is tested without a scene.
4. **Secrets are sent only to their owner.** Roles, goals, pocket contents and hidden traits never reach other clients.
5. **Every feature works online from its first version.** Nothing is built for one player and converted later.
6. **Content is data.** Events, items, goals and traits live in `data/` as validated JSON.

**Hosting.** “Host” means the server program, which can run inside one player’s game or on its own machine. Both are supported from WP-03, because 10 players may be too much for a home connection or a PC that is also running the game. M1 measures the largest group a player can host comfortably; bigger groups use a separate server.

**Known limit.** A player-hosted match keeps every secret on that player’s computer, so a cheating host could read them. A separate server avoids this.

### Repository layout

| Folder | Contents |
| --- | --- |
| `rules/` | Roles, stock, morale, trust, events, win logic |
| `world/` | Player, combat, attackers, NPC bodies, interaction |
| `net/` | Host, join, sync, voice, reconnect |
| `maps/` | Base, town and test scenes |
| `ui/` | HUD, menus, meetings, end screen |
| `data/` | Content and balance values |
| `tests/` | Rules, network, secrecy and load tests |
| `docs/` | This plan, decision log, data schemas |

### Event format example

```json
{
  "id": "call_for_help_01",
  "conditions": { "min_day": 2, "locations": ["school", "market"] },
  "text_key": "event.call_for_help_01.intro",
  "choices": [
    {
      "id": "rescue",
      "cost": { "food": 1 },
      "outcomes": [
        { "id": "helper", "weight": 40, "effects": [{ "add_npc": "helper" }, { "morale": 4 }] },
        { "id": "freeloader", "weight": 35, "effects": [{ "add_npc": "freeloader" }, { "morale": 4 }] },
        { "id": "ambush", "weight": 25, "effects": [{ "wound": 1 }, { "item": "weapons", "amount": 1 }] }
      ],
      "modifiers": [{ "if": "strangers_refused >= 2", "outcome": "ambush", "add_weight": 20 }]
    },
    { "id": "walk_away", "cost": {}, "outcomes": [{ "id": "left", "weight": 100, "effects": [{ "counter": "strangers_refused", "add": 1 }] }] }
  ]
}
```

## Milestones

Milestones run in order, and each closes only when its exit criteria are met. M1 tests whether the technology works, and M3 tests whether the betrayal is fun. Both come before any spending on final art.

| Milestone | Goal | Exit criteria |
| --- | --- | --- |
| M0 Foundations | Agree the direction and set up the project | Open decisions reviewed; project builds and tests with one command |
| M1 Online first-person test | Friends move, carry and fight together in a grey-box room | Engine test under Technical direction passes; engine confirmed |
| M2 Survival loop | A full co-op match with placeholder art | 5 days playable online with 3 locations; night attacks can be won and lost |
| M3 Betrayal | Hidden roles, secret goals and proximity voice | 5 full sessions, at least 2 of them with 8–10 people; no secret leaks in tests; most testers ask to play again |
| M4 Living colony | NPCs, morale and events have consequences | 6 NPC traits and 12 events; testers can explain why a riot or theft happened |
| M5 Vertical slice | One match at near-final quality | Final look for the base and 2 locations; audio pass; tutorial |
| M6 Content complete | All version 1 content in and balanced | Content targets met; balance targets reached; no blocking bugs |
| M7 Release | Stable public build | Reconnect, settings and accessibility done; release checklist passed |

**If M3 fails:** change roles, evidence or map layout and test again. After two failed rounds, decide whether to continue as a pure co-op game or stop.

**Version 1 content targets:** 1 town, 6 locations, 5 group goals, 12 loyal goals, 5 betrayer goals, 10 crises, 30 events, 3 attacker types, 6 player characters and 6 NPC traits.

## Work packages for agents

Each package goes to one agent at a time and can start once its dependencies are merged. Size is relative effort: S, M or L.

| ID | Milestone | Deliverable | Depends on | Size | Accepted when |
| --- | --- | --- | --- | --- | --- |
| WP-01 | M0 | Project setup, test runner, automated builds | None | S | Build and tests run with one command and on every push |
| WP-02 | M1 | First-person movement and interaction in a test room | WP-01 | M | Walk, sprint, crouch, pick up, carry and use doors; owner approves the feel |
| WP-03 | M1 | Player-hosted and separate server, joining, synced movement and items | WP-02 | L | 10 clients stay in sync at 150 ms delay and 2% packet loss; host upload use is measured |
| WP-04 | M1 | One attacker type, melee, damage, revive | WP-03 | L | 40 attackers meet the M1 engine test with 10 clients |
| WP-05 | M1 | Automated test clients for load and stability | WP-03 | M | 10 scripted clients play for 60 minutes without a crash |
| WP-06 | M2 | Rules core: stock, day cycle, crises, win logic | WP-01 | M | Runs without a scene; every rule has a test |
| WP-07 | M2 | Data schemas and content validator | WP-06 | S | Bad content fails with file, field and reason |
| WP-08 | M2 | Grey-box base, 3 locations, item placement | WP-02 | M | Walk times match the plan; every item can be reached |
| WP-09 | M2 | Base jobs, warmth, food, night waves | WP-04, WP-06, WP-08 | L | A full co-op match can be won and lost online; scaling is tested at 4, 7 and 10 players |
| WP-10 | M3 | Roles, secret goals, lockers, end screen | WP-06, WP-07, WP-09 | M | Every row in Who wins has a test; other clients receive no secrets |
| WP-11 | M3 | Betrayer actions and evidence | WP-10 | M | Each action leaves its evidence without naming the player |
| WP-12 | M3 | Proximity voice, meeting bell, exile vote | WP-03, WP-10 | M | Voice fades with distance; every vote result has a test |
| WP-13 | M4 | NPC movement, jobs, traits, witnessing, trust | WP-07, WP-09 | L | Every hostile act lists its causes; the 20% random limit is tested |
| WP-14 | M4 | Morale, theft, desertion, riots | WP-13 | M | Each threshold and trigger has a test |
| WP-15 | M4 | Event system and first 12 events | WP-07, WP-13 | L | Every outcome can be triggered by a test; follow-ups name their cause |
| WP-16 | M5 | Art direction, audio and tutorial | M3 passed, WP-15 | L | Vertical slice approved by the project owner |
| WP-17 | M6 | Remaining content and balance passes | WP-11, WP-14, WP-15, WP-16 | L | Content and balance targets met |
| WP-18 | M7 | Reconnect, settings, accessibility, release build | WP-10, WP-12 | M | A dropped player returns to the same match and role |

**Best starting point:** WP-01, then WP-02. WP-06 can run alongside WP-02 because it needs no 3D scene.

### Rules for every agent

1. Read this plan and the decision log in `docs/` before starting.
2. Work only on the assigned package. Log ideas outside it instead of building them.
3. Follow the architecture rules under Technical direction. A change to one needs the owner’s approval.
4. Put balance numbers and content in `data/`, never in code.
5. If a rule is missing or contradictory, stop and ask, with a suggested answer.
6. Test every gameplay feature with a host and at least two clients.
7. Write tests with the feature, and never weaken a test to make it pass.
8. Hand anything that depends on feel, looks or sound to a person to judge.
9. Finish with a short handover: what changed, how to test it, and known gaps.

**Definition of done:** acceptance criteria met, all tests pass, content validates, the feature works online, documentation updated, including `docs/game-design.md` when the game plays differently, and the change reviewed by someone other than its author.

### Brief template

```text
Package: WP-__
Goal:
Read first: (plan sections, decision log entries)
Files you may change:
Out of scope:
Acceptance criteria:
Tests to add:
Handover notes:
```

## Playtesting, risks and open decisions

Automated clients can check stability, but only people can judge movement, fear and suspicion. Human tests are required to close M1 to M6.

### Balance targets

| Measure | Target |
| --- | --- |
| Group goal met, co-op mode | 50–60% of matches |
| Betrayer wins when present | 35–45% |
| Loyal players who meet their secret goal | 40–60% |
| Match length | 50–65 minutes |
| Exile votes that hit a loyal player | 30–50% |
| Time spent dead or waiting | Under 10% of the match |

Measure these separately at 4, 7 and 10 players, because a game balanced for one size can fail at another.

After each human test, ask: Who did you suspect, and what did you see? When were you bored? Did any loss feel unfair? Would you play again now?

### Main risks

| Risk | Response |
| --- | --- |
| Online first-person play is hard for a first game | Build it first; decide the engine at M1; keep combat simple |
| 3D art takes more work than the code | Stylised look, licensed asset packs, small map, no final art before M3 |
| Scope grows beyond a small team | Out-of-scope list; content stays capped until M3 passes |
| Betrayer is too obvious or too weak | Shared access to suspicious actions; blind spots in the base; test in M3 |
| Players stay together, so nothing is hidden | Several urgent jobs in different places |
| NPC behaviour feels random | Cause rule and end-of-match explanation |
| Full tests need up to 10 people | Recruit a pool of 15+ testers before M2 ends; use scripted clients for load tests |

### Open decisions

Review these in M0. Work continues on the recommendation until then.

| Decision | Recommendation | Why it matters |
| --- | --- | --- |
| Engine | Godot, tested in M1 | Changing later means rebuilding most of the 3D work |
| Visual style | Stylised, low detail | Realism multiplies art cost and favours Unreal |
| Importance of guns | Rare and simple | Shooter-quality gunplay is a large project of its own |
| Proximity voice | Yes, from M3 | Private and overheard talk drives suspicion, but adds technical and moderation work |
| Threat | Infected as a placeholder | Shapes setting, art and AI; an original threat would stand out |
| Solo mode | Practice only, no betrayer | A convincing AI traitor is a project of its own |
| Hosting | Player-hosted, with a separate server for large groups | Running servers for players has an ongoing cost; self-run servers need setup help |
