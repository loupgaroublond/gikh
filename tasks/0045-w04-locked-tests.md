+++
id = "0045"
title = "W04 locked tests and fixtures, written from the test plan"
status = "open"
waypoint = "W04"
kind = "test"
priority = 0
owner = ""
depends_on = ["0044"]
created = 2026-11-28T20:34:03Z
updated = 2026-11-28T20:34:03Z
evidence = []
closed_reason = ""
+++

A test writer (not the implementer) writes the W04 tests and golden files from
`docs/w04-test-plan.md`. Committed alone and locked.

## Acceptance criteria

- Tests compile against the skeleton; committed in a commit of their own; `Tests/tests.lock` updated;
  `scripts/test-counts/W04` records the count.
