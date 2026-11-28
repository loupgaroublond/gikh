+++
id = "0056"
title = "GUI queue: everything that waits for the GUI hold to lift"
status = "blocked"
waypoint = "W09"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = []
created = 2026-11-28T20:59:30Z
updated = 2026-11-28T20:59:30Z
evidence = []
closed_reason = ""
+++

The user put GUI testing on hold on 2026-11-28 ("hold off on the gui testing for now, so i can use
the machine too"). Nothing launches an app or takes a screenshot until the user lifts it. When
they do, and the screen is unlocked, run this queue in order and save the evidence:

1. One full `scripts/check.sh --log` run at the head (the post-tag run D-0005 and D-0027 ask for).
2. Launch and screenshot the English originals of the GUI examples (W09b.2, W09c.2, W09d.2,
   W09e.2): `.mode-a/swiftui`, and `charts`, `swiftdata`, `viewer` when built.
3. Every later GUI check (W04.4 xcodebuild path, W05.7, W09 screens, W10) is added here as it
   becomes ready.

## Acceptance criteria

- Each queued item has its log and screenshots under `evidence/`.
