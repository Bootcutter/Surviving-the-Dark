# Art

Everything here may be used, changed and shared freely, also in this public repository.

## From free packs

All are [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/): no permission or credit is required. We credit the makers anyway.

| Folder | Pack | Maker | Changes |
| --- | --- | --- | --- |
| `kenney/houses` | [City Kit Suburban 2.0](https://kenney.nl/assets/city-kit-suburban) | Kenney | Green roofs became snow; four wall colours |
| `kenney/cars` | [Car Kit 3.1](https://kenney.nl/assets/car-kit) | Kenney | Calmer colours |
| `kenney/furniture` | [Furniture Kit 2.0](https://kenney.nl/assets/furniture-kit) | Kenney | Darker colours, set in `look.gd` |
| `kenney/survival` | [Survival Kit 2.0](https://kenney.nl/assets/survival-kit) | Kenney | Calmer colours |
| `kenney/winter` | [Holiday Kit 2.0](https://kenney.nl/assets/holiday-kit) | Kenney | Calmer colours |
| `kenney/people` | [Animated Characters Survivors 1.1](https://kenney.nl/assets/animated-characters-survivors) | Kenney | Skin tones; shirts take the player's colour. Stand-ins until we have our own characters |
| `textures`: snow, asphalt, wood, concrete, plaster, stone | [Snow010A](https://ambientcg.com/a/Snow010A), [Asphalt025C](https://ambientcg.com/a/Asphalt025C), [Planks037A](https://ambientcg.com/a/Planks037A), [Concrete034](https://ambientcg.com/a/Concrete034), [PaintedPlaster017](https://ambientcg.com/a/PaintedPlaster017), [Bricks076C](https://ambientcg.com/a/Bricks076C) | ambientCG | Smaller, evened out; snow blown over the asphalt |

Only the files we use are here. To change them, unpack the packs into one folder, one subfolder each, and run `tools/make_from_packs.gd` as its header says. Add a row here for every new pack, and check that its licence allows sharing the files.

Since WP-38 the houses, cars, trees and most furniture are our own again, because the packs looked too cartoonish. Their files stay until the realistic models are in.

## Our own

- `textures`: brick, sheet, metal, tile and cloth, from `tools/make_textures.js`.
- Models the packs lack, such as the generator, bell, petrol pump and landmarks, are built in `world/objects/look.gd`.
