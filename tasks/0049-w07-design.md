+++
id = "0049"
title = "W07 design: wrapper generator, modules, dictionaries 2 and 5, test plan"
status = "done"
waypoint = "W07"
kind = "feature"
priority = 1
owner = "design-w07 (opus)"
depends_on = []
created = 2026-11-28T20:51:16Z
updated = 2026-11-28T22:28:13Z
evidence = ["evidence/W07/design-report.md"]
closed_reason = "Design, test plan and skeleton delivered, backed by 22 experiments; accepted in D-0033; the skeleton builds warning-free on the merged tree"
+++

Prepared ahead of W04–W06 (as D-0016 did for W02): experiments on which wrapper forms compile as pure
renames, `docs/bibliotek-generator.md`, `docs/w07-test-plan.md`, API skeleton, `evidence/W07/design-report.md`.
Works in jj workspace `.worktrees/w07-design`.

## Acceptance criteria

- The docs cover W07.1–W07.7; the skeleton builds warning-free; every unsettled choice is listed for
  `DECISIONS.md`; fallback classes are listed with reproducers.
