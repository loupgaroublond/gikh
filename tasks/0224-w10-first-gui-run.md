+++
id = "0224"
title = "First GUI run of W10.1-W10.5 and W09e.8, W09e.9: tune the starting values, fix W09e.9 row 4, lock the W10 files"
status = "open"
waypoint = "W10"
kind = "test"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

The screen parts of W10.1–W10.5 were written without a screen (docs/w10-test-plan.md §2.0 rule 6). In the GUI queue, with the screen unlocked: run W09e.8, W09e.9 and W10.1–W10.5 (W10.1 with `GIKH_W10_ASSISTED=1` and the user at the screen, Q-A). Tune what only a screen settles: the steps (`key right` to expand a folder, the click texts), the roles `scripts/examples/ui/w10ax.swift` reads, the tolerance and count of `w10_pixels.py shot`. Look at every PNG. Record every defect of the app the screen shows; each goes into task 0223's single change of the original, not into an edit of its own.

W09e.9's row 4 (`click-row בליק`) cannot work: the viewer is launched with `מאָדעל/״ליסטע.gikh`, so the sidebar shows only that folder (docs/w10-test-plan.md §1, Q-B). Change row 4 of `Examples/viewer/SCREENS.md` and `screens.tsv` to steps that work from there (W10.4 has the project-root screen).

Then the orchestrator locks the W10 files (`scripts/checks/W10.*.sh`, `scripts/examples/check-w10.sh`, `w10_highlight.py`, `w10_pixels.py`, `ui/w10ax.swift`, `Tests/Fixtures/W10/`), with the tuning in the same review.

Lane: the orchestrator (GUI queue, one at a time); the user for W10.1 (b). In parallel with 0222.

## Acceptance criteria

- W10.1, W10.2, W10.4 and W10.5 pass in the GUI queue; W10.3's screen step has run (its pixel step may wait for 0223).
- W09e.8 and W09e.9 pass, or each failure is a recorded defect for 0223.
- Screenshots in `evidence/W10/screens/`, every one looked at; the W10 files locked.
