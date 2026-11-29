+++
id = "0080"
title = "W06 tests and fixtures, written from the test plan"
status = "review"
waypoint = "W06"
kind = "test"
priority = 1
owner = "tests-w06 (opus)"
depends_on = ["0068"]
created = 2026-11-29T02:05:45Z
updated = 2026-11-29T02:13:59Z
evidence = []
closed_reason = ""
+++

From `docs/w06-test-plan.md`; fixtures copied from the prototype's verified set
(`evidence/W06/prototype-fixtures/`). Held in `.worktrees/w06-tests` until W06 is next (D-0034).

## Acceptance criteria

- Tests compile against the skeleton; hashes recorded on delivery; committed alone and locked when W06
  starts.

Written (`evidence/W06/tests-report.md`): 27 test functions (58 cases) and 19 fixtures, byte-identical to
the plan. Held in `.worktrees/w06-tests`; hashes in `evidence/W06/tests-before-lock.sha256`. The W06 check
scripts and the count file are still to be written (a separate task when W06 is next).
