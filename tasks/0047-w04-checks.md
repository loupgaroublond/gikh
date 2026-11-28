+++
id = "0047"
title = "W04 checks W04.1–W04.6 in scripts/checks, locked"
status = "open"
waypoint = "W04"
kind = "test"
priority = 0
owner = ""
depends_on = ["0044"]
created = 2026-11-28T20:34:03Z
updated = 2026-11-28T20:34:03Z
evidence = []
closed_reason = ""
+++

One standalone script per criterion, including the three build paths and the GUI screenshot check
(queued until the screen is unlocked).

## Acceptance criteria

- Scripts exist, are locked, and `scripts/check.sh` runs them.
