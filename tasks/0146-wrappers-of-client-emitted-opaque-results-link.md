+++
id = "0146"
title = "The Yiddish swiftdata app links: wrappers of originals that are emitted into the client and return an opaque type"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0146"
depends_on = []
created = 2026-12-02T04:10:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0146-0155-impl-report.md", "evidence/W09/review-28-0146-0151-0163.md", "evidence/W09/0146-merged-checks.log"]
closed_reason = "D-0120, D-0122, D-0129; review 28 agrees on the anchors (change 1); W09d.7 and W09.1 pass"
+++

## Acceptance criteria

Check W09d.7 on the converted `Examples/swiftdata` (D-0117) fails at link: `opaque type descriptor for <<opaque return type of (extension in SwiftUI):SwiftUI.View.tag(_:includeOptional:)>>` and the same for `SwiftUI.View.task(name:priority:file:line:_:)` are undefined, referenced from the app's objects. Both originals are `@export(implementation)` in the SDK interface (no symbol in the framework); their wrappers in ביבליאָטעק are `@_transparent` and return `some View`.

- Tests first: a minimal program that calls each wrapper, built and linked as the example apps are, fails to link today and links after the fix; it runs and behaves as the English call.
- The cause is stated (who should emit the descriptor and why nobody does), not only a workaround found.
- The generator handles every selected original of that kind (list them from the interfaces: `@export(implementation)`, `@_alwaysEmitIntoClient`, back-deployed, with an opaque result), not only these two.
- W09d.7 passes for swiftdata; `gikh bridge --generate --check` and the W07/W08 checks still pass (goldens change only by a reviewed lock change).

## Notes

2026-12-02: diagnosed (`evidence/W09/0146-diagnosis-report.md`), fix decided (D-0120), interface decided and tests locked (D-0122): 23 tests with task 0155, 13 red at the head; check W09.1.

2026-12-02T11:25:00Z: implemented and merged (D-0129); W09.1, W09d.7 and W09e.7 pass in the lane's run; independent review is task 0170.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: tests first (T0146 suites, D-0122); cause stated (`evidence/W09/0146-diagnosis-report.md`, D-0120); the generator handles every such original (D-0129); W09d.7 passes and `bridge --generate --check` and the W07/W08 checks still pass: `evidence/W09/0146-merged-checks.log:2` (15 files identical), `:9` PASS W09d.7, `:13` PASS W09e.7, `:17` PASS W09.1. Review: `evidence/W09/review-28-0146-0151-0163.md:320` "Changes 1 (anchors) and 2 (typeImports) agree, with follow-ups" (follow-ups: tasks 0180, 0181, 0182).
