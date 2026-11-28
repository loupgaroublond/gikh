+++
id = "0018"
title = "Remove the build system's 'no rule to process file .gikh' warning"
status = "in_progress"
waypoint = "W04"
kind = "bug"
priority = 1
owner = "spike-0018 (opus) investigated; orchestrator lands the fixture change"
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-11-28T22:26:44Z
evidence = []
closed_reason = ""
+++

Every plugin build (`swift build` and `xcodebuild`) prints `warning: no rule to process file
'….gikh'` (D-0015 point 7). It is not a compiler warning, so `-warnings-as-errors` does not stop
on it, but the design requires zero warnings.

## Acceptance criteria

- A plugin build's full output contains no `warning:` line, checked by a W04 check.

Investigated (`evidence/W04/0018-warning-investigation.md`, D-0031): solved for Xcode targets by
`EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"`; not solvable for SwiftPM packages (task 0062). This task
closes when the two W04 app fixtures carry the setting (a reviewed lock change) and W04.4b passes.
