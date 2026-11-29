+++
id = "0070"
title = "W05 checks W05.1–W05.6 and W05.8 in scripts/checks"
status = "done"
waypoint = "W05"
kind = "test"
priority = 1
owner = "checks-w05 (sonnet)"
depends_on = ["0061"]
created = 2026-11-29T01:26:38Z
updated = 2026-11-29T02:20:30Z
evidence = ["evidence/W05/checks-report.md", "evidence/W05/checks-real-run-report.md", "evidence/W05/check-scripts-before-implementation.sha256", "evidence/W05/check-scripts-after-real-run.sha256"]
closed_reason = "Seven scripts written before the implementation; all pass in a real run; one corrected by its author (D-0043); locked before the merge"
+++

One script per criterion, as `docs/w05-test-plan.md` specifies, written ahead and validated against a
mock built from the designer's reference outputs. Held in `.worktrees/w05-checks`; locked after their
first real run and before the W05 implementation is merged (as D-0032 for W04).

## Acceptance criteria

- Scripts compare raw bytes and never strip markers; each is shown to fail when one marker is removed
  from an expected output; they leave nothing under the lock roots.

Written (`evidence/W05/checks-report.md`): seven scripts; against a mock each reaches its pass line and
each fails when a marker is removed or a byte changed. The real plugin path of W05.6 and the real Swift
tests are not exercised yet. Hashes in `evidence/W05/check-scripts-before-implementation.sha256`. Held in
`.worktrees/w05-checks`.
