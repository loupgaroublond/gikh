+++
id = "0203"
title = "Check W09x.10 runs before W09x.7 and compares against a stale app build"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- The fallbacks check compares against a build of the current Mode C: either the order changes or .10 refuses a build older than the sources, saying so. A change to a locked check is a reviewed lock change.

## Notes

Found by lane sdk273, `evidence/W09/0201-sdk-report.md`.
