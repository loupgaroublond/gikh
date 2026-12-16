# Task 0234: a hover step for charts rows 4 and 9

2026-12-16, screen unlocked, one app at a time under the GUI lock (a scratch lock for the probe, the check's own for the runs).

## 1. Does the pointer alone select? (the task's first question)

Yes, in both builds. Each app was built the house way (`build.sh charts mode-a`, `mode-b`), launched, the pointer parked
at a screen corner, a screenshot of the app's window taken, a `mouseMoved` (no button) posted at window point 500,300,
and a second screenshot taken. In both, the second screenshot shows the vertical selection rule at the chart's x and
the card of values (the third pair of the card's lines are the same: 6.5, 21.0, -6.8, 5.4). English and Yiddish agree; there is no defect of the
Yiddish build. Screenshots (app window only; the English one is the Mode A original, whose segment labels are English
words by design):
`evidence/W09/charts/hover-probe/en-before.png`, `en-hover.png`, `yi-before.png`, `yi-hover.png`.

## 2. The patch (lock change; not committed to the locked files)

`evidence/W09/0234-proposed-lock-change/0234-hover.patch` (+ README): `scripts/examples/ui/ui.swift` (a `hover` case
and its header line) and `scripts/examples/screens_rows.py` (`"hover": 1` in `VERBS`; without it the row table rejects
the step). Both only add. Applies with `git apply` alone, after `0224-tuning.patch` and before it (both orders
tested with `git apply --check`/apply on the unmodified `ui.swift`). The house has no self-test of `ui.swift` or
`screens_rows.py`; the W09c.9 runs below exercise both.

## 3. Rows 4 and 9 of `Examples/charts/screens.tsv`

`click-at 500,300` became `hover 500,300`; `click-at 500,320` became `hover 500,320` (committed normally; the file
is not locked).

## 4. W09c.9, with the patched tool in the working copy

Before each run: the pointer moved to a corner, the lock directory absent, no other check running. Three runs in a
row, each `PASS W09c.9` (15 of 15 screenshots, none equal to its predecessor). The other lines of each run are
expected consequences of the patched locked files in the working copy: `LOCK`, `LOCK-PINNED`, `LOCK-AFTER` fail
because `ui.swift` and `screens_rows.py` differ from `Tests/tests.lock`. Run 1 also printed "this check changed files
in the working tree" (runs 2 and 3, which wrote evidence to a directory outside the tree via `GIKH_EVIDENCE_OUT`, did not); I did not find the cause. Run 1 wrote its evidence to the default temp directory;
that is the only difference between the runs. After the runs `jj restore scripts` was done and
`python3 -I scripts/testlock.py verify --tree-only` run (result in the final message).

## 5. Screenshots

The 15 PNGs of run 3 are under `evidence/W09/charts/screens/`. Each was looked at: only the app's own window, no
file panel, desktop, other app or notification. Row 4 shows the selection rule and card; row 9 shows the pie with the
other slices dimmed (the selected slice highlighted); row 12 the explorer rule.

## Remaining

- The user (reviewer) applies `0234-hover.patch` as a lock change with a decision entry and re-locks; until then
  W09c.9 on a clean tree stops at `unknown step 'hover'` for rows 4 and 9.
