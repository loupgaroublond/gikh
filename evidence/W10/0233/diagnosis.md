# Task 0233: why the viewer aborts during W09e.9

Diagnosis lane, 2026-12-16. No product code changed; the original was not edited (a copy in scratch was).
macOS 27.0.1, unlocked screen, one window at its saved frame of 900 by 472 pt.

## The exception

`NSGenericException`, reason: `The window has been marked as needing another Update Constraints in Window pass,
but it has already had more Update Constraints in Window passes than there are views in the window.
<SwiftUI.AppKitWindow: …> … {{414, 335}, {900, 472}}` (read from the app's standard error, launched with
`open -n -a <app> <document> --stderr <file>`). AppKit's guard against an endless update-constraints loop: during
each constraints pass `NSHostingView.SizeConstraints.update` → `SplitViewChildController.hostingView(_:didUpdateMinSize:…)`
→ `AppKitPlatformViewHost.invalidateLayout()` marks the window as needing another pass.

## It is not row 4, and not the Yiddish build: it is the original, at the second "add a pane"

The task's reading (a second file selected) does not hold. Steps driven with `scripts/examples/ui/ui.swift`
(compiled as the checks do) on a scratch copy of `Examples/viewer/Samples/בײַשפּיל`, document `מאָדעל/״ליסטע.gikh`:

| Build | Steps | Result |
|---|---|---|
| Yiddish (the build that crashed: binary UUIDs equal to the crash reports') | row 4 alone (`click-row ״זאַך.gikh ; click-row ״ליסטע.gikh`) | alive |
| Yiddish | rows 1–4 as `run_screens` does them, with screenshots, three rounds | alive |
| Yiddish | rows 1–5 | aborts at row 5's second `click-button צולײגן אַ שויב` (the third pane), exception above |
| English original (`scripts/examples/build.sh viewer mode-a` product) | row 4 alone | alive |
| English original | rows 1–5 | aborts at the same step, same exception |
| English original | launch; `click-button צולײגן אַ שויב` twice | aborts (smallest reproduction) |
| English original | window resized to 1500×700 first (Accessibility), then add a pane twice | alive, three panes shown |
| English original with the fix below (scratch copy) | add a pane three times (four panes, the most), then select a file; and rows 1–5 | alive both times |

So the check's record "rows 1 to 4 give their screenshots, then the app has no window" is row 5 aborting after
row 4's screenshot. The run of 18:30Z (old row 4, `click-row בליק`, a row the sidebar does not have since the
viewer opens on `מאָדעל`) fits the same: row 4 failed, row 5 ran and aborted. W10.5 passes because it adds one
pane only (two panes).

## The cause

`PaneSplitView` (original `Sources/PaneViews.swift`) puts each pane in an `HSplitView` with
`.frame(minWidth: 260, …)`, and `Workspace.mostPanes` is 4, while the window's minimum is 720 pt
(`DocumentWindow.swift`, `.frame(minWidth: 720, minHeight: 420)`) and the sidebar column takes 180–400 pt. With the
window at 900 pt, a third pane (3 × 260 plus dividers) does not fit: the split view's minimum size and the
window's layout keep changing each other (each constraints pass reports a new min size of the split child, which
invalidates layout again) until AppKit throws. The `NSTextView` the pane wraps is only the view whose host is
invalidated; the trigger is the unsatisfiable minimum widths. Evidence: the same steps pass in a 1500 pt window,
and pass in a 900 pt window when the pane minimum is 120 pt.

## Proposed fix, in the original (for the single edit of task 0223; not applied)

Make the minimum widths satisfiable at the window's minimum size, for the most panes. Tested in scratch:
`Sources/PaneViews.swift`, in `PaneSplitView.body`:

```swift
.frame(minWidth: 120, maxWidth: .infinity, maxHeight: .infinity)   // was minWidth: 260
```

4 × 120 + dividers + the sidebar's 180 stays under the window's 720. Alternatives, untested: raise the window's
`minWidth` to hold four 260 pt panes and the sidebar (about 1250 pt, larger than some screens); or let
`canAddPane` depend on the width available (a `GeometryReader`), so the button is disabled when another pane
would not fit. A test: a W10 step (or the viewer's self-test) that adds a pane three times and requires the
window to remain, which fails today and passes with the fix; W09e.9 row 5 does the same as a side effect.

Seen in passing: in a 900 pt window the sidebar column is drawn over the leftmost (here: rightmost-but-one)
part of the detail, so with several panes the last pane is partly hidden (the 0224 report §4 saw this with two
panes). Not a crash; a layout matter for 0223 to consider.

## Not established

- Why the loop never settles in AppKit/SwiftUI (presumably a defect of `HSplitView` inside `NavigationSplitView`
  when the children's minimums exceed the room); the fix avoids the state rather than explaining it.
- The exact width at which three panes start to abort (only 900 and 1500 pt were tried).
- The Yiddish build with the fix (it follows from B→C of the edited original; not built here).
