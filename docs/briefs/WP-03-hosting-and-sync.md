# WP-03: hosting, joining and sync

**Goal:** Friends can host or join, and everyone sees the same players, items and doors.

**Depends on:** WP-02. **Milestone:** M1. **Size:** L.

**Accepted when:** 10 clients stay in sync at 150 ms delay and 2% packet loss, and host upload is measured.

**Result (2026-12-29):** `load_test.ps1` with 10 scripted clients on one computer, 150 ms each way and 2% loss: in sync, about 390 kbit/s upload from the server before UDP/IP headers, about 21% of one processor core, largest position correction 0.03 m.

**Handover notes:** See the network rules in `CLAUDE.md`. Tests are in `tests/unit/test_network.gd`.

**Known gaps:** not yet tried by people on separate computers or over the internet; no encryption, password or reconnecting (WP-18); joining over the internet needs a forwarded port; the load test is not part of the automatic GitHub check.
