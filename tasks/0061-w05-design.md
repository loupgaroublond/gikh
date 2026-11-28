+++
id = "0061"
title = "W05 design: gikh fmt, the bidi annotator, gikh verify, C-to-B; test plan"
status = "in_progress"
waypoint = "W05"
kind = "feature"
priority = 1
owner = "design-w05 (opus)"
depends_on = ["0044"]
created = 2026-11-28T21:14:02Z
updated = 2026-11-28T21:14:02Z
evidence = []
closed_reason = ""
+++

Prepared while W04 is implemented: `docs/fmt-and-verify.md`, `docs/w05-test-plan.md`, API skeleton,
`evidence/W05/design-report.md`. Works in jj workspace `.worktrees/w05-design`. Covers task 0043
(tolerant lexing for fmt) and task 0042 (bare regex on the way back to Mode B).

## Acceptance criteria

- The docs cover W05.1–W05.7; expected outputs come from a reference implementation; the skeleton
  builds warning-free; every unsettled choice is listed for `DECISIONS.md`.
