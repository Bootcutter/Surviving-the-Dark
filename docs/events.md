# In-game events

Preliminary list, 2026-12-30. Nothing here is built yet. It is the design input for WP-15 (event system) and leans on WP-13 (NPCs). All numbers are starting guesses and will live in `data/`.

**Decided by the owner (2026-12-29):** events play out in the 3D world as much as possible, taking cues from the board game that inspired this one. They are different from the daily crises.

**Originality:** we borrow the kind of dilemma, not the content. Every event below was written for this game. Do not add events, names or text from Dead of Winter.

## Events are not crises

| | Daily crisis | Event |
| --- | --- | --- |
| How you learn of it | Announced to everyone at dawn, on the board | Someone sees, hears or finds something. Nothing is announced |
| Who it concerns | The whole colony | Whoever is there |
| What it asks for | A known list of supplies | A decision, usually with no clearly right answer |
| Deadline | Dusk, always | Its own: a voice that weakens, a wound that spreads |
| What failure costs | Known beforehand | Not known. Clues hint at it |
| Can be ignored | At a known price | Always, and that counts as a choice |

An event never asks for a delivery to the crate, and no event is about the heating, the roof, a fever, spoiled rations or a great crowd. Those belong to the crises.

## What we take from the board game's kind of dilemma

| Around a table | In our world |
| --- | --- |
| An event waits, unseen, for a player to do a certain thing | Hidden triggers: where you go, what you carry, who you are with, what you did earlier. Two players who search the same shop can meet different things |
| One player faces the choice while others listen | Whoever is there decides by acting. Others can watch, help or get in the way |
| Some choices belong to the group | Anything brought into the base becomes everyone's problem. You can ring the bell and argue, but there is no vote button: it is settled when someone acts |
| What is good for you may be bad for the colony | The rewards often fit someone's secret goal, so a loyal player has a reason to choose badly |
| Mercy costs supplies and mouths to feed | The same, and the colony remembers |

## How you play an event

**You act with what you already do.** Look, walk, carry, hand something over, open or close a door, help someone up, strike, stay or leave. Speed counts: arriving late is an outcome.

**The only menu is on a person.** Interact with someone and a few short lines appear by them, such as *Ask*, *Examine* and *Come with me*. The world keeps running, others can hear what you say, and walking away closes it.

**No odds, no labels.** The game never says "event", never shows a percentage and never lists the results. It shows signs: a limp, a hand kept in a sleeve, a story that does not fit.

**Skill and care change the odds.** More medicine, a second pair of hands, better tools or a faster arrival all help. The dice only settle the rest.

**Only witnesses know.** Nothing goes to the other players' screens. At most, the count at dawn shows that something is missing or that there is one more mouth to feed.

## Two events in full

### The bite

An NPC has been bitten. The best first full event to build once NPCs exist.

**How it starts.** Always from something that happened: a breach at night, a trip outside, or a stranger who was let in without being examined.

**The signs.** That day: a limp, or a hand kept out of sight. Next morning: no appetite, sweating, staying away from others. That night they may turn, inside the base.

**Finding out.** Take them to the sick bay and examine them for 10 seconds. An NPC who does not trust you refuses, which is a clue too. Only the one who examines is told. Someone standing close can see it for themselves.

| What you do | How it plays | How it can end |
| --- | --- | --- |
| Treat | Hand over medicine, one dose at a time. They look a little better or they do not | About 35%, 60% or 80% survive with 1, 2 or 3 doses. Half that if you start the next day |
| Amputate | First day only, arm or leg only. Needs a tool; loud | About 60% survive alone, 85% if someone holds them still. Without a dose of medicine afterwards they may bleed to death. They then work at half speed |
| Send them away | Walk them out through a sturdy door. If they trust nobody it takes two of you. You can give them food or a coat | They may die, turn, or come back: see The one you sent away. A gift makes that far less likely |
| Kill | Quick and certain | An unproven bite counts as killing an innocent. If others were shown the bite first, it counts like killing a proven killer |
| Keep it quiet | Say nothing, or say they are fine | They trust you more. If they turn, whoever saw you examine them will say so |
| Do nothing | Nobody notices, or nobody says | They turn at night in the sleeping area |

**What makes it hard.** Three doses is a whole fever crisis. The bitten one may be your best guard, or the one your secret goal needs alive.

**For a betrayer.** Say that a healthy NPC is bitten, say that a bitten one is healthy, or "treat" them and pocket the medicine.

**Still open.** I assume that only NPCs can be infected. Players who can be bitten would add fear and good lies, but also deaths that feel unfair. Try it on NPCs first.

### The voice

Someone is calling for help in town.

