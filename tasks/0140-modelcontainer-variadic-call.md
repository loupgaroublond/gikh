+++
id = "0140"
title = "swiftdata: ModelContainer(for:configurations:) has no exact match (the variadic overload beside the completed array overload)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0110"]
created = 2026-12-01T09:30:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/0138-0141-review.md", "evidence/W09/0184-proposed-lock-change/trial.log", "evidence/W09/0184-review.md"]
closed_reason = "D-0111 item 3, D-0115; the call resolves as its English twin does (W09d.11 on the reviewed list); the review's F1 moved to task 0183"
+++

## Acceptance criteria

swiftdata, `LibraryStore.gikh:37:24`: `no exact matches in call to initializer`. Before task 0110 the Yiddish call silently took the array overload; with the family completed (D-0084) the array overload is wrapped beside the variadic one, which cannot be wrapped, and the call no longer resolves (`evidence/W07/0110-0125-implementation-report.md` §11).

- Find which rule should carry the variadic call: the `variadic` fallback context of B→C (tasks 0093 to 0095, D-0071) applied to this initializer, or a generator rule; record the decision.
- Tests first. After the fix the swiftdata app's per-file type check has 0 errors and the call resolves to the declaration its English twin resolves to.

## 2026-12-01: implemented

Implemented by impl-gen2 (merged at `2932c63`; D-0111 item 3, D-0115). The swiftdata app's per-file type check has 0 errors in the orchestrator's run. Waits for the independent review.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: find which rule carries the variadic call and record it: D-0111 item 3 and D-0115. After the fix the swiftdata per-file type check has 0 errors (`evidence/W09/W09.0-with-target-facts-8cb0992.log`, swiftdata line) and the call resolves to the declaration its English twin reaches: `evidence/W09/0184-proposed-lock-change/trial.log:90` `PASS W09d.11` with 1 listed difference (`scripts/examples/known-differences/swiftdata.txt`: BookEditorView:20, not LibraryStore:37), reviewed in `evidence/W09/0184-review.md:382` APPROVE WITH CHANGES (D-0168). The independent review `evidence/W08/0138-0141-review.md:252` DISAGREED on the own-initializer rule that task introduced (F1); that part is moved to task 0183 (open: the English-labelled twin, D-0139) and 0166 (F2, open), not closed here.
