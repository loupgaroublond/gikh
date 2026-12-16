+++
id = "0151"
title = "The compiler crashes on the Mode C of swiftui and charts: MandatoryInlining deserializing the wrapper of CGSize.height"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0151"
depends_on = []
created = 2026-12-02T05:20:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0151-impl-report.md", "evidence/W09/0151-merged-checks.log", "evidence/W09/review-28-0146-0151-0163.md"]
closed_reason = "D-0123 and D-0130: a module that names CGFloat imports CoreGraphics; W09.0b added; W09b.7 and W09c.7 pass; review 28 agrees"
+++

## Acceptance criteria

Checks W09b.7 and W09c.7 (and .11, .12, which compile too) fail without an error message: swift-frontend 6.4.2 segfaults. Reproduced by hand on swiftui: `gikh to-hybrid Examples/swiftui/Sources -o c --project Examples/swiftui --module RecipeBook`, `gikh implicit-imports c/_GikhImplicitImports.swift`, `xcrun swiftc -swift-version 6 -parse-as-library -module-name App -I <products> -wmo -emit-sil -o out.sil c/*.swift`. The stack dump: `MandatoryInlining`, "While deserializing SIL function" `(extension in _יסוד):__C.CGSize.הײך.getter : CoreGraphics.CGFloat`, the `@_transparent get` wrapper of `CGSize.height` in `Sources/ביבליאָטעק/״יסוד/״יסוד.swift`. Check W09.0 only type-checks and cannot see it.

- Tests first: a minimal program using the wrapper (and `ברײט`, and the same shape on CGPoint and CGRect) that is compiled to SIL or linked, crashes the compiler today and builds and runs after the fix.
- The cause is narrowed (what about this wrapper's serialized SIL the compiler cannot read: the imported C struct, the module it is declared in against the module the interface names, the type spelling `CoreFoundation.CGFloat`), and every wrapper of the same shape is covered by the fix.
- W09.0 or a new check compiles the apps' Mode C beyond type-checking, so that this class cannot hide again (a new check is locked like any other).
- W09b.7 and W09c.7 get past this point.

## Notes

2026-12-02 (orchestrator, by hand; scratch only): narrowed to a seven-line module.

- Wrapper module `M`: `import Foundation` / `extension CGSize { public var hh: CGFloat { @_transparent get { self.height } } }`,
  built with `swiftc -swift-version 5 -parse-as-library -emit-module`. Client: `import CoreGraphics` / `import M` /
  `func f(_ s: CGSize) -> CGFloat { s.hh }`, `swiftc -swift-version 6 -emit-sil`: swift-frontend 6.4.2 segfaults in
  MandatoryInlining while deserializing the getter.
- No crash when the wrapper module also has `import CoreGraphics`; none when the CLIENT imports `Foundation` instead of
  `CoreGraphics`; none with `@inlinable get` instead of `@_transparent get`.
- The qualified spellings (`CoreFoundation::CGSize`, `CoreFoundation.CGFloat`), language mode, `-enable-testing` and the
  Hebrew names make no difference. With only `import CoreFoundation` the module does not even build
  ("standard library type 'CGFloat' is missing or broken").
- The same crash for `ברײט`, the setter of `הײך`, and `CGPoint`'s `איקס` through the real library.
- So the generated `״יסוד` module (it imports Foundation and CoreFoundation, not CoreGraphics) wraps CoreGraphics struct
  fields without importing the module that owns `CGFloat`'s Swift side. First fix to try: the generator adds
  `import CoreGraphics` to a module that wraps declarations whose types come from it (`bibliotek/config.yaml` lists the
  imports per module); check it against the four-line client `import CoreGraphics; import ביבליאָטעק; s.הײך`.

2026-12-02T07:15Z: cause confirmed, fix decided, tests locked (D-0123): 11 tests, all red at the head; check W09.0b. Evidence: `evidence/W09/0151-tests-report.md`.

2026-12-02T12:07:00Z: implemented and merged (D-0130); independent review is task 0170.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: tests first (`evidence/W09/0151-tests-report.md`, 11 tests, D-0123); cause narrowed and every wrapper of the shape covered (`evidence/W09/0151-impl-report.md`, review 28 N6: no second C type with CGFloat's hazard among 38 mapped declarations); a new check compiles beyond type-checking: `scripts/checks/W09.0b.sh`, locked, `evidence/W09/0151-merged-checks.log:1` `PASS W09.0b`; W09b.7 and W09c.7 pass (`:11`, `:23`). Review: `evidence/W09/review-28-0146-0151-0163.md:107-128` (change 2) and the verdict line 320 (changes 1 and 2 agree, follow-ups 2 to 4).
