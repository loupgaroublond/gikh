+++
id = "0084"
title = "W08 checks W08.1–W08.4 in scripts/checks"
status = "in_progress"
waypoint = "W08"
kind = "test"
priority = 1
owner = "checks-w08 (sonnet)"
depends_on = ["0069"]
created = 2026-11-29T02:35:14Z
updated = 2026-11-29T02:35:14Z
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