**How it starts.** You hear it from a direction, by day, usually at the school or the market. It does not show on any screen.

**The clock.** The calls get weaker and stop after about 2 minutes. Come early and you find a frightened person. Come late and you find a wounded one, or a body and a clue about who they were.

**The signs.** A real call changes and answers when you shout back. A lure repeats itself. Look for blood going in, too many footprints, a door that is already open.

| What you do | How it can end |
| --- | --- |
| Go in and help | A helper, a freeloader, a wounded guest who needs medicine, or an ambush |
| Give food, then leave | They survive on their own. They may repay it, or lead others to you |
| Question them at a distance | You learn more, and use up the time they have |
| Take them home | A slow walk with someone who cannot fight |
| Walk away | It stops. If they live, they remember the coat you wore |

**At the door.** Everyone who is home now has a say: let them in, examine them for bites first, or leave them outside. The one who found them knows things that the others do not.

**A bum is not a dead loss.** A freeloader can improve if treated well, as the plan says, and is still another pair of eyes that sees who takes what.

## The list

30 events, which matches the plan's target for version 1. **First 12** marks what I would build first. **NPC** means that it needs NPCs or strangers (WP-13).

### Strangers

| # | Event | What you notice | What you can do | What may come of it | Needs | First 12 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **The voice** | Someone calls for help in town | See above | See above | NPC | Yes |
| 2 | **Knocking after dark** | During a night attack, someone knocks on a sturdy door and begs | Open, talk through the door, stay silent | A person saved, zombies through the open door, or a body on the step at dawn | NPC | Yes |
| 3 | **All three or none** | Three people who will not be split up; one is too ill to work | Take all, take none, share supplies, try to talk one round | Two good workers and a patient, or three mouths too many | NPC | |
| 4 | **The sled trader** | A trader pulls a sled through town and swaps goods | Trade, haggle, rob, ask where it all came from | Comes back with better goods, or never again. Robbery is remembered | NPC | |
| 5 | **Already taken** | Someone lives in the place you came to search, and asks you to go | Leave, share, trade, drive them out | An ally in town, a fight, or empty shelves next time | NPC | |
| 6 | **The last bus** | An old man waits at a stop for a son who is not coming | Sit with him, lie, carry him home, leave a coat | He joins, he stays and freezes, or he tells you what he has seen on the road | NPC | |
| 7 | **Second footprints** | On your way home, there are fresh prints next to your own | Turn round, wait round a corner, take a long way home, ignore it | A scared person who dares not ask, or raiders who now know the way | NPC | |

### In the base

| # | Event | What you notice | What you can do | What may come of it | Needs | First 12 |
| --- | --- | --- | --- | --- | --- | --- |
| 8 | **The bite** | A limp, a hidden hand | See above | See above | NPC | Yes |
| 9 | **Under the mattress** | Food hidden in a bed. Its owner went hungry earlier | Put it back, return it to the shelf, confront them, tell everyone | Trust, shame, or a real thief. It could also have been planted | NPC | Yes |
| 10 | **Packing at dawn** | An NPC is filling a bag to go and look for a sister | Let them go, give supplies, go along, stand in the door | They return with someone, they do not return, or they stay and resent you | NPC | |
| 11 | **The guard who won't sleep** | A guard is on a third night and is swaying | Take the watch, order them to bed, leave them to it | A grateful guard, or an opening that nobody watches | NPC | |
| 12 | **Screams at night** | A nightmare, loud enough to draw zombies | Sit with them, give medicine, take them to the far room, silence them by force | Calm, or a bigger night attack. Force is seen and remembered | NPC | |
| 13 | **"I saw you"** | An NPC says in front of others that you took something. They may be right | Show your pockets, open your locker, deny it, blame someone else | Cleared, or suspected. Refusing proves nothing, and everyone saw you refuse | NPC, WP-10 | Yes |
| 14 | **The last errand** | A dying NPC gives you a ring to take to a house in town | Promise and do it, promise and keep it, refuse | A thank-you hidden at the house, or word that you never came | NPC | |
| 15 | **The still** | Someone makes alcohol from the fuel | Join in, allow it, pour it out, take it over | Better morale, less fuel, and guards who sleep too well | NPC | |

### Out in the town

