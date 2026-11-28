+++
id = "0053"
title = "Example 3 (Charts app): the English original, built"
status = "done"
waypoint = "W09c"
kind = "feature"
priority = 1
owner = "app-c-charts (sonnet)"
depends_on = []
created = 2026-11-28T20:57:50Z
updated = 2026-11-28T21:05:07Z
evidence = ["evidence/W09/mode-a-charts-report.md", "evidence/W09/charts/mode-a-build-tail.log", "evidence/W09/charts/SYMBOLS.md", "evidence/W09/charts/CHECKLIST.md", "evidence/W09/charts/SCREENS.md"]
closed_reason = "WeatherCharts: 599 lines; builds with zero warnings into a .app (orchestrator rebuilt it). Launch and screenshot are in task 0056 (GUI queue)"
+++

W09 process step 1, done ahead: the Mode A original under `.mode-a/charts/` (gitignored). Built but not
launched: launching and screenshots wait for the GUI hold to lift.

## Acceptance criteria

- Builds with warnings as errors into a `.app`; `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`, `SCREENS.md`.
- Launch and screenshot (W09c.2): task 0056.
