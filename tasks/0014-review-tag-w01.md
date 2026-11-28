+++
id = "0014"
title = "Review W01, tag w01-done, push"
status = "in_progress"
waypoint = "W01"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = ["0009", "0010", "0011", "0012", "0013"]
created = 2026-11-28T03:30:00Z
updated = 2026-11-28T08:20:00Z
evidence = []
closed_reason = ""
+++

Independent reviewer checks the W01 evidence against each criterion, including the reviewer step
from D-0012 (run the `w00-done` copy of `scripts/` against the tree). Then tag `w01-done`, push,
save the full-pass log.

## Acceptance criteria

- Reviewer report in `evidence/W01/` agrees on W01.1–W01.8; `check.sh` passes in full; a
  `W01.9`-style check for the tag exists, like W00.6.
