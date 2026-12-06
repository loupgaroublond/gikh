+++
id = "0018"
title = "Remove the build system's 'no rule to process file .gikh' warning"
status = "done"
waypoint = "W04"
kind = "bug"
priority = 1
owner = "spike-0018 (opus) investigated; orchestrator lands the fixture change"
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-12-06T20:45:00Z
evidence = ["evidence/W04/0018-warning-investigation.md", "evidence/W04/check.log"]
closed_reason = "Both W04 app fixtures carry EXCLUDED_SOURCE_FILE_NAMES (lock change D-0036); W04.4b passes at w04-done; the SwiftPM half is task 0062"
+++

Every plugin build (`swift build` and `xcodebuild`) prints `warning: no rule to process file
'….gikh'` (D-0015 point 7). It is not a compiler warning, so `-warnings-as-errors` does not stop
on it, but the design requires zero warnings.

## Acceptance criteria

- A plugin build's full output contains no `warning:` line, checked by a W04 check.

Investigated (`evidence/W04/0018-warning-investigation.md`, D-0031): solved for Xcode targets by
`EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"`; not solvable for SwiftPM packages (task 0062). This task
closes when the two W04 app fixtures carry the setting (a reviewed lock change) and W04.4b passes.

2026-12-06T20:45:00Z: Status corrected on 2026-12-06; the file had been left as it stood before the tag.
