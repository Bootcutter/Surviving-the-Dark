# Missions

Draft, 2026-12-30. A mission is the group goal of one match: a story, a starting situation and a rule for winning. The host picks one or lets the game draw one. Nothing here is built yet, except the bare rules of the first two.

The other texts: [hidden and betrayal missions](secret-goals.md), [people](people.md), [items](items.md).

**How to read this.** In the texts, **bold numbers** come from the tables and are filled in by the game, so changing a number never means changing a text. Every number is a starting guess for 4 players and belongs in `data/`. Rows marked *scaled* grow with the number of players, as supplies do today.

**The setting.** Holmfall, a small railway town cut off by snow. The survivors live in the old goods depot below the embankment. "The depot" is what they call the base. Both names are suggestions.

## The six missions

| Id | Mission | You win when | Starting NPCs | Build | What it needs |
| --- | --- | --- | --- | --- | --- |
| `radio_mast` | A Voice in the Static | The radio is repaired and one more night is held | 2 | **First** | Works today, without the NPCs |
| `stockpile` | The Long Count | Enough food and fuel lie on the shelves at dawn | 2 | **First** | Works today, with the changed numbers below |
| `flock` | The Flock | Enough of the people you started with are alive after night 5 | 8, later 16 | **Next** | First version of NPCs |
| `fever_ward` | Five Beds | Enough patients are cured | 6, of whom 5 are sick | **Next** | NPCs who lie in bed and can be treated |
| `three_fires` | Three Fires | Three signal fires burn through enough nights | 2 | Later | Three places in town where a fire can be lit. Works without NPCs |
| `shelter` | Room for Five | Five strangers were taken in and four are alive after night 5 | 1 | Later | Strangers in town who can be led home (WP-13, WP-15) |

The plan asks for 5 group goals in version 1, so this is one more. `radio_mast`, `stockpile` and `shelter` are the plan's own three.

## What everyone sees

**Choosing.** The host's menu lists the missions that are ready, with *Surprise us* at the top. The story hangs on the mission board before the bell is rung, so people can read it while they choose characters.

**The mission board** hangs by the bell and shows four things: the title, the story, *To win* and how far you have come. By my estimate the boards we have now fit about 200 characters. The story and *To win* together are up to 330, so this one needs to be larger or have smaller letters.

**The house rules** hang beside it and are the same in every mission:

> **HOUSE RULES**
> We have **5** nights. Do what the mission asks before they are over.
> Everyone eats **1** food a night. Someone has to cook it.
> Fill the crisis crate before dark.
> If morale reaches 0, or nobody is left standing, it is over.
> Everyone here wants something. Not everyone will say what.

**How a match is lost**, for every mission: morale reaches 0, everyone is dead at once, or night 5 ends and the mission is not done.

---

## 1. A Voice in the Static

**On the board**

> Every night at the same hour, someone reads out names on the radio. Yesterday they read one of ours. We can hear them, but they cannot hear us. If the set is repaired, we can tell them where we are, and hope they are who they say they are.
>
> **To win:** Bring **12** spare parts to the radio. Then hold the depot for one more night.

**The situation.** Two people are with you from the start. The radio stands in the depot, half taken apart. Parts are also what boards are made of, so every repaired wall delays the call.

**When it ends.** Won: *A voice reads out all our names, slowly, and asks us to leave a light on.* Lost: *The names are read out again. Nobody answers.*

| Number | Value | Note |
| --- | --- | --- |
| `needs.parts` | 12, scaled | As today |
| `nights_to_hold` | 1 | As today |
| `starting_npcs` | 2 | 0 until NPCs exist |

## 2. The Long Count

**On the board**

> The road will not open before spring. Someone did the sums on the back of a door: this much food, this much fuel, this many of us. The sums only work if we stop living from day to day. Nobody has crossed out a name yet.
>
> **To win:** Have **14** food and **8** fuel on the shelves at dawn, after night **3** or later.

**The situation.** Two people are with you. What wins the match is also what keeps you alive, and every shelf stands open to everyone.

**When it ends.** Won: *The sums are done again, and this time they work.* Lost: *The door with the sums on it was burnt for heat.*

| Number | Value | Note |
| --- | --- | --- |
| `needs.food` | 14, scaled | 20 today. See Food below |
| `needs.fuel` | 8, scaled | 10 today |
| `earliest_night` | 3 | New. Otherwise one good day at the market can end the match |
| `starting_npcs` | 2 | 0 until NPCs exist |

