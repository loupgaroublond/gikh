+++
id = "0083"
title = "W06 checks in scripts/checks"
status = "done"
waypoint = "W06"
kind = "test"
priority = 1
owner = "checks-w06 (sonnet)"
depends_on = ["0068"]
created = 2026-11-29T02:29:35Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W06/checks-report.md", "evidence/W06/check.log"]
closed_reason = "W06 check scripts exist and are locked; W06.1 to W06.7 pass in check.log"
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

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: byte-exact comparisons; W06.3 builds a real fixture project; each script fails on its forbidden case; nothing left under the lock roots. `evidence/W06/checks-report.md` (W06.3 §4 builds the store package, W06.4 forbidden case `let total: Int = box`, EXIT traps remove `.build`/`.swiftpm`); scripts `W06.1.sh` to `W06.9.sh` are in `Tests/tests.lock`; `evidence/W06/check.log:65-71` PASS W06.1 to W06.7; reviewed with W06: `evidence/W06/review-2.md:137` AGREE WITH FINDINGS.
