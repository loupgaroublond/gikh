+++
id = "0075"
title = "private(set) does not compile: the detail of a declaration modifier is written in Yiddish in Mode C"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 0
owner = "tests-0075 (sonnet) wrote the tests and check; impl-0075 (opus) fixed the code"
depends_on = []
created = 2026-11-29T01:58:36Z
updated = 2026-11-29T06:38:48Z
evidence = ["evidence/W04/0075-tests-report.md", "evidence/W04/0075-implementation-report.md", "evidence/W04/0075-tests-before-lock.sha256"]
closed_reason = "The detail of a declaration modifier is a keyword use in both directions (D-0046); 19 locked tests and check W04.9; 352 tests pass and W04.9 passes on the merged tree (orchestrator ran them); tests and script byte-identical to what their author delivered before the fix"
+++

From the W06 design (`evidence/W06/design-report.md`, experiment 2.6 and section 7 item 4; D-0041).
swift-syntax makes the `set` in `private(set)` an identifier, so B→C leaves the Yiddish word in place and
the compiler reports "expected 'set' as subject of 'private' modifier". The five example apps have seven
of these.

## Acceptance criteria

- B→C writes the detail of a declaration modifier in English when it is a keyword's word, records it as a
  `keyword` entry in the source map, and C→B writes it back; new locked tests (a golden with
  `private(set)` that also compiles); `docs/b-to-c.md` §3 updated; every earlier check still passes.

The W05 review (F2) confirms the scope the tests already cover (every declaration-modifier and
`unowned(…)` detail) and that C→B must restore the detail by syntax, not through the map, so the locked
W05.3 test keeps holding.
