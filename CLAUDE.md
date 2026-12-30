# Instructions for agents

Read `docs/backlog.md`, `docs/production-plan.md` and `docs/decision-log.md` before starting. The plan is the baseline for scope, mechanics, milestones and acceptance criteria; a newer entry in the decision log overrides it. The backlog says what to work on next and how; follow its "How we work" section.

- Build only what is in the backlog. Put new or changed features there before writing code, and other ideas under Proposed.
- Update the package's status in the backlog when you start, hand over and finish.
- Follow "Architecture rules" and "Rules for every agent" in the plan. Changing an architecture rule needs the owner's approval.
- Keep balance numbers, character traits and content in `data/`, never in code, so they can be tuned while testing and changed by a difficulty level.
- `rules/` must run and be tested without a 3D scene.
- This is a prototype whose design will probably move to another Godot project. Keep `docs/game-design.md` current: a package that changes how the game plays updates its section in the same commit, with the rule, the reason, the numbers, the files and who has tested it. Keep rules apart from our scenes, and put effort into game design before art, animation or engine work.
- Never send a player's role, goal, pocket contents or an NPC's hidden trait to another client.
- Use original names, characters, text and art. Do not copy material from Dead of Winter or any other game.
- Run `check.cmd` (Windows) or `pwsh ./check.ps1` before handing over. Add tests as `tests/unit/test_*.gd`.
- `GameServer` is the only place where things really happen. A hosting player runs a server and a client side by side, so there is one code path. Add new shared state as a message in `net/wire.gd`, and raise `Wire.VERSION`.
- `Player.simulate()` runs on both sides and is replayed after corrections. Keep it free of side effects; put effects in `Player.act()`, which only the host calls.
- The engine is Godot 4 until the M1 test confirms or replaces it. Make no final content before then.
- The owner is an experienced developer who is new to game development: explain engine-specific concepts briefly.
