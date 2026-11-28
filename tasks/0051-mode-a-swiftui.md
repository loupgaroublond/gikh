+++
id = "0051"
title = "Example 2 (SwiftUI app): the English original, built"
status = "done"
waypoint = "W09b"
kind = "feature"
priority = 1
owner = "app-b-swiftui (sonnet)"
depends_on = []
created = 2026-11-28T20:51:16Z
updated = 2026-11-28T20:59:30Z
evidence = ["evidence/W09/mode-a-swiftui-report.md", "evidence/W09/swiftui/mode-a-build-tail.log", "evidence/W09/swiftui/SYMBOLS.md", "evidence/W09/swiftui/CHECKLIST.md", "evidence/W09/swiftui/SCREENS.md"]
closed_reason = "RecipeBook: 700 lines; builds with zero warnings into a .app (orchestrator rebuilt it). Launch and screenshot moved to task 0056 (GUI queue)"
+++

W09 process step 1, done ahead: the Mode A original under `.mode-a/swiftui/` (gitignored). Built but
not launched: launching and the screenshot wait for the GUI hold to lift.

## Acceptance criteria

- Builds with warnings as errors into a `.app`; `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`, `SCREENS.md`.
- Launch and screenshot (W09b.2): task 0056.
