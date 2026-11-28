+++
id = "0044"
title = "W04 design: B→C, source map, diagnostics, plugin and compile contract; test plan"
status = "done"
waypoint = "W04"
kind = "feature"
priority = 0
owner = "design-w04 (opus)"
depends_on = []
created = 2026-11-28T20:34:03Z
updated = 2026-11-28T21:11:40Z
evidence = ["evidence/W04/design-report.md"]
closed_reason = "Design, test plan and skeleton delivered and accepted (D-0030); the skeleton builds warning-free on the merged tree"
+++

Deliver `docs/b-to-c.md`, `docs/w04-test-plan.md`, the API skeleton, and `evidence/W04/design-report.md`.
Works in jj workspace `.worktrees/w04-design`.

## Acceptance criteria

- The docs cover W04.1–W04.6; the skeleton builds warning-free; the 193 existing tests pass; every
  choice the design doc does not settle is listed for `DECISIONS.md`.
