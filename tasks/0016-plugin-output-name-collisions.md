+++
id = "0016"
title = "Build plugin: two .gikh files with the same base name collide"
status = "open"
waypoint = "W04"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-11-28T03:50:00Z
evidence = []
closed_reason = ""
+++

The W01 plugin names each generated file `<basename>.swift` (D-0015 point 3). Two `.gikh` files
with the same name in different folders of one target would overwrite each other.

## Acceptance criteria

- A fixture target with `A/x.gikh` and `B/x.gikh` builds and both files' code runs.
