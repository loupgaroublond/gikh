+++
id = "0055"
title = "Example 5 (Gikh code viewer): the English original, built"
status = "done"
waypoint = "W09e"
kind = "feature"
priority = 1
owner = "app-e-viewer (opus)"
depends_on = []
created = 2026-11-28T20:57:50Z
updated = 2026-11-28T21:14:43Z
evidence = ["evidence/W09/mode-a-viewer-report.md", "evidence/W09/viewer/mode-a-build-tail.log", "evidence/W09/viewer/SYMBOLS.md", "evidence/W09/viewer/CHECKLIST.md", "evidence/W09/viewer/SCREENS.md"]
closed_reason = "GikhViewer: 780 lines, NSTextView for RTL, no selectors; builds with zero warnings into a .app (orchestrator rebuilt it); highlighter harness passes 14 cases. Never launched: launch, screenshots and the nine listed launch risks are in task 0056 (GUI queue)"
+++

W09 process step 1, done ahead: the Mode A original under `.mode-a/viewer/` (gitignored). Built but not
launched: launching and screenshots wait for the GUI hold to lift.

## Acceptance criteria

- Builds with warnings as errors into a `.app`; `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`, `SCREENS.md`.
- Launch and screenshot (W09e.2): task 0056.
