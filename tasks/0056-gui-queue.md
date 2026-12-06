+++
id = "0056"
title = "GUI queue: everything that waits for the GUI hold to lift"
status = "done"
waypoint = "W09"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = []
created = 2026-11-28T20:59:30Z
updated = 2026-12-06T20:45:00Z
evidence = ["evidence/W04/check.log", "evidence/W05/check.log", "evidence/W06/check.log", "evidence/W08/check-gui-486d64c.log"]
closed_reason = "The queue is empty: w04-done to w08-done are tagged and pushed (D-0119); the W09 screen checks are tracked in PROGRESS.md"
+++

The user put GUI testing on hold on 2026-11-28 ("hold off on the gui testing for now, so i can use
the machine too"). Nothing launches an app or takes a screenshot until the user lifts it. When
they do, and the screen is unlocked, run this queue in order and save the evidence:

1. One full `scripts/check.sh --log` run at the head (the post-tag run D-0005 and D-0027 ask for).
2. Launch and screenshot the English originals of the GUI examples (W09b.2, W09c.2, W09d.2,
   W09e.2): `.mode-a/swiftui`, and `charts`, `swiftdata`, `viewer` when built.
   Runtime risks to look at when launching: the SwiftData app's `#Predicate` shapes that compile
   but may fail at fetch time (`tags.contains`, `author?.name`, `persistentModelID ==`); the Charts
   app's selection, scrolling and animation.
   The code viewer has never been seen running: its report (`evidence/W09/mode-a-viewer-report.md`)
   lists nine launch risks, first of all whether the bidi markers are really invisible and the text
   really right-to-left in the NSTextView. Expect fixes after the first launch.
   **W04.4b** (the Mode B hello app built by `xcodebuild`, launched, screenshot) must run at the W04
   complete commit before `w04-done` can be tagged. That commit is **`f018fdd`** (W04 with its review
   fixes; every non-GUI check passes there, `evidence/W04/check-non-gui-f018fdd.log`). In a workspace at
   that commit,
   `GIKH_SAVE_EVIDENCE=1 scripts/check.sh --log evidence/W04/check.log`.
   **W05.7** (evidence for the user, not a check): screenshots of one `fmt`-formatted file in an RTL
   editor and in a fixed-LTR viewer (`docs/fmt-and-verify.md` §11 says which file and how).
3. Every later GUI check (W04.4 xcodebuild path, W05.7, W09 screens, W10) is added here as it
   becomes ready.

## Acceptance criteria

- Each queued item has its log and screenshots under `evidence/`.

Added 2026-11-29: after `w05-done`, tag `w06-done` on `6ba4e1f` (every non-GUI check passes there; W06 has no GUI check of its own, but the full `check.sh --log` run must pass at the tag).

Added 2026-11-30: after `w06-done`, tag `w07-done` on `08925bb` or a later commit where the full `check.sh --log` passes (W07 has no GUI check of its own).

2026-12-06T20:45:00Z: Status corrected on 2026-12-06; the file had been left as it stood before the tag.
