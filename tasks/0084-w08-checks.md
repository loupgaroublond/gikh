+++
id = "0084"
title = "W08 checks W08.1–W08.4 in scripts/checks"
status = "review"
waypoint = "W08"
kind = "test"
priority = 1
owner = "checks-w08 (sonnet)"
depends_on = ["0069"]
created = 2026-11-29T02:35:14Z
updated = 2026-11-29T06:24:43Z
evidence = []
closed_reason = ""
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
