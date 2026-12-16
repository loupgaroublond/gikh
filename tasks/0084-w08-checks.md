+++
id = "0084"
title = "W08 checks W08.1–W08.4 in scripts/checks"
status = "done"
waypoint = "W08"
kind = "test"
priority = 1
owner = "checks-w08 (sonnet)"
depends_on = ["0069"]
created = 2026-11-29T02:35:14Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/checks-report.md", "evidence/W08/check-non-gui-486d64c.log"]
closed_reason = "W08.1 to W08.4 exist, are locked and pass in the 486d64c run; W08 review ACCEPT WITH FOLLOW-UPS"
+++

One script per criterion, as `docs/w08-test-plan.md` specifies, written ahead and validated against a mock
built on the design's reference implementation. Held in `.worktrees/w08-checks`; locked after their first
real run and before the W08 implementation is merged.

## Acceptance criteria

- Byte-exact comparisons; W08.2 confirms by checksum that canonical is unchanged; W08.1 fails with fewer
  than five apps; each script is shown to fail on its forbidden case; nothing written into the real
  lexicon, library or examples.

Written (`evidence/W08/checks-report.md`): four scripts and `scripts/w08-goldens.sh`; against a mock each
reaches its pass line and fails on its forbidden case. Not run against a real tool yet. Hashes in
`evidence/W08/check-scripts-before-implementation.sha256`. Held in `.worktrees/w08-checks`.
During a mock run a probe wrote one byte into the workspace copy of `lexicon/canonical.yaml`; the author
restored it and reported it. The orchestrator confirmed the workspace copy is identical to the main one
and the real file is untouched (last changed in the W02 design commit).

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: byte-exact; W08.2 confirms canonical unchanged by checksum; W08.1 fails with fewer than five apps; each script fails on its forbidden case; nothing written into the real lexicon, library or examples. `evidence/W08/checks-report.md` (W08.1 requires 5 apps and 15 outputs, line 28; W08.2 SHA-256 pin of canonical.yaml, `scripts/checks/W08.2.sh:13,30`; the real-tree run leaves the tree unchanged, line 107; the canonical.yaml probe byte was restored). Scripts `W08.1` to `W08.4` in `Tests/tests.lock`; `evidence/W08/check-non-gui-486d64c.log:87-90` PASS W08.1 to W08.4. Reviewed: `evidence/W08/review.md:516` ACCEPT WITH FOLLOW-UPS.
