# Surviving the Dark (working title)

A real-time, first-person 3D co-op survival game for 2-10 players. The group defends a winter base while everyone hides a personal goal, and one or two players may be working against the rest.

This is an original game. The board game Dead of Winter inspired its mood only: names, setting, characters, text, rules and art are our own.

**Status:** M0 Foundations. You can walk around a grey test room, carry items and use a door. There is no multiplayer or survival gameplay yet. The engine is confirmed or replaced at the end of M1.

## Where things are

| Folder | Contents |
| --- | --- |
| [docs/](docs/) | [Production plan](docs/production-plan.md), [decision log](docs/decision-log.md), work package briefs, data schemas |
| [rules/](rules/) | Roles, stock, morale, trust, events, win logic |
| [world/](world/) | Player, combat, attackers, NPC bodies, interaction |
| [net/](net/) | Host, join, sync, voice, reconnect |
| [maps/](maps/) | Base, town and test scenes |
| [ui/](ui/) | HUD, menus, meetings, end screen |
| [data/](data/) | Content and balance values |
| [tests/](tests/) | Rules, network, secrecy and load tests |

## Set up

1. Download Godot 4.8 (standard version) from [godotengine.org](https://godotengine.org/download/windows).
2. Unzip both `.exe` files into `tools/godot/` in this folder. Git ignores that folder.
3. To open the project, start Godot, choose Import and pick `project.godot`.

## Play

Double-click `play.cmd`. Movement speeds, reach and stamina are in `data/player.json`; restart the game after changing them.

## Build and test

```powershell
.\check.cmd
```

This imports the project, runs every test in `tests/unit/` and writes a game package to `build/`. The same check runs on GitHub on every push. Making a standalone `.exe` also needs Godot's export templates, a separate 1.35 GB download.

## Next steps

1. Review the open decisions in the [decision log](docs/decision-log.md).
2. [WP-02: first-person movement](docs/briefs/WP-02-first-person-movement.md). [WP-06: rules core](docs/briefs/WP-06-rules-core.md) can run alongside it.
