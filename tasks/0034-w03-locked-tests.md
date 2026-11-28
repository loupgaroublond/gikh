+++
id = "0034"
title = "W03 locked tests for W03.1–W03.6"
status = "done"
waypoint = "W03"
kind = "test"
priority = 0
owner = "tests-w03 (sonnet)"
depends_on = ["0033"]
created = 2026-11-28T05:45:04Z
updated = 2026-11-28T06:35:07Z
evidence = ["evidence/W03/check.log", "evidence/W03/review.md", "evidence/W03/tests-report.md"]
closed_reason = "81 test functions locked before the implementation; reviewer agrees they prove W03.1-W03.6"
+++

Tests and fixtures from `docs/w03-test-plan.md` and `docs/mode-b-lexer.md`, before any
implementation. One suite per criterion (`W03_N_…`), fixtures under `Tests/Fixtures/W03/`.
No test may depend on bare regex literals or a literal `/(` in string text (open questions).

## Acceptance criteria

- Compiles warning-free against the skeleton; covers every case in the plan; locked.
