# Hidden missions

Draft, 2026-12-30. Every player gets one hidden mission: 15 are for loyal players and 5 are for betrayers. Design input for WP-10 and WP-11. Nothing here is built yet.

**Bold numbers** in the texts come from the tables and are filled in by the game. They are starting guesses and belong in `data/`.

## The rules

- **Loyal:** you win fully if the group's mission succeeds and you have done your own. Only the group's mission is a partial win.
- **Betrayer:** you win only if the group's mission fails on day **3** or later and you have done your own. Wrecking everything on day 1 is a loss for you too.
- **Everyone looks a little guilty.** Nearly every loyal mission makes you do something that a betrayer might do.
- **A mission is never proof.** Loyal and betrayal missions look alike on screen: the same card, about the same length, no colour or heading that gives the side away. Only the text says it.
- If you die and come back, you keep your mission and what you have done, but not what you carried.
- They are revealed to everyone at the end.

## Seeing your own

- **At the start:** when the bell rings, a folded note opens on your screen for a few seconds. Nobody else sees it, or sees you reading it.
- **At any time:** the note lies at the edge of the inventory screen (Tab). Hold the mouse button on it to unfold it, and it closes when you let go. That keeps it safe from someone who looks over your shoulder.
- **How far you have come** is written at the bottom, such as "The school: done". Only you get it.

## Which to build first

| Build | Hidden missions | Betrayal missions |
| --- | --- | --- |
| **First** | The Promised Dose, No One Beside You, Packed for the Road | The Buyers |
| **Later** | The other 12 | The other 4 |

The first four use what the game has today: pockets, worn gear, places in town and things lying on the ground. The Buyers also needs a few marked hiding places on the map. They do not even need lockers. Together they cover hoarding, sneaking off, arming yourself and carrying supplies away, so a loyal player and the betrayer can be caught doing the same thing.

## Hidden missions: loyal

### First

**1. The Promised Dose**
> You promised someone medicine, a long way from here, and you are late. You do not know if they are still alive. You would rather arrive too late than arrive with nothing.
>
> *Have **2** medicine on you when the match ends.*

**2. No One Beside You**
> You have not been alone since this began. Someone is always breathing in the next bed. You need to hear what your own thoughts sound like, before you forget. Do not explain it. It would only worry them.
>
> *Be alone for **60** seconds in each of the **3** places: the petrol station, the school and the market.*

**3. Packed for the Road**
> Every place you have stayed in has fallen, and each time you left with nothing. Not this time. You hope the depot holds. You will help it hold. But you will be dressed when the door goes.
>
> *When the match ends, wear a winter coat and have a weapon and **2** good food on you.*

### Later

**4. The Hungry Years**
> You have starved before, long before the snow. You know what people say about sharing, and you know what they do in the third week. A few tins behind a locked door is not stealing. It is remembering.
>
> *Have **4** good food in your locker when the match ends.*

**5. Count Your Rounds**
> There is always one moment when it matters, and it always comes after the last cartridge is gone. Let them shout for it. Let them think there is none. You will know when it is time, and it is not yet.
>
> *Have **1** full box of cartridges on you when the match ends.*

**6. What Walks Out There**
> Someone you knew is out there with the others. You have seen the coat. They only come close at night, and you need to see the face, once, to be sure. You have not told anyone, because they would stop you.
>
> *Spend **90** seconds outside the depot at night, all in all.*

**7. Let Them Carry It**
> You gave everything to the last group, and they let you. You came out with nothing, and they came out with your share. This time you will find out if a group can stand up when you are not holding it.
>
> *On **2** days, put nothing in the crisis crate, and have the crisis solved anyway.*

**8. The One That Held**
> The last time, it was one window. You had said it would hold. There is an opening here just like it, and you cannot sleep for looking at it. The others can be mended by others. This one is yours.
>
> *Your opening must be fully boarded at **2** dawns. Your note says which one it is.*

**9. The Blue Box**
> You hid a small blue box in this town before the snow came. What is in it would not feed anyone. If someone else finds it, they will ask, and you will have to decide what to say.
>
> *Find your box in town and have it on you when the match ends. Your note says which place it is in.*

**10. The One You Brought Home**
> You left somebody behind once, and told the others there was nobody there. You have never put that right and you never will. But you can open a door for someone else, and see to it that they live.
>
> *Bring at least **1** stranger home. Nobody you brought home may die.*

**11. Someone in Your Corner**
> You have seen how these things end. One day they need somebody to blame, and it goes fast. When that day comes, you want people in the room who will say your name kindly. Start early. Be generous.
>
> *At the end, **2** people in the depot must trust you at **70** or more.*

**12. An Old Score**
> One of the people here does not remember you. You remember them. You do not want blood, you have seen enough of it. You only want to lie down at night without hearing that voice through the wall.
>
> *The person named in your note must have left the depot alive before the match ends.*

**13. No More Shots**
> You know what a rifle does to a frightened room. First it makes people feel safe, and then it makes one of them important. Nobody will agree with you until it is too late. So do not ask them.
>
> *Get hold of a rifle, and see to it that no rifle is in the depot, or with anyone, when the match ends.*

**14. One Dark Night**
> They come to the light. You have watched them turn their heads when the generator starts. Nobody believes you, because nobody wants to sit in the dark to find out. One night would prove it. Only one.
>
> *Let the depot go through **1** whole night without power.*

**15. The Last Lesson**
> People here burn books to keep their hands warm. You understand it. You have done it. But somebody will have to know things afterwards, and it will not be enough to have survived. Save something for them.
>
> *Have **2** unread skill books in your locker when the match ends.*

### Numbers and needs