| # | Event | What you notice | What you can do | What may come of it | Needs | First 12 |
| --- | --- | --- | --- | --- | --- | --- |
| 16 | **Numbers on the radio** | A voice reads numbers over the radio | Write them down, answer, trace it, switch it off | A supply drop, a hidden place in town, or raiders who learn where you are | | Yes |
| 17 | **Fire in the distance** | A glow and smoke over the roofs | Go and look, watch from the roof line, ignore it | Survivors, burnt loot, or a quieter night because the zombies went there | | Yes |
| 18 | **Music in the market** | A song plays somewhere inside, and zombies gather round it | Switch it off, leave it on, take the player with you | A safer market, zombies kept busy, or a noise-maker for good or bad use | | |
| 19 | **The answering light** | A light blinks far off, and something in the base blinks back | Find the lamp, watch who comes to it, answer yourself | Someone lonely, someone selling you out, or a lamp left there to frame someone | | |
| 20 | **Keys on a dead man** | A zombie in uniform carries a ring of keys | Lure it out alone, fight it where it stands, leave it | A locked room opens, for whoever holds the keys. Nobody else needs to know | | Yes |
| 21 | **Under the shelf** | A stranger is pinned, and zombies are close | Lift together, amputate, promise to come back, leave | One person needs two of you to be saved. A broken promise is remembered | NPC | |
| 22 | **Back on Thursday** | Hidden supplies with a note: "For the kids. Back Thursday" | Take all, take some, leave it, add something | A family that comes home to it, or to nothing | | Yes |
| 23 | **The cold room** | Someone, or something, knocks inside a locked cold room | Knock back, listen, open it, wedge it shut | A person knocks back in rhythm. A zombie does not. The tired and frightened are hard to tell apart | NPC | |
| 24 | **A face they know** | An NPC recognises a zombie outside the boards | Hold them back, let them say goodbye, end it for them | Grief and trust, or someone who opens a door in the night | NPC | |

### What you did comes back

Each of these needs an earlier choice and says which one it was, by what people say or carry.

| # | Event | Caused by | What happens | What you can do | Needs | First 12 |
| --- | --- | --- | --- | --- | --- | --- |
| 25 | **The one you sent away** | Someone was thrown out with nothing | They ambush a lone player in town for food and warm clothes | Give it up, fight, talk, offer a way back | NPC | Yes |
| 26 | **A debt repaid** | You helped someone and asked for nothing | Supplies at the door, a warning, or an extra fighter on a bad night | Take it, share it, or keep quiet about it | NPC | Yes |
| 27 | **The toll** | You answered the radio, or robbed someone | Raiders come at dusk and want supplies | Pay, refuse, bluff, hand over what they came for | NPC | |
| 28 | **They want one of yours** | You took in a stranger with a past | Two armed people ask for that person by name | Hand them over, deny it, hide them, ask what they did | NPC | |
| 29 | **The burial** | A body lies in the base | People want it buried, and it is cold outside | Dig a grave, burn it with fuel, carry it far away, leave it | NPC | |
| 30 | **The other version** | You told the colony a story about what happened outside | Someone who was there turns up and tells it differently | Admit it, call them a liar, reach them first | NPC | Yes |

**Why these 12.** They cover strangers, the base, the town and follow-ups, reuse the same few actions, and work with the three places we already have. "Keys on a dead man" can use a locked room at the market until the police station has an inside.

**Five need no NPCs or strangers in their simplest form:** 17, 18, 19, 20 and 22. They could test the event system before WP-13 is finished.

## Rules that keep it fair

These add to the event rules in the production plan.

1. **Always a sign.** Every bad result can be suspected beforehand by someone who looks.
2. **Always a way out.** You can walk away until you commit.
3. **Something for everyone.** At most one event at a time per player, and rather for those who have not had one yet. Someone who stays home gets base events.
4. **Two or three a day.** One of them in the base. No new event starts in the last 30 seconds before night, except those that belong to the night.
5. **An innocent reason.** Whatever a betrayer can do in an event, a loyal player might also do.
6. **Children are talked about, never shown in danger.**

## For whoever builds it

- **Actions instead of choices.** The plan's example lists choices to pick from. Here an outcome hangs on an action in the world, such as `give:medicine`, `escort_out` or `ignored_for: 120`. WP-07 should allow for this in its data schema, so that it is not written for menus.
- **Shared actions to build once:** examine, hand over, hold still, escort, talk through a door, listen, amputate, bury. Of the 12 events, most use only the first five.
- **Secrets stay on the host.** A bite, a stranger's intentions or a chosen outcome is sent to nobody. The result of an examination goes only to those who could see it. The visible signs go to everyone.
- **Record what happened:** who did it, who saw it and which event it belongs to. The follow-ups, the NPCs' memory and the end screen all need it.
- **Causes:** hostile follow-ups (25, 27, 28) must name their recorded cause, as the plan demands.
- **Voices:** start with short sounds and captions. Recorded lines are a later and larger cost.

## Next

1. The owner strikes out, changes or adds events.
2. WP-13 provides NPCs who can walk, work, be examined and be led.
3. Build "The bite" first, all the way through and online, and play it before the other eleven.
