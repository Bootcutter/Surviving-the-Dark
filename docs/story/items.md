# Item descriptions

Draft, 2026-12-30. One text per item in `data/items.json`, for the inventory screen. At most 150 characters, so that they fit under the picture. What an item does is written by the game from its numbers, so no text repeats a number.

| Id | Name | Description |
| --- | --- | --- |
| `tin` | Food tin | The label is gone. Everyone has a guess about what is inside, and nobody says it aloud. |
| `food_crate` | Crate of food | Enough for a table of people. Takes both hands, and everyone sees you coming. |
| `fuel_bottle` | Bottle of fuel | Lamp oil, petrol, a little of both. It smells of the time when people went places. |
| `fuel_can` | Fuel can | Heavy, and it sloshes with every step. A warm night for everybody, if it gets home. |
| `medicine` | Medicine | Bandages, a few pills, half a bottle of something brown. Someone else's name is on it. |
| `parts` | Spare parts | Bolts, springs, wire, a gear from something that used to work. |
| `parts_crate` | Box of parts | Somebody sorted these once, by size, and wrote on every bag. Takes both hands. |
| `weapon` | Crowbar | Made for opening things. The tape on the grip is worn down by a hand larger than yours. |
| `coat` | Winter coat | It still smells of whoever had it before. After an hour outside, you stop minding. |
| `helmet` | Hockey helmet | A number is scratched out on the back. One side is cracked, and it held. |
| `rifle` | Hunting rifle | Old, clean and well looked after. Everything within hearing will know that you have it. |
| `cartridges` | Cartridges | A small box that rattles. Count them before you promise anybody anything. |

## Shown only to the one who holds it

A spoiled item keeps its normal name and text for everyone else. The host must send these lines only to the owner, as it does with "smells off" today.

| Id | Description |
| --- | --- |
| `tin`, spoiled | The lid bulges, and it smells sweet when you hold it close. Nobody else has noticed. |
| `food_crate`, spoiled | The top layer looks fine. Something underneath has been wet for a long time. |

## Not in the game yet

| Id | Name | Description | For |
| --- | --- | --- | --- |
| `book` | Skill book | Water-stained, with notes in the margin. Someone was in the middle of learning this. | WP-46 |
| `blue_box` | Small blue box | Locked, and light. Something slides about inside when you tilt it. | The Blue Box, a [hidden mission](secret-goals.md) |

The one looking for the blue box sees the same text as everyone else, so it gives nothing away.
