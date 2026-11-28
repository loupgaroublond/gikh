+++
id = "0045"
title = "W04 locked tests and fixtures, written from the test plan"
status = "done"
waypoint = "W04"
kind = "test"
priority = 0
owner = "tests-w04 (opus)"
depends_on = ["0044"]
created = 2026-11-28T20:34:03Z
updated = 2026-11-28T22:24:08Z
evidence = ["evidence/W04/tests-report.md"]
closed_reason = "37 test functions and 45 fixtures, copied from the plan by script and compared byte for byte with the designer's reference outputs; committed alone (1890416) and locked (233 manifest entries); count file scripts/test-counts/W04-main"
+++

A test writer (not the implementer) writes the W04 tests and golden files from
`docs/w04-test-plan.md`. Committed alone and locked.

## Acceptance criteria

- Tests compile against the skeleton; committed in a commit of their own; `Tests/tests.lock` updated;
  `scripts/test-counts/W04` records the count.
