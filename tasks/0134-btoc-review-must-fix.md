+++
id = "0134"
title = "B→C review must-fix: three silent changes of meaning (shadowing in a condition list, own protocol in another file, P9 to P11 see one file)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0120"]
created = 2026-12-01T04:00:00Z
updated = 2026-12-01T04:50:00Z
evidence = ["evidence/W09/btoc-review.md", "evidence/W09/0134-tests-report.md", "evidence/W09/0134-implementation-report.md", "evidence/W09/0134-build-and-tests-ac8386c.log"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W09/btoc-review.md` findings 1 to 3 (each reproduced there through `gikh compile` against `swiftc` on the English). Tests first, then an implementer.

1. Shadowing: a binding shadows the later conditions of its own condition list and a `where` clause (`guard let id = other, id > 100`; `case let id? where id > 100` in an `Identifiable` type print `-1 -1` today instead of `500 500`). The same function must not make P8 insert an unused `catch let` binding (a warning, an error in the builds). `ModeCRequirements.swift:366, 409, 412, 419, 425`.
2. A protocol the program declares in another file of the target is the program's own, not the framework's (`ModeCRequirements.swift:459`, `ModeCWriter.swift:324`); the target facts already carry the declared names.
3. P9 to P11 (built-in labels, memberwise labels, tuple labels) consult the target facts for the program's own declarations in other files: an own `subscript(keyPath:)`, an own property `element` or `offset` (`ModeCBuiltins.swift:145, 156, 166`).
- No app is converted for good before this is merged (D-0098).

## 2026-12-01: closed

Tests by an independent author, locked before the fix (D-0100); implemented by impl-0134 and merged at `ac8386c`. The orchestrator's run there: 891 tests in 125 suites pass, and `Tests/Fixtures/T0134/held/meaning.sh` shows the five programs mean the same through the Yiddish source (`evidence/W09/0134-build-and-tests-ac8386c.log`). The implementer's choices are D-0101; what it left open is in task 0135.
