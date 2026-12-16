+++
id = "0208"
title = "gikh fmt joins a recorded variant with a name that another file of the same call declares as a second name"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/W09/0212-review.md"]
closed_reason = "merged and locked, D-0160 item 3, D-0165"
+++

## Acceptance criteria

- `gikh fmt` of several files or a directory treats them as one program for the no-join rule (D-0158 item 2, D-0159 item 4): no file is rewritten so that its uses come to mean another declared name.
- Held tests first. From `evidence/W09/0206-impl-report.md` section 5.

## Notes

D-0159. Not started.
