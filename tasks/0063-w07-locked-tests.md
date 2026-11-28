+++
id = "0063"
title = "W07 locked tests and fixtures, written from the test plan"
status = "in_progress"
waypoint = "W07"
kind = "test"
priority = 1
owner = "tests-w07 (opus)"
depends_on = ["0049"]
created = 2026-11-28T22:29:02Z
updated = 2026-11-28T22:29:02Z
evidence = []
closed_reason = ""
+++

Tests and fixtures from `docs/w07-test-plan.md`, written ahead while W04 is implemented. The one test
that applies dictionary 5 through B→C may be deferred to a second batch if it needs API that only
exists after W04.

## Acceptance criteria

- Tests compile against the skeleton; committed alone and locked; the count is recorded.
