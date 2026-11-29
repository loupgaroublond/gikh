+++
id = "0068"
title = "W06 design: A-to-B and B-to-A, name resolution, the project dictionary; test plan"
status = "done"
waypoint = "W06"
kind = "feature"
priority = 1
owner = "design-w06 (opus)"
depends_on = []
created = 2026-11-29T01:17:25Z
updated = 2026-11-29T01:58:36Z
evidence = ["evidence/W06/design-report.md", "evidence/W06/apps/corpus-with-dictionaries.txt"]
closed_reason = "Design, test plan, skeleton and a prototype delivered; on the five real apps the prototype's English-Yiddish-English round trip gives all 42 files back byte for byte; accepted in D-0041"
+++

Prepared ahead: `docs/a-to-b.md`, `docs/w06-test-plan.md`, API skeleton, `evidence/W06/design-report.md`,
with a prototype run over the five real example apps (how many names convert, which words are missing,
whether A→B→A is byte-exact). Works in jj workspace `.worktrees/w06-design`.

## Acceptance criteria

- The docs cover W06.1–W06.5; the skeleton builds warning-free; every unsettled choice is listed for
  `DECISIONS.md`; the numbers from the real apps are reported.
