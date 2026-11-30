+++
id = "0016"
title = "Build plugin: two .gikh files with the same base name collide"
status = "in_progress"
waypoint = "W09"
kind = "bug"
priority = 0
owner = "tests-w04 (opus), then an implementer"
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-11-30T04:21:58Z
evidence = []
closed_reason = ""
+++

The W01 plugin names each generated file `<basename>.swift` (D-0015 point 3). Two `.gikh` files
with the same name in different folders of one target would overwrite each other.

## Acceptance criteria

- A fixture target with `A/x.gikh` and `B/x.gikh` builds and both files' code runs.

The W04 review reproduced it as a loud build error and agreed it does not block W04 (D-0038). It must be
fixed before the example apps are converted (W09): give each generated file a path-derived name that is
unique per target.
