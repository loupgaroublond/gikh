+++
id = "0042"
title = "SlashFlip.toModeB silently converts a Mode C bare regex literal"
status = "open"
waypoint = "W06"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T06:35:07Z
updated = 2026-11-29T01:58:36Z
evidence = []
closed_reason = ""
+++

From the W03 review (`evidence/W03/review.md`, S2); see D-0025.

`SlashFlip.toModeB("let r = /abc/")` returns `\\abc\\` with no error. Under the provisional rule
for question B1 (`QUESTIONS.md`) a bare regex must be reported or rewritten as `#/…/#`.

## Acceptance criteria

- Behaviour follows the user's answer to B1, with locked tests. Blocked on that answer.

Settled for A→B by the W06 design (D-0041, report decision 11): a bare regex in Mode A is rewritten
`#/…/#` with a warning, so `SlashFlip.toModeB` is never given one. Closes with the W06 implementation and its
test.
