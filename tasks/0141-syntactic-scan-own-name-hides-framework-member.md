+++
id = "0141"
title = "Syntactic scan: an own name of any kind hides a framework static member (regression of task 0130)"
status = "done"
waypoint = "W08"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0130"]
created = 2026-12-01T10:00:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/0138-0141-review.md", "evidence/W08/check-non-gui-d493d5d.log"]
closed_reason = "D-0115 item 7, D-0110; independent review agrees; its finding F4 is task 0164"
+++

## Acceptance criteria

From `evidence/W07/gen-round-review.md` F1 (should-fix; reproduced: a model with `var title` hides `Font.title`, 12 symbols become 8). `SyntacticScanner.swift:288-290` matches `T.member` on a framework type against every declared name of the project, locals and parameters included (D-0107 choice 6).

- Tests first. An own name counts for `T.member` only when the project declares a static member of that name in an extension of that type (or of a protocol the type is reached through); a stored property, local or parameter of the same name hides nothing.
- The locked `T0130_3_OwnExtensionSyntactic` tests still pass.
- The index path is not affected; say in docs/tooling.md what the syntactic path can and cannot tell.

## 2026-12-01: implemented

Implemented by impl-gen2 (merged at `5bf07aa`): the ten red tests pass, and docs/tooling.md states the limit D-0110 accepts. Waits for the independent review.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: own name counts for `T.member` only when the project declares a static member in an extension; T0130_3 tests still pass; docs/tooling.md states the limit. `Tests/GikhCoreTests/T0141_OwnNameSyntactic.swift`; mutation runs M11, M12 caught (`evidence/W08/0138-0141-review.md:169-170`); `docs/tooling.md:334-343` states what the syntactic path cannot tell (D-0110); review `evidence/W08/0138-0141-review.md:7` (0141 agrees with follow-ups; F4 at line 82 is task 0164); `evidence/W08/check-non-gui-d493d5d.log:86-89` PASS W08.1 to W08.4.
