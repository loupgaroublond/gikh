+++
id = "0151"
title = "The compiler crashes on the Mode C of swiftui and charts: MandatoryInlining deserializing the wrapper of CGSize.height"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T05:20:00Z
updated = 2026-12-02T05:20:00Z
evidence = ["evidence/W09/swiftui-mode-c-compiler-crash.log"]
closed_reason = ""
+++

## Acceptance criteria

Checks W09b.7 and W09c.7 (and .11, .12, which compile too) fail without an error message: swift-frontend 6.4.2 segfaults. Reproduced by hand on swiftui: `gikh to-hybrid Examples/swiftui/Sources -o c --project Examples/swiftui --module RecipeBook`, `gikh implicit-imports c/_GikhImplicitImports.swift`, `xcrun swiftc -swift-version 6 -parse-as-library -module-name App -I <products> -wmo -emit-sil -o out.sil c/*.swift`. The stack dump: `MandatoryInlining`, "While deserializing SIL function" `(extension in _יסוד):__C.CGSize.הײך.getter : CoreGraphics.CGFloat`, the `@_transparent get` wrapper of `CGSize.height` in `Sources/ביבליאָטעק/״יסוד/״יסוד.swift`. Check W09.0 only type-checks and cannot see it.

- Tests first: a minimal program using the wrapper (and `ברײט`, and the same shape on CGPoint and CGRect) that is compiled to SIL or linked, crashes the compiler today and builds and runs after the fix.
- The cause is narrowed (what about this wrapper's serialized SIL the compiler cannot read: the imported C struct, the module it is declared in against the module the interface names, the type spelling `CoreFoundation.CGFloat`), and every wrapper of the same shape is covered by the fix.
- W09.0 or a new check compiles the apps' Mode C beyond type-checking, so that this class cannot hide again (a new check is locked like any other).
- W09b.7 and W09c.7 get past this point.
