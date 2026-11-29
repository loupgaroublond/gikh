+++
id = "0085"
title = "gikh fmt can turn a name into a keyword through a spelling variant"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 0
owner = "tests-0085 (sonnet), then an implementer"
depends_on = []
created = 2026-11-29T06:22:23Z
updated = 2026-11-29T17:46:38Z
evidence = ["evidence/W05/0085-tests-report.md", "evidence/W05/0085-implementation-report.md", "evidence/W00/review-11-d0048.md", "evidence/W00/review-12-d0050.md", "evidence/W05/check-non-gui-334e6ae.log"]
closed_reason = "Fixed at 4ad0e40; 17 tests and check W05.9 written and locked before the fix. 369 tests and all 58 non-GUI checks pass at 334e6ae. Two older locked expectations contradicted D-0045 and were changed by reviewed lock changes (D-0048: a W05.4 test message; D-0050: check W05.4 row choice). The # keywords are not covered: task 0088 (D-0049)."
+++

From the W05 review (`evidence/W05/review.md`, F1); decided in D-0045 (tentative; QUESTIONS E8).
`פֿונקציע שאפן() -> Int` builds; after `gikh fmt` the name is `שאַפֿן` (`init`) and the file no longer
compiles; `verify` passes on it. 70 spelling rows have a keyword's word as their official spelling.

## Acceptance criteria

- `fmt` leaves such a word alone and warns; `verify` reports it with its position and both remedies; a
  backticked word is untouched; new locked tests written before the code (a name spelled `שאפן`; a
  reference spelled `פאלש`); `docs/fmt-and-verify.md` updated; every earlier check still passes.
