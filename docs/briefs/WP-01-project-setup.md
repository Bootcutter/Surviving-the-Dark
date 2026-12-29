# WP-01: project setup

**Goal:** An empty Godot 4 project in this folder that builds and runs its tests with one command.

**Depends on:** nothing. **Milestone:** M0. **Size:** S.

**Read first:** Technical direction, Repository layout, and Rules for every agent in the plan.

**Files you may change:** project root configuration, `tests/`, build scripts, CI configuration, `README.md`.

**Out of scope:** gameplay, networking, art.

**Acceptance criteria:**

- Build and tests run with one command and on every push.
- The folders in the plan's repository layout are kept.
- The README says how to install the engine, run the project and run the tests.

**Tests to add:** one passing sample test that proves the runner works.

**Handover notes:** `check.cmd` imports the project, runs the tests and builds a game package. GitHub runs the same check on every push. Known gaps: no standalone `.exe` export yet, and Godot has not been run on the owner's PC, so the `.uid` files it creates next to scripts still need committing.
