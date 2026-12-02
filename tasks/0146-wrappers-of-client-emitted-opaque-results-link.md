+++
id = "0146"
title = "The Yiddish swiftdata app links: wrappers of originals that are emitted into the client and return an opaque type"
status = "review"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0146"
depends_on = []
created = 2026-12-02T04:10:00Z
updated = 2026-12-02T04:10:00Z
evidence = ["evidence/W09/0146-0155-impl-report.md", "evidence/W09/swiftdata-checks-first-run.log"]
closed_reason = ""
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
