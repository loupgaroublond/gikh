+++
id = "0073"
title = "Diagnostic rewriter writes a keyword's Yiddish word into names that are not keywords"
status = "in_progress"
waypoint = "W05"
kind = "bug"
priority = 1
owner = "tests-w04-followups (sonnet), then an implementer"
depends_on = []
created = 2026-11-29T01:46:27Z
updated = 2026-11-29T01:50:20Z
evidence = []
closed_reason = ""
+++

From the W04 review (`evidence/W04/review.md`, S2). `docs/b-to-c.md` §6.3 step 3.2 replaces any quoted
run that equals a keyword row's English. Contextual keywords are also ordinary names (`copy`, `none`,
`each`, `get`, `set`, `optional`, …), so `[1].copy()` reports "has no member 'קאָפּירן'", a word that
appears nowhere in the source. The code does what the design says; the design must change.

## Acceptance criteria

- A run is replaced only when the source map has a `keyword` entry with that text (or the rule is limited
  to reserved keywords); new locked rewriter cases for `copy` and `none`; `docs/b-to-c.md` updated; a
  decision records the choice.
