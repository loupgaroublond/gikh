+++
id = "0083"
title = "W06 checks in scripts/checks"
status = "review"
waypoint = "W06"
kind = "test"
priority = 1
owner = "checks-w06 (sonnet)"
depends_on = ["0068"]
created = 2026-11-29T02:29:35Z
updated = 2026-11-29T06:22:23Z
evidence = []
closed_reason = ""
+++

One script per criterion, as `docs/w06-test-plan.md` specifies, written ahead and validated against a mock
built on the design's prototype. Held in `.worktrees/w06-checks`; locked after their first real run and
before the W06 implementation is merged.

## Acceptance criteria

- Byte-exact comparisons; W06.3 builds a real fixture project and reads its index; each script is shown
  to fail on its forbidden case; nothing left under the lock roots.

Written (`evidence/W06/checks-report.md`): six scripts (W06.1–W06.6); against a mock built on the prototype
each reaches its pass line and fails on its forbidden cases. Hashes in
`evidence/W06/check-scripts-before-implementation.sha256`. Held in `.worktrees/w06-checks`.
