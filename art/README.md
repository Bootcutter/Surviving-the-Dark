# Art

Everything here except `midjourney` may be used, changed and shared freely, also in this public repository.

## From free libraries

| Folder | Source | Licence | Changes |
| --- | --- | --- | --- |
| `rocketbox` | [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox): Male_Adult_05, Wood_Male_01, Construction_Female_01, Female_Adult_05 and five movements | MIT; keep `rocketbox/LICENSE.md` with the files | Smaller textures; clothes, dirt and zombie skin come from `person.gdshader` |
| `polyhaven` | Poly Haven: [Barrel_01](https://polyhaven.com/a/Barrel_01), [SchoolDesk_01](https://polyhaven.com/a/SchoolDesk_01), [barrel_stove](https://polyhaven.com/a/barrel_stove), [cardboard_box_01](https://polyhaven.com/a/cardboard_box_01), [covered_car](https://polyhaven.com/a/covered_car), [crowbar_01](https://polyhaven.com/a/crowbar_01), [hanging_industrial_lamp](https://polyhaven.com/a/hanging_industrial_lamp), [metal_office_desk](https://polyhaven.com/a/metal_office_desk), [metal_trash_can](https://polyhaven.com/a/metal_trash_can), [old_bed_frame](https://polyhaven.com/a/old_bed_frame), [painted_wooden_cabinet](https://polyhaven.com/a/painted_wooden_cabinet), [painted_wooden_table](https://polyhaven.com/a/painted_wooden_table), [portable_generator](https://polyhaven.com/a/portable_generator), [vintage_radio_transceiver](https://polyhaven.com/a/vintage_radio_transceiver), [wooden_crate_01](https://polyhaven.com/a/wooden_crate_01) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Fewer triangles, smaller textures, no roughness maps |
| `textures`: snow, asphalt, wood, concrete, plaster, stone | [Snow010A](https://ambientcg.com/a/Snow010A), [Asphalt025C](https://ambientcg.com/a/Asphalt025C), [Planks037A](https://ambientcg.com/a/Planks037A), [Concrete034](https://ambientcg.com/a/Concrete034), [PaintedPlaster017](https://ambientcg.com/a/PaintedPlaster017), [Bricks076C](https://ambientcg.com/a/Bricks076C) | CC0 1.0, ambientCG | Smaller, evened out; snow blown over the asphalt |

To change them, download the originals again and run the script in `tools/` as its header says. Add a row here for every new source, and check that its licence allows sharing the files.

## Made by the owner with Midjourney

`midjourney` holds the inventory pictures, the start screen, the picture shown while joining, the 10 portraits and the card back. The owner generated them, so ask before using them elsewhere. These are small copies; the originals and the book are not in the repository. `tools/resize_midjourney.ps1` makes the copies and turns the red crosses on the first aid tin and on the sleeves of the nurse and the mechanic green, because the red cross is a protected symbol.

## Our own

- `textures`: brick, sheet, metal, tile and cloth, from `tools/make_textures.js`.
- Houses, trees, fences, shelves, lockers, the bell, petrol pumps and landmarks are built in `world/objects/look.gd`.
