+++
id = "0138"
title = "Selection gaps the apps still hit: sin(_:), NSRange(_:in:), App.init() (plan P3)"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0110"]
created = 2026-12-01T09:30:00Z
updated = 2026-12-01T09:30:00Z
evidence = ["evidence/W07/0110-0125-implementation-report.md"]
closed_reason = ""
+++

## Acceptance criteria

After the generator round of tasks 0110 and 0125 the five apps have 18 Mode C compile errors (`evidence/W07/0110-0125-apps/`). This task covers six of them and one scan line (plan item P3, `docs/w09-test-plan.md` §1.1).

- charts, `WeatherStore.gikh:30,31,32,34`: `cannot find 'סינוס' in scope` (4), and the type-checker timeout at `:34` that is expected to go with them. The apps call `sin(Double)`, which the index reports as Darwin's; it is selected and wrapped (plan Q13 says where it belongs), or the reason it cannot be is recorded.
- viewer, `SourceTextView.gikh:78`: `incorrect argument label in call (have '_:אין:', expected '_:in:')`: `NSRange(_:in:)`, declared on `_NSRange` in Foundation's overlay, is selected and wrapped.
- `SwiftUI.App init()` is classified so that `gikh scan --format diff` shows no `+` line for it (plan: `no-rename-needed`).
- Tests first. After the fix: the charts and viewer errors above are gone, the scan of the five apps with complete index stores (D-0104) has no `+` line left for these symbols, and no other app error appears.
