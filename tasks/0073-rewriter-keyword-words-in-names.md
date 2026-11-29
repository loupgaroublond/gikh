+++
id = "0073"
title = "Diagnostic rewriter writes a keyword's Yiddish word into names that are not keywords"
status = "done"
waypoint = "W05"
kind = "bug"
priority = 1
owner = "tests-w04-followups (sonnet) wrote the tests and checks; impl-w04-followups (opus) fixed the code"
depends_on = []
created = 2026-11-29T01:46:27Z
updated = 2026-11-29T02:12:13Z
evidence = ["evidence/W04/followups-tests-report.md", "evidence/W04/followups-implementation-report.md", "evidence/W04/followups-scripts-fix.md", "evidence/W04/review.md"]
closed_reason = "A quoted keyword word is left alone where the file uses it only as a name (D-0039); 12 locked tests (suite W04_7, check W04.8); 287 tests pass (orchestrator re-ran them and both checks)"
+++

From the W04 review (`evidence/W04/review.md`, S2). `docs/b-to-c.md` §6.3 step 3.2 replaces any quoted
run that equals a keyword row's English. Contextual keywords are also ordinary names (`copy`, `none`,
`each`, `get`, `set`, `optional`, …), so `[1].copy()` reports "has no member 'קאָפּירן'", a word that
appears nowhere in the source. The code does what the design says; the design must change.

## Acceptance criteria

- A run is replaced only when the source map has a `keyword` entry with that text (or the rule is limited
  to reserved keywords); new locked rewriter cases for `copy` and `none`; `docs/b-to-c.md` updated; a
  decision records the choice.
