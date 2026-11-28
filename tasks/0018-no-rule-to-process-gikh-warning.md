+++
id = "0018"
title = "Remove the build system's 'no rule to process file .gikh' warning"
status = "open"
waypoint = "W04"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-11-28T03:50:00Z
evidence = []
closed_reason = ""
+++

Every plugin build (`swift build` and `xcodebuild`) prints `warning: no rule to process file
'….gikh'` (D-0015 point 7). It is not a compiler warning, so `-warnings-as-errors` does not stop
on it, but the design requires zero warnings.

## Acceptance criteria

- A plugin build's full output contains no `warning:` line, checked by a W04 check.
