+++
id = "0067"
title = "W05 tests and fixtures, written from the test plan"
status = "done"
waypoint = "W05"
kind = "test"
priority = 1
owner = "tests-w05 (opus)"
depends_on = ["0061"]
created = 2026-11-29T01:17:25Z
updated = 2026-11-29T02:20:30Z
evidence = ["evidence/W05/tests-report.md", "evidence/W05/tests-before-lock.sha256"]
closed_reason = "46 test functions and 58 fixtures; byte-identical at lock time to what their author delivered (hashes compared); committed alone (eee3df1) and locked"
+++

From `docs/w05-test-plan.md`, written ahead while W04 is implemented; held in jj workspace
`.worktrees/w05-tests` until W05 is next (D-0034).

## Acceptance criteria

- Tests compile against the skeleton; hashes recorded on delivery; committed alone and locked when W05 starts.

Written (`evidence/W05/tests-report.md`): 46 test functions in 7 suites, 58 fixtures, byte-identical to the
plan and to the designer's reference copies; nothing deferred. They wait in jj workspace
`.worktrees/w05-tests` (change `qlznyzkskzww`) and are committed and locked when W05 is next (D-0034);
their hashes are in `evidence/W05/tests-before-lock.sha256`. The count to lock is 46.
