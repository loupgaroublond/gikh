+++
id = "0033"
title = "W03 design: Mode B lexer, keyword table, parsing roles, test plan"
status = "done"
waypoint = "W03"
kind = "feature"
priority = 0
owner = "design-w03 (opus)"
depends_on = []
created = 2026-11-28T06:10:00Z
updated = 2026-11-28T07:10:00Z
evidence = ["evidence/W03/design-report.md"]
closed_reason = "Design, skeleton and test plan delivered; reviewed and accepted in D-0021"
+++

Design doc `docs/mode-b-lexer.md`, API skeleton in `Sources/GikhCore/` (bodies unimplemented) and
`docs/w03-test-plan.md` with the fixture corpus, for W03.1–W03.6. Model: opus (the lexer and
parser are design-sensitive). No tests, no implementation.

## Acceptance criteria

- Precise enough that a different agent can write the locked tests from it alone.
- Every choice the design doc does not settle is listed for `DECISIONS.md`.
