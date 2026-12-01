+++
id = "0141"
title = "Syntactic scan: an own name of any kind hides a framework static member (regression of task 0130)"
status = "open"
waypoint = "W08"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0130"]
created = 2026-12-01T10:00:00Z
updated = 2026-12-01T10:00:00Z
evidence = ["evidence/W07/gen-round-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W07/gen-round-review.md` F1 (should-fix; reproduced: a model with `var title` hides `Font.title`, 12 symbols become 8). `SyntacticScanner.swift:288-290` matches `T.member` on a framework type against every declared name of the project, locals and parameters included (D-0107 choice 6).

- Tests first. An own name counts for `T.member` only when the project declares a static member of that name in an extension of that type (or of a protocol the type is reached through); a stored property, local or parameter of the same name hides nothing.
- The locked `T0130_3_OwnExtensionSyntactic` tests still pass.
- The index path is not affected; say in docs/tooling.md what the syntactic path can and cannot tell.
