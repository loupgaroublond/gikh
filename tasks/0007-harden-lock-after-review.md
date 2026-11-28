+++
id = "0007"
title = "Harden the lock and check runner after the W00 review"
status = "done"
waypoint = "W00"
kind = "bug"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0002", "0003", "0004"]
created = 2026-11-28T03:00:00Z
updated = 2026-11-28T03:20:00Z
evidence = ["evidence/W00/review.md", "evidence/W00/review-2.md", "evidence/W00/review-3-d0011.md", "evidence/W00/review-6-d0012-signoff.md", "evidence/W00/check-pre-tag.log"]
closed_reason = "Checks pass on the committed tree; independent reviewer agreed (evidence/W00/review-6-d0012-signoff.md)"
+++

The independent W00 review (`evidence/W00/review.md`) found defects D1–D10: ways to change or
switch off a locked test, or drop an earlier waypoint's checks, with `check.sh` still green.
Fix them as recorded in D-0010 (and D-0009 for the evidence rule).

## Acceptance criteria

- Each of the reviewer's reproductions for D1–D9 now makes `check.sh` fail, confirmed by independent
  re-review (`evidence/W00/review-2.md` through `review-6-d0012-signoff.md`).
- W00.1–W00.5 and W00.7 pass on the committed tree.
