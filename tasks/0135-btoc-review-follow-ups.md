+++
id = "0135"
title = "B→C review follow-ups: memberwise label and an init in an extension; attributes without a report row; the prepass ordering check"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0120"]
created = 2026-12-01T04:00:00Z
updated = 2026-12-01T04:00:00Z
evidence = ["evidence/W09/btoc-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W09/btoc-review.md` findings 4 to 6.

- A memberwise label is not rewritten when the call resolves to an `init` declared in an extension (today: a compile error). Tests first.
- `@autoclosure` and `@unknown` (and any attribute outside dictionary 5) that reach Mode C in English have a row in the fallback report; goes away for the three known words when task 0127 lands them.
- The check of the plugin prepass ordering with a target whose facts are not empty, in SwiftPM and Xcode (plan R13), is written (checks lane).
- The notes of finding 6 are read and either turned into tasks or closed here.