## 3. The Flock

The owner's idea.

**On the board**

> They came along the railway in the night, holding on to a rope so that nobody would get lost. There were more of them when they set out. Now they sit along our walls and do not ask for anything, and that is worse than if they did.
>
> **To win:** At least **10** of the **16** must be alive in the depot after night **5**.

**The situation.** The depot is full from the first minute. There is not enough food for everyone to the end, and all of you can count. They sleep on the floor of the hall, run from zombies, and get in the way. Three of them can work. You may send people away, but each one costs morale and no longer counts.

**When it ends.** Won: *The rope is still hanging by the door. Nobody has asked for it back.* Lost: *In the morning the hall was quiet, and there was plenty of room.*

**What it needs that we do not have.** The plan allows at most 8 NPCs, and the depot has 8 beds. I suggest two steps:

| Number | Small flock (next) | Full flock (later) | Note |
| --- | --- | --- | --- |
| `starting_npcs` | 8 | 16 | Not scaled. 16 needs a new limit, for this mission only |
| `must_live` | 6 | 10 | |
| `workers` | 2 | 3 | The rest have no trait and no job, which makes them cheap to build and run |
| `food_per_npc` | 1 | 0.5 | Per night |
| `start_stock.food` | as other missions | 24, scaled | Replaces the normal 6 |
| `town_food_factor` | as other missions | 1.25 | |
| `morale.unfed_npc` | −5, as today | −1 | With −5, one hungry night with 16 people ends the match |
| `morale.npc_death` | −8, as today | −3 | |
| `morale.sent_away` | −3 | −3 | From the event list |
| `alive_at_once` | 40, as today | 32 | Zombies. 16 + 32 is as many bodies as the planned 8 + 40, which is what the engine test covers |

The small flock stays inside the plan's limits and shows whether the mission is fun. The full flock needs three things: the owner's yes to more than 8 NPCs, a load test with 16 NPCs and 32 zombies, and places to sleep on the floor.

All of them are adults, because the event rules say that children are talked about and never shown in danger.

## 4. Five Beds

**On the board**

> It began with a cough, and we all said it was the cold. Now five of us cannot stand. It can be cured, if they get medicine twice with a night of rest between. There is enough for most of them. We have not told them that.
>
> **To win:** Cure at least **4** of the **5** patients before night **5** ends.

**The situation.** The sick bay is full. Patients cannot work, flee or defend themselves, and every wound you treat takes medicine from somebody. The sixth person is healthy and sits with them.

**When it ends.** Won: *Somebody complained about the food this morning. It was the best thing we have heard all week.* Lost: *We need the beds for something else now.*

| Number | Value | Note |
| --- | --- | --- |
| `patients` | 5 | Not scaled |
| `must_be_cured` | 4 | |
| `doses_each` | 2, with a night between | |
| `treat_seconds` | 8 | As for wounds |
| `worsens_on_day` | 3, 4, 4, 5, 5 | One day per patient. If not cured by dusk that day, they die in the night. They look clearly worse from the dawn before |
| `start_stock.medicine` | 4, scaled | Replaces the normal 2 |
| `crises_left_out` | `fever` | It would be the same story twice |
| `starting_npcs` | 6 | 5 patients and 1 healthy |

For 7 or 10 players this mission may be too easy, because medicine is scaled and patients are not. Test it at 4 first.

## 5. Three Fires

**On the board**

> There are people out in the white between here and the next town. We heard them on the radio, walking in circles. If three fires burn at once, at the water tower, the silos and the brickworks, they can work out where we are. So can everything else.
>
> **To win:** Keep all three fires burning through **3** nights.

**The situation.** The fires stand to the north, west and south, far from each other and from the depot. Each has to be lit at dusk, when it is cold and you ought to be home. Fuel that burns out there does not warm anyone in here.

**When it ends.** Won: *Shapes came out of the snow at first light. They were walking in a line.* Lost: *The voices went on for a while. Then there was one, and then there was the static.*

| Number | Value | Note |
| --- | --- | --- |
| `fires` | 3 | Not scaled |
| `fuel_per_fire` | 1, scaled | For one night |
| `nights` | 3 | They do not have to follow each other |
| `light_from` | dusk | A fire lit in the day has burnt out by night |
| `light_seconds` | 5 | |
| `put_out_seconds` | 3 | Anyone can put one out. It leaves wet ash and footprints |
| `starting_npcs` | 2 | 0 until NPCs exist |

