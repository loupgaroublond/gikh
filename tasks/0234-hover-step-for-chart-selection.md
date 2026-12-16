+++
id = "0234"
title = "A hover step for the screenshot checks: charts rows 4 and 9 (chart selection follows the pointer on macOS)"
status = "open"
waypoint = "W09"
kind = "test"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T20:25:00Z
updated = 2026-12-16T20:25:00Z
evidence = ["evidence/W09/screens-report.md"]
closed_reason = ""
+++

W09c.9 gets 13 of 15 screenshots after the step fixes of 2026-12-16 (`evidence/W09/screens-report.md`). Rows 4
(trends-selection) and 9 (conditions-selection) end "the screenshot equals the previous one": a chart's selection on
macOS follows the pointer, and `scripts/examples/ui/ui.swift` (locked) has no step that moves the pointer without a
click. Row 4 did give a screenshot in the first run of that day, when the pointer happened to be over the chart: the
check is flaky until the step exists.

## Acceptance criteria

- First: the English original reacts to the pointer the same way (one run by hand-free steps; recorded). If the
  English app shows the selection and the Yiddish one does not, that is a defect of the Yiddish build, filed apart.
- A `hover x,y` step in `ui.swift` (reviewed lock change, one decision entry), with a self-test of the step parser.
- Rows 4 and 9 of `Examples/charts/screens.tsv` use it; W09c.9 passes three times in a row.

2026-12-16: done. Hover selects in both builds (`evidence/W09/0234-report.md`); the step is in under the reviewed lock change D-0181; W09c.9 passes on the clean tree, 15 of 15.
