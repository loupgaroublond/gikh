+++
id = "0016"
title = "Build plugin: two .gikh files with the same base name collide"
status = "closed"
waypoint = "W09"
kind = "bug"
priority = 0
owner = "tests-w04 (opus), then an implementer"
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-11-30T04:21:58Z
evidence = ["evidence/W04/0016-tests-report.md", "evidence/W04/0016-implementation-report.md", "evidence/W04/0016-review.md"]
closed_reason = "Fixed per D-0067; independent review accepts with follow-ups (task 0113). The orchestrator's own check run at the merged head is still to come; W04.10 needs NO_COLOR=1 until task 0111 lands."
+++

The W01 plugin names each generated file `<basename>.swift` (D-0015 point 3). Two `.gikh` files
with the same name in different folders of one target would overwrite each other.

## Acceptance criteria

- (Changed by D-0067.) A fixture target with `A/x.gikh` and `B/x.gikh` fails to build, through SwiftPM and
  through Xcode, with one error that names both files; the same for names differing only in case or
  normalization form, and for the stem `_GikhImplicitImports`. Targets whose files differ in base name
  build as before.

The W04 review reproduced it as a loud build error and agreed it does not block W04 (D-0038). It must be
fixed before the example apps are converted (W09): give each generated file a path-derived name that is
unique per target.
