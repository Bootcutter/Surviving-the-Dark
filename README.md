# Surviving the Dark (working title)

A real-time, first-person 3D co-op survival game for 2-10 players. The group defends a winter base while everyone hides a personal goal, and one or two players may be working against the rest.

This is an original game. The board game Dead of Winter inspired its mood only: names, setting, characters, text, rules and art are our own.

**Status:** M0 Foundations. Up to 10 players can host, join, carry items and fight a first kind of attacker in a grey test room. In the small town, a co-op match of 5 days can be won or lost. There is no betrayal yet. The engine is confirmed or replaced at the end of M1.

## Where things are

| Folder | Contents |
| --- | --- |
| [docs/](docs/) | [Production plan](docs/production-plan.md), [backlog](docs/backlog.md), [decision log](docs/decision-log.md), work package briefs, data schemas |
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

Double-click `play.cmd`, then host a game or join one by address. To try both sides alone, open it twice and join `127.0.0.1`.

- **Same home network:** friends use the address shown at the top of the host's screen.
- **Over the internet:** the host's router must forward UDP port 24842 to the host's computer, and friends join with the host's public address. Everyone needs the same version.
- **Server without a player:** `tools\godot\<console exe> --headless --path . -- --server`

Choose "Small town" to walk the town layout, or "Test room" to try carrying and fighting. The test room keeps 4 attackers alive, and `play.cmd --attackers=0` turns them off. In the town, ring the bell in the hall to start a match; `play.cmd --speed=6` runs its days six times as fast. The base's boards are tuned in `data/base.json`, what can be found in town in `data/loot.json`, movement in `data/player.json`, fighting in `data/combat.json` and `data/attackers.json`; restart the game after changing them.

## Build and test

```powershell
.\check.cmd
```

This imports the project, runs every test in `tests/unit/` and writes a game package to `build/`. The same check runs on GitHub on every push. `load_test.ps1` starts a server and 10 scripted clients on a slow, lossy line and checks that they agree. Run it after changing anything in `net/` or `world/player/`.

Making a standalone `.exe` also needs Godot's export templates, a separate 1.35 GB download.

## Next steps

See the [backlog](docs/backlog.md).
