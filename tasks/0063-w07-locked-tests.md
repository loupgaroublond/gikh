+++
id = "0063"
title = "W07 locked tests and fixtures, written from the test plan"
status = "review"
waypoint = "W07"
kind = "test"
priority = 1
owner = "tests-w07 (opus)"
depends_on = ["0049"]
created = 2026-11-28T22:29:02Z
updated = 2026-11-29T01:08:55Z
evidence = []
closed_reason = ""
+++

Tests and fixtures from `docs/w07-test-plan.md`, written ahead while W04 is implemented. The one test
that applies dictionary 5 through B→C may be deferred to a second batch if it needs API that only
exists after W04.

## Acceptance criteria

- Tests compile against the skeleton; committed alone and locked; the count is recorded.

Written (`evidence/W07/tests-report.md`): 52 test functions in 10 suites, 14 fixtures, byte-identical to
the plan and to the designer's scratch copies; one test deferred (dictionary 5 applied by B→C needs API
that arrives with the W07 implementation; its source is in the report). They wait in jj workspace
`.worktrees/w07-tests` (change `rrvzmullxpky`) and are committed and locked when W07 is next (D-0034);
their hashes are in `evidence/W07/tests-before-lock.sha256`.
