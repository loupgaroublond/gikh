+++
id = "0042"
title = "SlashFlip.toModeB silently converts a Mode C bare regex literal"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T06:35:07Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W06/implementation-report.md", "evidence/W06/check.log"]
closed_reason = "D-0147 (B1 answered: extended form only) and D-0041 decision 11: A to B rewrites a bare regex as #/…/# with a warning; W06.1 passes"
+++

From the W03 review (`evidence/W03/review.md`, S2); see D-0025.

`SlashFlip.toModeB("let r = /abc/")` returns `\\abc\\` with no error. Under the provisional rule
for question B1 (`QUESTIONS.md`) a bare regex must be reported or rewritten as `#/…/#`.

## Acceptance criteria

- Behaviour follows the user's answer to B1, with locked tests. Blocked on that answer.

Settled for A→B by the W06 design (D-0041, report decision 11): a bare regex in Mode A is rewritten
`#/…/#` with a warning, so `SlashFlip.toModeB` is never given one. Closes with the W06 implementation and its
test.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: behaviour follows the user's answer to B1, with locked tests. B1 is answered (QUESTIONS.md; D-0147 ruling 1: Mode B writes a regex only as `#/…/#`, a bare one in imported code is converted and reported). Locked tests pin it: `Tests/GikhCoreTests/W06_0_Parts.swift:39` and `W06_1_Golden.swift:22` (warning "bare regex literal written as #/…/#"); `evidence/W06/check.log:65` `PASS W06.1`; `implementation-report.md` §8 states 0042 closes with W06. `SlashFlip.toModeB` is never handed a bare regex; calling it directly was not re-run in this close-out (the task itself leaves that out of scope).
