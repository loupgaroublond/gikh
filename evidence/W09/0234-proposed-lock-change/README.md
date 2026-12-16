# Proposed lock change (task 0234): a `hover x,y` step

Files (both locked in `Tests/tests.lock`): `scripts/examples/ui/ui.swift`, `scripts/examples/screens_rows.py`.
Apply with `git apply evidence/W09/0234-proposed-lock-change/0234-hover.patch`, then re-lock (`scripts/testlock.py`).

## The hunks

- `ui.swift`: a header line and a `case "hover"` before `default:`. It does what `click-at` does before an event
  (frontmost app, the checked standard window, every point inside the window with the Accessibility hit test on
  the app's own element), then posts `mouseMoved` events (no button) along the last 10 points of a diagonal approach
  to the window point (6 points), and waits 0.5 s so the chart can update its selection.
- `screens_rows.py`: `"hover": 1` in `VERBS`, so that `screens.tsv` rows may use the step (one argument, `x,y`).

## Why

A chart's `chartXSelection` / `chartAngleSelection` on macOS follows the pointer without a click. The English
original and the Yiddish build both show the selection on hover (screenshots under `evidence/W09/charts/hover-probe/`).
No step kind moved the pointer without a button, so rows 4 and 9 of `Examples/charts/screens.tsv` failed or passed
depending on where the pointer was left.

## No existing step changes behaviour

Both edits only add: a new `case` and a new dictionary key. No existing line is altered; an old `screens.tsv`
validates and runs as before.

## Order with the other proposed patch

`evidence/W10/0224-proposed-lock-change/0224-tuning.patch` also edits `ui.swift` (`rowRoles`, a different hunk, far
from mine). Tested with `git apply --check` on the unmodified file: hover alone applies; tuning then hover applies;
hover then tuning applies (the tuning patch's other files `check-w10.sh`, `w10ax.swift` were not in the scratch tree,
so only its `ui.swift` part was applied).

## Self-test of the step parser

The house has none for `screens_rows.py` or `ui.swift` (nothing under `Tests/` or `scripts/` calls them but the W09x.9
checks). The W09c.9 run with `hover` rows is the test: the step validates in `screens_rows.py` and runs in `ui`.
