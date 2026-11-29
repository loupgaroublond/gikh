+++
id = "0074"
title = "W08 tests and fixtures, written from the test plan"
status = "review"
waypoint = "W08"
kind = "test"
priority = 1
owner = "tests-w08 (sonnet)"
depends_on = ["0069"]
created = 2026-11-29T01:56:25Z
updated = 2026-11-29T02:02:28Z
evidence = []
closed_reason = ""
+++

From `docs/w08-test-plan.md`; the fixtures are copied from `evidence/W08/fixtures/` and verified by
checksum. Held in `.worktrees/w08-tests` until W08 is next (D-0034).

## Acceptance criteria

- Tests compile against the skeleton; hashes recorded on delivery; committed alone and locked when W08
  starts.

Written (`evidence/W08/tests-report.md`): 88 test functions, 50 fixtures verified against the design's
checksums. Left for implementation and lock time, as the plan says: the `audit-build/` fixture package (its
`.gikh` must be written by `gikh fmt`) and the real-app goldens of W08.1. Held in `.worktrees/w08-tests`;
hashes in `evidence/W08/tests-before-lock.sha256`. Note task 0079: the index-reader types may change before
the lock.
