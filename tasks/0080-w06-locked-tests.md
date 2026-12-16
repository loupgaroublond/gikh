+++
id = "0080"
title = "W06 tests and fixtures, written from the test plan"
status = "done"
waypoint = "W06"
kind = "test"
priority = 1
owner = "tests-w06 (opus)"
depends_on = ["0068"]
created = 2026-11-29T02:05:45Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W06/tests-report.md", "evidence/W06/tests-before-lock.sha256"]
closed_reason = "W06 tests written, hashes recorded, locked; W06 review-2 AGREE WITH FINDINGS"
+++

From `docs/w06-test-plan.md`; fixtures copied from the prototype's verified set
(`evidence/W06/prototype-fixtures/`). Held in `.worktrees/w06-tests` until W06 is next (D-0034).

## Acceptance criteria

- Tests compile against the skeleton; hashes recorded on delivery; committed alone and locked when W06
  starts.

Written (`evidence/W06/tests-report.md`): 27 test functions (58 cases) and 19 fixtures, byte-identical to
the plan. Held in `.worktrees/w06-tests`; hashes in `evidence/W06/tests-before-lock.sha256`. The W06 check
scripts and the count file are still to be written (a separate task when W06 is next).

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: compile against the skeleton, hashes recorded, committed alone and locked. `evidence/W06/tests-report.md` (27 functions, 58 cases, 19 fixtures), `evidence/W06/tests-before-lock.sha256`; committed alone as change `wwkzllmswlok` "W06 tests and fixtures (27 tests)"; 16 `W06_` entries in `Tests/tests.lock`. Reviewed: `evidence/W06/review-2.md:137` `VERDICT: AGREE WITH FINDINGS` (R1, R2 became tasks 0101, 0102).
