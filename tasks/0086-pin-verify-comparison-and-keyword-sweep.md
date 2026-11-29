+++
id = "0086"
title = "Pin verify's byte comparison with a test; round-trip every real keyword row in a check"
status = "done"
waypoint = "W06"
kind = "test"
priority = 2
owner = "tests-0085 (sonnet)"
depends_on = []
created = 2026-11-29T06:22:23Z
updated = 2026-11-29T21:50:58Z
evidence = ["evidence/W05/0088-tests-report.md", "evidence/W05/0088-implementation-report.md", "evidence/W07/check-non-gui-afad4a2.log"]
closed_reason = "Done with task 0088: four locked tests pin the byte comparison through a seam in verify; check W05.10 sweeps every real keyword row and every real spelling row. Passes at afad4a2."
+++

From the W05 review (`evidence/W05/review.md`, N1 and N2). No test of its own pins the byte comparison
in `verify`'s last step (stripping markers there stays green, though it cannot be reached while C→B
re-annotates). The Swift tests never use the compiled keyword table; the reviewer round-tripped all 116
real rows by hand (all exact, except `#sourceLocation`, refused by design).

## Acceptance criteria

- A locked test feeds `verify` a round trip that changes one marker and expects the problem.
- A check round-trips every row of the compiled keyword table through the real tool (the reviewer's
  script is the model) and fails on any row that does not come back byte for byte.
