+++
id = "0041"
title = "Lexer splits a name at `$`; a keyword word inside it is converted"
status = "done"
waypoint = "W04"
kind = "bug"
priority = 0
owner = "tests-0041 (sonnet) wrote the tests; impl-0041 (opus) fixed the lexer"
depends_on = []
created = 2026-11-28T06:35:07Z
updated = 2026-11-28T20:39:29Z
evidence = ["evidence/W04/0041-tests-report.md", "evidence/W04/0041-implementation-report.md", "evidence/W04/0041-swift-test.log"]
closed_reason = "12 locked tests (check W04.0) pass; 205 tests pass; orchestrator re-ran the tests and read the diff"
+++

From the W03 review (`evidence/W03/review.md`, S1); see D-0025.

Swift accepts `$` inside an identifier (`a$b`). The Mode B lexer treats `$` as a word boundary:
`לאז א$ב = 1` reports the name `א` only, and `לאז זיך$ב = 1` converts the keyword word inside the
identifier, giving `self$ב`. No diagnostic.

## Acceptance criteria

- `$` is a word-continuation character; new locked tests cover both cases (added through the
  lock process); every earlier check still passes.
