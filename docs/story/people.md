# People

Draft, 2026-12-30. Names and backstories for the 10 player characters, and 16 people who may be in the depot from the start. Strengths, weaknesses and secret abilities are in `docs/characters.md` and `data/characters.json`; this file only adds the person.

**On the card** is the text on the character card. **What people wonder** is a line for the back of the card, which everyone can read. It gives the others a reason to doubt you, whichever side you are on, and it never hints at your real role.

All names and texts are our own, and written to fit the owner's portraits.

## The 10 characters

| Id | Name | Age | Before |
| --- | --- | --- | --- |
| `nurse` | Ingrid Vale | 54 | Night nurse |
| `mechanic` | Tobias Renn | 47 | Ran the workshop |
| `runner` | Kira Halden | 19 | Long-distance runner |
| `cook` | Bertram Lund | 63 | Cooked at the school |
| `hunter` | Astrid Kolbeck | 72 | Hunted and kept to herself |
| `teacher` | Emil Sandgren | 36 | Taught at the school |
| `driver` | Ruth Varga | 44 | Drove lorries in the north |
| `priest` | Henrik Moss | 57 | Parish priest |
| `police_officer` | Marek Dahl | 34 | One of two officers in town |
| `electrician` | Samuel Ferro | 28 | Kept the power lines up |

### Ingrid Vale, nurse

**On the card:** Thirty years of night shifts taught Ingrid to walk quietly and lie kindly. When the hospital was emptied, she stayed with the ones who could not be moved. She was there for nine days. She came out alone, and still wears the badge.

**What people wonder:** Nobody has asked her what happened on the ninth day.

### Tobias Renn, mechanic

**On the card:** Half the cars in Holmfall have been under Tobias's hands, and most of them now stand dead in the street. He boarded up the depot in a single night, swearing the whole time. The burn on his cheek is new. He says it was a battery.

**What people wonder:** He knows which boards are weak, because he put them there.

### Kira Halden, runner

**On the card:** Kira was training for a race that will never be held. She ran the forty kilometres from the coast in one night, along the railway, with something behind her for most of it. She still cannot sit still. She sleeps with her shoes on.

**What people wonder:** Four of them set out from the coast. She says that she was the fastest.

### Bertram Lund, school cook

**On the card:** Bertram fed two hundred children a day and knew who had not had breakfast. He gave away the last of the school's stores in the first week, to anybody who asked. He has regretted it every night since, and he would do it again.

**What people wonder:** He always says that there is enough. He is the only one who has counted.

### Astrid Kolbeck, hunter

**On the card:** Astrid lived above the tree line and came down twice a year, for salt and cartridges. She noticed that the birds had left a week before anybody else noticed anything. She came to town to warn people. By then there were few left to warn.

**What people wonder:** She could have stayed up there. She has never said why she did not.

### Emil Sandgren, teacher

**On the card:** Emil kept the school open for two weeks after the others had closed, because some of the children had nowhere to go. All of them were fetched in the end. He mended his glasses with wire and goes on marking the days on a blackboard that nobody looks at.

**What people wonder:** He says that every child was fetched. He does not say by whom.

### Ruth Varga, lorry driver

**On the card:** Ruth was carrying medicine when the road closed. She walked the last stretch through the snow with as much of it as she could bear, and handed it over without a word. Her nose was broken on the way. The lorry is still out there, somewhere to the north.

**What people wonder:** Nobody has seen the lorry, or knows what else was in it.

### Henrik Moss, priest

**On the card:** Henrik buried thirty-one people in the first month, and then the ground froze. He still knows all the names. People come to him because he listens, and because his voice does not shake. He has not opened his book since the last grave.

**What people wonder:** Everyone has told him something. He has told nobody anything.

### Marek Dahl, police officer

**On the card:** There were two officers in Holmfall. Marek was the one who came back from the bridge. He handed out what was left in the station, kept no list, and took off his badge the same evening. He still stands by the door when people argue.

**What people wonder:** The other officer had the keys to the weapons locker.

### Samuel Ferro, electrician

**On the card:** Samuel was up a pole outside town when the lights went out behind him, one street at a time. He got the generator running with parts from a milking machine. He hardly sleeps. At night he sits with the radio, turning the dial a little at a time.

**What people wonder:** Sometimes he answers it. He says he is only testing.

## People in the depot

Who the NPCs are at the start of a match. The game draws as many as the mission asks for. **The hidden trait is drawn separately**, so nobody can learn that the baker is always the thief. The remark is something they may say when you come close, and it says nothing about the trait.

| Name | Before | Remark |
| --- | --- | --- |
| Oda Brandt | Baker | "I still wake at three. There is nothing to bake." |
| Leif Tanner | Railwayman | "The last train was on time. I remember that." |
| Mina Korhal | Seamstress | "Give me the coat. No, take it off first." |
| Gustav Rehn | Retired surveyor | "This building leans. It has always leaned. It will be fine." |
| Paula Winther | Bus driver | "I had nine passengers. I know where I let off every one." |
| Ansgar Boll | Farmer | "I opened the barn doors before I left. That was all I could do." |
| Tilde Marsh | Hairdresser | "People still sit down and tell me things." |
| Ivo Lindqvist | Night watchman | "I was never frightened of the dark. I was paid not to be." |
| Signe Hollis | Postwoman | "I have fourteen letters left. The streets are there. The people are not." |
| Rafael Stern | Piano tuner | "Listen. No, now it has stopped." |
| Berit Aune | Midwife | "I have seen worse nights. Not many." |
| Karl-Otto Fenn | Butcher | "Do not ask me what I would do. You know what I would do." |
| Nadja Ravn | Student | "I had an exam on the day it started. I was so worried about it." |
| Hugo Sellin | Caretaker | "I have keys to every house in this town. It feels wrong to have them." |
| Yrsa Falk | Fisherwoman | "The ice is singing. That means it is getting thicker." |
| Edvin Kroll | Bank clerk | "I counted other people's money for thirty years. Now I count tins." |

16 people are enough for the full version of [The Flock](missions.md). Other missions need fewer, and strangers met in town can use the rest.

## For whoever builds it

- Names, ages and texts belong in `data/`, next to the traits: `name`, `age`, `before`, `story` and `wonder` for a character, and `name`, `before` and `remark` for an NPC.
- A new survivor who comes back at dawn after a death is the same player with the same role, but cannot be the same person. Suggested: draw one of the characters that nobody uses.
- The names used as examples in `docs/events.md` (Marta, Jonas, Osk) are not used here.
- **Portraits:** the nurse and the mechanic have a red cross on the sleeve. It is a protected symbol, so turn it green or remove it in the game's copies, as was done with the first aid tin.
