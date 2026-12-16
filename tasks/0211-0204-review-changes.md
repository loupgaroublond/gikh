+++
id = "0211"
title = "The fix of task 0204: the changes its review requires before merge"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0204"]
created = 2026-12-15T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/W09/0213-review.md"]
closed_reason = "merged and locked, D-0165"
+++

## Acceptance criteria

D-0161 items 1 to 3, each with held tests first; tests for the row class of a restored label, for `self.init` forms and for the stand-back conditions the review's surviving mutants show untested; the corrections to section 4.18 limit 4 of `docs/b-to-c.md` the review names. The fix of 0204 is merged and locked after an independent review of this change.

## Notes

Held tests being written (lane t0204-tests, suites `T0211_*`).
