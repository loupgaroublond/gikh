+++
id = "0162"
title = "The W09x.11 and W09x.12 helpers get locked fixtures: planted differences that must stay reported"
status = "open"
waypoint = "W09"
kind = "test"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T07:26:00Z
updated = 2026-12-02T07:26:00Z
evidence = ["evidence/W00/review-27-p1p4.md"]
closed_reason = ""
+++

## Acceptance criteria

Review 27 found that the planted differences earlier reviews used against `sil_parity.py` are
not in the tree; it rebuilt them by hand and added 20 adversarial cases
(`evidence/W00/review-27/cases/`, results in `cases-results.txt`).

- The cases become locked fixtures with a test or check that runs the helper on each and
  asserts reported or not reported, so that a later change of the helper (P5, P6 of task 0160)
  cannot hide a real difference unnoticed.
- The case of a wrong default value is in, marked as the known hole, pointing at task 0159.
