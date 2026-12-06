+++
id = "0109"
title = "W08 implementation: gikh scan, gikh audit, the lexicon subcommands, symbol resolution"
status = "done"
waypoint = "W08"
kind = "feature"
priority = 0
owner = "impl-w08 (opus)"
depends_on = ["0074", "0084"]
created = 2026-11-30T03:46:35Z
updated = 2026-12-06T20:45:00Z
evidence = ["evidence/W08/implementation-report.md", "evidence/W08/check-non-gui-486d64c.log"]
closed_reason = "W08 implemented, reviewed and tagged w08-done at 486d64c (D-0068, D-0119)"
+++

Implement `docs/tooling.md` (D-0040, D-0064) against the 95 locked W08 tests, in jj workspace
`.worktrees/w08-impl`. The four check scripts and the goldens helper are held in `.worktrees/w08-checks`
(task 0084) and are locked after their first real run.

## Acceptance criteria

- Every W08 test passes with the 559 earlier ones (654); W08.1–W08.4 pass; every earlier non-GUI check
  still passes; `gikh scan` on the five example apps is run for real and its goldens are produced by
  `scripts/w08-goldens.sh`; `lexicon/canonical.yaml` is byte-identical before and after.

2026-12-06T20:45:00Z: Status corrected on 2026-12-06; the file had been left as it stood before the tag.
