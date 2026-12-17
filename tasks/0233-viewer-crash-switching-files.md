+++
id = "0233"
title = "The viewer aborts when a second file is selected in the sidebar (update-constraints exception from a hosting view)"
status = "done"
waypoint = "W10"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T19:55:00Z
updated = 2026-12-16T19:55:00Z
evidence = ["evidence/W10/0233/crash-summary.txt"]
closed_reason = ""
+++

Found by check W09e.9 on 2026-12-16 (twice: 18:30Z with the old row 4, 19:44Z with the new one): rows 1 to 4 give
their screenshots, then the app has no window; the system wrote a crash report each time. The summary in
`evidence/W10/0233/crash-summary.txt`: an Objective-C exception thrown from
`-[NSWindow _postWindowNeedsUpdateConstraints]`, reached from `NSHostingView.setNeedsUpdate()` through
`AppKitPlatformViewHost.invalidateLayout()`: a layout invalidation of a platform view (the text view the viewer
wraps) during the window's update-constraints pass. Row 4's steps were `click-row ״זאַך.gikh ; click-row
״ליסטע.gikh`: the abort follows the selection of a second file.

Not known: whether the English original aborts the same way (then the defect is in the original and its fix is
part of the single edit of task 0223), or only the Yiddish build.

## Acceptance criteria

- Reproduced by hand-free steps in both builds (English original and Yiddish); the result of each recorded.
- The cause named. If it is in the original: fixed there in the edit of task 0223 (one edit of the original, one
  re-pin), with a test in the viewer's self-test or a W10 step that fails before and passes after. If only the
  Yiddish build aborts: the difference found and filed against the transpiler or the library.
- W09e.9 passes (five screenshots), and W10.4 and W10.5 still pass.

2026-12-16: diagnosed (`evidence/W10/0233/diagnosis.md`, D-0179 item 5). The title's reading does not hold: the abort comes at the third pane (row 5), in the English original as well, in a window 900 pt wide: the panes' minimum widths (260 pt, up to four) do not fit. Fix: one line of the original (`minWidth: 120`), tested in scratch; it goes into the single edit of task 0223 together with a step that adds three panes.

2026-12-16: the fix is in the original (D-0185). Closes when W09e.9 passes at the screen with row 5 adding three panes.

2026-12-16: done. W09e.9 passes at the screen with row 5 adding three panes.
