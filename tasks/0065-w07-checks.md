+++
id = "0065"
title = "W07 checks W07.1–W07.7 in scripts/checks"
status = "in_progress"
waypoint = "W07"
kind = "test"
priority = 1
owner = "checks-w07 (sonnet)"
depends_on = ["0063"]
created = 2026-11-28T22:29:02Z
updated = 2026-11-29T01:56:25Z
evidence = []
closed_reason = ""
+++

One script per criterion, as the test plan specifies (§3.2 to §9.2), and the client fixture of §4.2.

## Acceptance criteria

- Scripts exist, are locked, and `scripts/check.sh` runs them.
