+++
id = "0138"
title = "Selection gaps the apps still hit: sin(_:), NSRange(_:in:), App.init() (plan P3)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0110"]
created = 2026-12-01T09:30:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/0138-0141-review.md", "evidence/W09/W09.0-with-target-facts-8cb0992.log"]
closed_reason = "D-0111, D-0115; independent review agrees with follow-ups; per-file type check 0 errors"
+++

## Acceptance criteria

After the generator round of tasks 0110 and 0125 the five apps have 18 Mode C compile errors (`evidence/W07/0110-0125-apps/`). This task covers six of them and one scan line (plan item P3, `docs/w09-test-plan.md` §1.1).

- charts, `WeatherStore.gikh:30,31,32,34`: `cannot find 'סינוס' in scope` (4), and the type-checker timeout at `:34` that is expected to go with them. The apps call `sin(Double)`, which the index reports as Darwin's; it is selected and wrapped (plan Q13 says where it belongs), or the reason it cannot be is recorded.
- viewer, `SourceTextView.gikh:78`: `incorrect argument label in call (have '_:אין:', expected '_:in:')`: `NSRange(_:in:)`, declared on `_NSRange` in Foundation's overlay, is selected and wrapped.
- `SwiftUI.App init()` is classified so that `gikh scan --format diff` shows no `+` line for it (plan: `no-rename-needed`).
- Tests first. After the fix: the charts and viewer errors above are gone, the scan of the five apps with complete index stores (D-0104) has no `+` line left for these symbols, and no other app error appears.

## 2026-12-01: implemented

Implemented by impl-gen2 (merged at `2932c63`, regenerated at `8cb0992`; D-0111, D-0115). The orchestrator's run at `8cb0992`: 992 tests pass; with the proposed correction of check W09.0 (D-0113) the charts and viewer errors are gone and the scan has no `+` line. Waits for the independent review.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: `sin(_:)` wrapped or reason recorded, `NSRange(_:in:)` wrapped, `App.init()` classified so the scan has no + line, tests first. Implemented in D-0111 and D-0115; `evidence/W09/W09.0-with-target-facts-8cb0992.log` shows 0 errors in the per-file type check of all five apps (charts and viewer errors gone) and `evidence/W09/2026-12-15-full-check-run.txt:94` `PASS W09.0` includes the scan-diff check. Review: `evidence/W08/0138-0141-review.md:7` "Tasks 0138, 0139 and 0141 do what their acceptance criteria … say, with follow-ups" (verdict line 252; its F-findings are tasks 0163, 0164, 0165 (done), 0166).
