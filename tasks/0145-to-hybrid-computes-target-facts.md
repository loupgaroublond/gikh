+++
id = "0145"
title = "gikh to-hybrid on a directory without --target-facts computes the facts itself"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0134"]
created = 2026-12-01T14:20:00Z
updated = 2026-12-02T05:40:00Z
evidence = ["evidence/W00/review-25-d0113.md", "evidence/W09/0145-tests-report.md", "evidence/W09/0145-impl-report.md", "evidence/W09/0145-impl-tests.log"]
closed_reason = "implemented and verified (D-0118): 1005 of 1005 tests pass"
+++

## Acceptance criteria

D-0116. `gikh to-hybrid <dir>` without `--target-facts` runs today with empty facts, silently: a
fallback that depends on a declaration in another file of the target is not applied (five compile
errors in three example apps; possibly a silent change of meaning, see D-0098).

- Tests first. Without `--target-facts`, `to-hybrid` computes the facts from the `.gikh` files it
  was given and uses them, so its Mode C equals what `gikh target-facts` followed by
  `to-hybrid --target-facts` writes; an option turns that off; with `--target-facts` nothing
  changes; the build plugin's invocation is not affected.
- One of the review's suspected cases (a silent change of meaning without facts) is constructed
  and pinned, or shown not to exist.
- The locked helpers `scripts/examples/tcpf.sh`, `check-7.sh`, `parity.sh` and `check-10.sh` then
  convert with facts without being changed; say so with a run.
- docs/b-to-c.md and D-0096 choice 2 are updated.

## Notes

2026-12-02: tests written and locked (D-0117): `T0145_1_ToHybridComputesFacts` (10) and
`T0145_2_Meaning` (3); 7 red at the head, 13 green with `evidence/W09/0145-prototype.diff`. The
second criterion is met: the silent change of meaning exists and is pinned. Open: the
implementation, the run of the four locked helpers, docs/b-to-c.md and D-0096 choice 2.

2026-12-02: implemented by impl-0145, verified by the orchestrator on commit `04799471` (1005 of 1005 tests; lock clean). Choices: D-0118.
