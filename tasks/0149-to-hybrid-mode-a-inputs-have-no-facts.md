+++
id = "0149"
title = "gikh to-hybrid on Mode A .swift inputs still converts with empty target facts"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 3
owner = ""
depends_on = ["0145"]
created = 2026-12-02T05:40:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0213-impl-report.md", "evidence/W09/0213-review.md"]
closed_reason = "Task 0213 and D-0163 item 5: a Mode A input is converted A to B to C and gives the whole facts; documented in docs/b-to-c.md"
+++

## Acceptance criteria

D-0118 item 3. `to-hybrid` computes the target facts only from `.gikh` inputs. Given Mode A
`.swift` files it converts with empty facts, silently.

- Decide whether a Mode A input is a use anyone has (the build converts Mode B); if not, say so
  in docs/b-to-c.md and have the command say it; if so, compute the facts for it, tests first.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: decide whether a Mode A input is a use anyone has; if so compute its facts, tests first. Decided and done in task 0213 (done) under D-0163 item 5: `docs/b-to-c.md:1341-1346` (a Mode A input is converted A to B then B to C and gives the facts of the Mode B text); `evidence/W09/0213-impl-report.md`; independent review `evidence/W09/0213-review.md:321` `VERDICT: APPROVE`.
