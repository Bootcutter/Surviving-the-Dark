# WP-02: first-person movement and interaction

**Goal:** A person can walk around a plain test room and handle objects.

**Depends on:** WP-01. **Milestone:** M1. **Size:** M.

**Read first:** Player actions and Architecture rules in the plan.

**Files you may change:** `world/`, `maps/` (test room only), `data/` (movement values), `tests/`.

**Out of scope:** networking (WP-03), combat (WP-04), final art. Keep input separate from movement so that WP-03 can add host checks and correction.

**Acceptance criteria:**

- Walk, sprint, crouch, pick up, carry and use doors.
- Carrying a large item prevents sprinting.
- The owner approves the feel.

**Tests to add:** movement states, and pick up, carry and drop.

**Handover notes:**
