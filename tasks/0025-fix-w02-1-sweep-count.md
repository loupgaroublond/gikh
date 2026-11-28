+++
id = "0025"
title = "Fix the self-contradictory count in the W02.1 sweep test (lock change)"
status = "review"
waypoint = "W02"
kind = "bug"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0020"]
created = 2026-11-28T05:20:00Z
updated = 2026-11-28T05:20:00Z
evidence = []
closed_reason = ""
+++

`W02_1_Normalizer.presentationRangeSweep` asserts its own table has 33 rows; it has 34. See
D-0018. Changed through the lock-change process: decision entry, independent sign-off, relock
with a `Lock-Change: D-0018` trailer.

## Acceptance criteria

- A reviewer who did not write the test or the implementation confirms the bug and signs off.
- W02.1 and W00.7 pass; the lock verifies.