| # | Id | Numbers | Needs | Looks like |
| --- | --- | --- | --- | --- |
| 1 | `promised_dose` | `medicine` 2 | Nothing new | Skimming medicine |
| 2 | `alone_in_town` | `seconds` 60, `places` 3, `metres_to_others` 20 | Nothing new. Only players count, not zombies | Sneaking off to meet someone |
| 3 | `packed_for_road` | `good_food` 2, `weapons` 1, `coat` 1 | Nothing new. The rifle counts as a weapon | Planning to run |
| 4 | `hungry_years` | `good_food` 4 | Lockers (WP-10) | Skimming food |
| 5 | `count_rounds` | `boxes` 1 | Nothing new | Lying about ammunition |
| 6 | `out_at_night` | `seconds` 90 | Nothing new | Luring zombies |
| 7 | `let_them_carry` | `days` 2 | The host must remember who put things in the crate, and tell nobody | Freeloading |
| 8 | `one_that_held` | `dawns` 2, `openings` 1 | Nothing new. The opening is drawn | Wasting parts, or knowing where they will attack |
| 9 | `blue_box` | `boxes` 1 | One new item, hidden at a drawn search spot | Hiding a find |
| 10 | `brought_home` | `strangers` 1, `may_die` 0 | Strangers (WP-13) | Forcing a mouth on the others |
| 11 | `in_your_corner` | `npcs` 2, `trust` 70 | Trust (WP-13) | Recruiting |
| 12 | `old_score` | `npcs` 1 | NPCs who can be sent away or leave (WP-13, WP-14) | Setting people against each other |
| 13 | `no_more_shots` | `rifles_in_depot` 0 | Nothing new | Stealing the best weapon |
| 14 | `one_dark_night` | `nights` 1 | Nothing new | Sabotage |
| 15 | `last_lesson` | `books` 2 | Skill books (WP-46), lockers | Keeping skills from the others |

## Betrayal missions

### First

**1. The Buyers**
> There are people beyond the silos who keep their word, as long as you pay. The price is supplies, left where they can find them. When the depot is gone they will come for you. You have seen what happens to people without friends.
>
> *Leave **6** supplies at your hiding place in town, and have them there when the group's mission fails, on day **3** or later. Your note says where it is.*

### Later

**2. Three Who Listen**
> They are tired of being told what to do by people who are as frightened as they are. You can hear it in how they put down their cups. They do not need food. They need somebody to say that it is not their fault.
>
> *Have **3** people in the depot on your side when the group's mission fails, on day **3** or later.*

**3. They Were Ours Once**
> You kept one of them for eleven days, in a cellar, and it knew your voice. You are certain of it. They are not enemies, they are only outside. Somebody nailed up the openings, and somebody will have to open them.
>
> *Zombies must get into the depot on **3** nights, and the group's mission must fail on day **3** or later.*

**4. One Seat**
> A pilot told you there is one seat, and what it costs. You asked if there could be two. You have gone over it every night since, and it always comes out the same. Look them in the eye until then. You owe them that.
>
> *When the group's mission fails, on day **3** or later, be alive outside the depot in a winter coat, with **2** medicine and **1** fuel on you.*

**5. The Slow Way**
> You have seen a place like this go bad all at once, with fire and screaming. You will not do that to them. It is kinder if it comes little by little, from the food, from the cold. They will hardly notice who.
>
> *Put something harmful in the crisis crate on **3** days, and have the group's mission fail on day **3** or later.*

### Numbers and needs

| # | Id | Numbers | Needs | Clue it leaves | A loyal player who does the same |
| --- | --- | --- | --- | --- | --- |
| 1 | `the_buyers` | `supplies` 6, `metres` 3, `earliest_day` 3 | A few marked hiding places in town, one of them drawn | The supplies lie there. Anyone who finds them can carry them home, or wait | The Promised Dose, Packed for the Road |
| 2 | `three_who_listen` | `npcs` 3, `earliest_day` 3 | NPCs who can be recruited (WP-11, WP-13) | They were seen together, and the NPC acts differently | Someone in Your Corner |
| 3 | `ours_once` | `nights` 3, `inside_each_night` 3, `earliest_day` 3 | Nothing new. Loosened boards (WP-11) make it fairer | Tool marks, or a sturdy door left open | What Walks Out There |
| 4 | `one_seat` | `medicine` 2, `fuel` 1, `coat` 1, `earliest_day` 3 | Nothing new | They are packed, and stay near the doors | Packed for the Road |
| 5 | `slow_way` | `days` 3, `earliest_day` 3 | The host must remember who put things in the crate, and tell nobody | Something harmful was in the crate, without a name | Anyone who did not check their tins |

The Buyers is the plan's raider contact, and Three Who Listen is its cult leader. One change to the plan: it says that the colony must *collapse* for the raider contact. I wrote "the group's mission fails", so that all five follow the same rule.

## Dealing them out

- Nobody gets a mission that cannot be done in this match. Each one lists what it needs, and the draw leaves it out if the mission, the number of players or the build lacks it.
- No two players get the same one while others are left. With only 3 to deal, 4 loyal players will share one, which is fine for testing.
- Two betrayers get different missions, or at least different hiding places.
- Personal numbers are not scaled with the number of players, because each player still has the same pockets.

## Worth watching when people play

- **Medicine.** 4 players have 10 in the whole match and the fever takes 3, so two hoarders are felt at once. That is the idea, but it may be too much in Five Beds.
- **They Were Ours Once** may happen by itself when the nights are hard. If so, raise `inside_each_night`.
- **Let Them Carry It** and **One Dark Night** can come true without the player doing anything. If they feel empty, they need a sharper rule.
- The plan's target is that 40–60% of loyal players manage their own mission.
