# WP-51: locked doors and bolt cutters

**Goal:** Some rooms in town are locked. Bolt cutters open them, and they can also be broken, which takes time and makes a lot of noise. Asked for by the owner on 2026-12-30.

**Depends on:** WP-22, WP-08. **Milestone:** M2. **Size:** M.

**Out of scope:** padlocks that players put up themselves (WP-53), and locks in the base.

**Acceptance criteria:**

- Two of three rooms are locked in each match: the back of the petrol station, the school nurse's room and the market's cold store. A padlock on the door shows it.
- Holding E with bolt cutters opens the room in 3 seconds without a sound. Striking the door breaks it in about half a minute, and zombies within 40 m come.
- The best finds are more often behind the locks, but the total in town is the same.
- The cutters are never locked in themselves. For 4 players or fewer there is one pair, in the petrol station.

**Handover notes:**

- Which rooms, the noise, the time and the better finds are our suggestions. The owner has not agreed to them yet. The numbers are in `data/locks.json`.
- When one door to a room gives way, all its doors do.
- The petrol station's back exit and the way from the school office to the nurse now have doors.
- For WP-53: `Door.is_locked`, `Door.room` and `GameServer._unlock_room()` are what a player's padlock can use.
