+++
id = "0225"
title = "W10 final run: W10.1-W10.6 on one head, evidence committed, independent review, tag"
status = "open"
waypoint = "W10"
kind = "chore"
priority = 2
owner = ""
depends_on = ["0222", "0223", "0224"]
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

On the head that holds 0222, 0223 and 0224: run `scripts/check.sh` in full and the GUI queue (W09e.8, W09e.9, W10.1 assisted, W10.2–W10.5, W10.6). Copy the evidence from `GIKH_EVIDENCE_OUT/W10` into `evidence/W10/`. An independent reviewer checks the evidence against W10.1–W10.6 and looks at every screenshot (docs/w10-test-plan.md §2.5 says what a wrong implementation could still pass). Update PROGRESS.md (W10 row, percent done) and tag `w10-done`.

Lane: the orchestrator and a reviewer that did not do the work.

## Acceptance criteria

- W10.1–W10.6 pass; `check.sh` passes in full; the reviewer agrees; PROGRESS.md updated; the tag pushed.
