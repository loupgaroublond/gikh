+++
id = "0085"
title = "gikh fmt can turn a name into a keyword through a spelling variant"
status = "in_progress"
waypoint = "W06"
kind = "bug"
priority = 0
owner = "tests-0085 (sonnet), then an implementer"
depends_on = []
created = 2026-11-29T06:22:23Z
updated = 2026-11-29T06:23:55Z
evidence = []
closed_reason = ""
+++

From the W05 review (`evidence/W05/review.md`, F1); decided in D-0045 (tentative; QUESTIONS E8).
`פֿונקציע שאפן() -> Int` builds; after `gikh fmt` the name is `שאַפֿן` (`init`) and the file no longer
compiles; `verify` passes on it. 70 spelling rows have a keyword's word as their official spelling.

## Acceptance criteria

- `fmt` leaves such a word alone and warns; `verify` reports it with its position and both remedies; a
  backticked word is untouched; new locked tests written before the code (a name spelled `שאפן`; a
  reference spelled `פאלש`); `docs/fmt-and-verify.md` updated; every earlier check still passes.
