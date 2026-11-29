+++
id = "0047"
title = "W04 checks W04.1–W04.6 in scripts/checks, locked"
status = "done"
waypoint = "W04"
kind = "test"
priority = 0
owner = "checks-w04 (sonnet)"
depends_on = ["0044"]
created = 2026-11-28T20:34:03Z
updated = 2026-11-29T01:25:51Z
evidence = ["evidence/W04/checks-report.md", "evidence/W04/checks-0018-adjustment.md", "evidence/W04/checks-cleanup-report.md", "evidence/W04/check-scripts-before-implementation.sha256", "evidence/W04/check-scripts-locked.sha256"]
closed_reason = "Seven scripts written before the implementation, run for real against it (all six non-GUI ones reach their pass lines; W04.4b not run: GUI hold), then locked before the merge (D-0032). Changes after the implementer started: build-output cleanup in five of them, by their author"
+++

One standalone script per criterion, including the three build paths and the GUI screenshot check
(queued until the screen is unlocked).

## Acceptance criteria

- Scripts exist, are locked, and `scripts/check.sh` runs them.