## 6. Room for Five

**On the board**

> We turned a man away in the first week, because we were frightened. In the spring, when the snow goes, we will find out how far he got. There are others still out there. We have the beds. This time we will open the door.
>
> **To win:** Take in **5** strangers, and have at least **4** of them alive after night **5**.

**The situation.** You start almost alone, with empty beds. Every stranger is another mouth, another pair of hands and a person you know nothing about.

**When it ends.** Won: *All the beds are taken. Someone has started to complain about the snoring.* Lost: *The beds are made. Nobody can bring themselves to use them.*

| Number | Value | Note |
| --- | --- | --- |
| `strangers` | 5 | As today |
| `alive` | 4 | As today |
| `town_strangers` | 8 | How many can be found in all, so that missing one does not lose the match |
| `extra_town_tins` | 8, scaled | |
| `starting_npcs` | 1 | 5 strangers and 1 make 6 of the 8 places |

---

## The people you start with

Every mission begins with a few people in the depot once NPCs exist, from the list in [people](people.md). Each has a name, a face and an old job, and a hidden trait that is drawn separately, so nobody can learn who the thief is.

**The smallest version that is worth playing:**

1. They walk between a bed, the kitchen, the stove and a job, and go inside when night falls.
2. They eat, and going unfed costs morale, as for players.
3. They flee from zombies, can be hurt, treated and killed.
4. One in two does one job a day, such as cooking, mending boards or refuelling.
5. Anyone can walk up to them and see their name.

Traits, trust, talking and theft can follow in WP-13 and WP-14.

| Number | Value | Note |
| --- | --- | --- |
| `per_starting_npc.start_food` | 2 | On the shelves from the start |
| `per_starting_npc.town_tins` | 3 | More tins in town, 1 in 5 of them spoiled |

An NPC eats 5 food in a match, and these two rows add about 4.4. So people cost you a little, and earn it back only if they work.

## Food: can the missions be won?

Worked out from today's `data/` for 4 players: 37 food in town, a fifth of it spoiled, and 6 on the shelves. That is about **36 good food** in the whole match. The share below is how much of all food that exists you need in order to win after that night, if everyone eats every night. The crisis that asks for 6 food is not counted.

| Mission | Good food | Night 1 | Night 3 | Night 4 | Night 5 |
| --- | --- | --- | --- | --- | --- |
| Stockpile as it is today, 20 food, no NPCs | 36 | 67% | 90% | **101%** | **112%** |
| The Long Count, 14 food, no NPCs | 36 | Not allowed | 73% | 84% | 96% |
| The Long Count, 14 food, 2 NPCs | 44 | Not allowed | 72% | 86% | 99% |
| A Voice in the Static, 2 NPCs | 44 | 14% | 41% | 54% | 68% |
| Small flock, 8 NPCs, nobody dies | 71 | 17% | 51% | 68% | 85% |
| Full flock, nobody dies | 61 | 20% | 59% | 79% | 98% |
| Full flock, down to 10 from the start | 61 | 15% | 44% | 59% | 74% |
| Five Beds, 6 NPCs | 62 | 16% | 48% | 65% | 81% |

**Two things to know about the game as it is now:**

- **The stockpile goal cannot be reached late.** After night 3 it needs more food than the town holds, but a group that empties the market on day 1 could in theory win after one night. The new numbers and `earliest_night` address both.
- **All five crises come in every full match,** because there are five days and none comes back before all have been used. Together they ask for 7 parts, and the radio needs 12, out of 20 in the whole match. That leaves one for mending the walls, so this mission is far easier to win early, or by letting a crisis fail.

Half rations (WP-45) make all of this more forgiving.

## For whoever builds it

- `data/group_goals.json` can grow into this: add `story`, `to_win`, `won`, `lost`, `starting_npcs` and an `overrides` part that replaces values from `match.json` and `loot.json`. Difficulty levels (WP-47) can use the same way of replacing numbers.
- `ready: false` already keeps a mission out of the draw. The menu should use it too.
- New goal types: `keep_alive` (flock), `cure` (Five Beds) and `keep_lit` (Three Fires). `shelter` exists.
- `earliest_night` is a small change in `MatchRules._is_goal_met()`.
- When players leave, demands shrink at dawn as they do now. Numbers of people do not.
