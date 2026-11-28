+++
id = "0002"
title = "scripts/check.sh: named PASS/FAIL checks per waypoint"
status = "done"
waypoint = "W00"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0001"]
created = 2026-11-28T02:20:00Z
updated = 2026-11-28T03:20:00Z
evidence = ["evidence/W00/check-pre-tag.log", "evidence/W00/W00.2-failing-check-demo.log"]
closed_reason = "Checks pass on the committed tree; independent reviewer agreed (evidence/W00/review-6-d0012-signoff.md)"
+++

`scripts/check.sh` runs every registered check, prints one `PASS`/`FAIL` line per check with a
reason on failure, and exits non-zero on any `FAIL`. Checks live in `scripts/checks/<waypoint>.sh`
(D-0002).

## Acceptance criteria

- W00.2 passes (the runner's self-test with one passing and one failing check).
- Demonstration: a temporary always-failing check makes the whole run fail; the log is saved
  (`evidence/W00/W00.2-failing-check-demo.log`); the check is removed afterwards.
