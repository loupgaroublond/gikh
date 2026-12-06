+++
id = "0081"
title = "Review W05, tag w05-done, push"
status = "done"
waypoint = "W05"
kind = "chore"
priority = 0
owner = "reviewer-w05 (opus) reviews; orchestrator tags"
depends_on = ["0071", "0070"]
created = 2026-11-29T02:20:30Z
updated = 2026-12-06T20:45:00Z
evidence = ["evidence/W05/review.md", "evidence/W05/check.log"]
closed_reason = "Reviewer agreed on W05.1-W05.6; w05-done tagged at 6e4243a and pushed"
+++

Independent review against W05.1–W05.6 (W05.7 is evidence for the user: screenshots of a formatted file
in an RTL editor and a fixed-LTR viewer, queued in task 0056 for the GUI hold). `w05-done` cannot be tagged
before `w04-done`, which waits for W04.4b.

## Acceptance criteria

- Reviewer report in `evidence/W05/` agrees; `check.sh` passes in full; tag pushed.

Reviewed (`evidence/W05/review.md`): the reviewer agrees on W05.1–W05.6. Nine tampering experiments: every
tampered fixture or code path turns a test or script red; nothing is stripped or normalized before any
comparison. All 116 rows of the real keyword table round-trip. Two should-fix findings: tasks 0085 (F1) and
0075 (F2). The commit to tag is `6e4243a` (every non-GUI check passes there, `evidence/W05/check-non-gui.log`).
Blocked: `w05-done` cannot be tagged before `w04-done`, which waits for the GUI hold (task 0056).

2026-12-06T20:45:00Z: Status corrected on 2026-12-06; the file had been left as it stood before the tag.
