+++
id = "0020"
title = "W02 locked tests for W02.1–W02.8"
status = "done"
waypoint = "W02"
kind = "test"
priority = 0
owner = "tests-w02 (sonnet)"
depends_on = ["0019"]
created = 2026-11-28T04:20:00Z
updated = 2026-11-28T06:00:00Z
evidence = ["evidence/W02/check.log", "evidence/W02/review.md", "evidence/W02/tests-report.md"]
closed_reason = "111 tests locked before the implementation; reviewer agrees they prove W02.1-W02.8"
+++

Write the tests and fixtures for W02.1–W02.8 from `docs/w02-test-plan.md` and
`docs/lexicon-format.md`, before any implementation exists. One suite per criterion, named
`W02_N_…`, fixtures under `Tests/Fixtures/W02/`. Committed alone, then locked. Model: sonnet
(the plan is precise; a different agent from designer and implementer).

## Acceptance criteria

- The tests compile warning-free against the skeleton and cover every case in the test plan.
- Locked in `Tests/tests.lock`; `scripts/test-counts/W02` holds the number of tests.
