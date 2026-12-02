# Task 0151: diagnosis, fix proposal and held tests (tests lane)

Workspace at `488b7799`. Swift 6.4.2, Xcode SDK MacOSX27.2. Nothing in `Sources/`, `bibliotek/`, or any locked
file was changed in the workspace; the generator change exists only as a scratch prototype
(`evidence/W09/0151-prototype.diff`).

## Summary

- **Cause, confirmed.** The Clang importer types the C typedef `CGFloat` as `Double` in a compilation where the
  Swift module `CoreGraphics` is not loaded, and as `CGFloat` where it is. The Foundation wrapper module `״יסוד` is
  compiled without it; every program importing the umbrella has it. A `@_transparent` wrapper whose body touches
  a C declaration with `CGFloat` in its own signature is serialized with one typing and read with the other; the
  deserializer's error path segfaults.
- **Affected today:** four properties, eight accessors, all in `״יסוד`: `CGPoint.x`, `CGPoint.y`, `CGSize.width`,
  `CGSize.height`. They are exactly the manifest's `typeCorrections` (D-0074 item 5).
- **Fix that works (prototype, regenerated library):** `״יסוד` gets a plain `import CoreGraphics`. The four-line
  client, the swiftui and the charts Mode C then compile to SIL, -Onone and -O. No locked file and no golden changes.
- **Next failure of swiftui and charts:** at link, one undefined symbol (the opaque result type of
  `View.tag(_:includeOptional:)`), F5. Not fixed here; it needs its own task.
- **W09.0 is blind to this class by design.** New check `scripts/checks/W09.0b.sh`: red at head, green on the
  prototype.
- **Held tests:** 2 suites, 11 tests; at head 11 fail (36 issues, 5 s, no hang); on the prototype 11 pass.

## Findings

### F1. The cause (confirmed on hand-made modules, swift 6.4.2, Xcode SDK)

The crash is a mismatch of the Clang importer's view of one C declaration between two compilations.
In a compilation where the Swift module `CoreGraphics` is not loaded, the C typedef `CGFloat` is
imported as `Swift.Double`: `import Foundation; print(type(of: CGSize().height))` prints `Double`.
With `CoreGraphics` loaded (directly, or through AppKit, SwiftUI, Charts, CoreText, QuartzCore,
ApplicationServices) it prints `CGFloat`. Single imports that leave it `Double`: Foundation,
Foundation+CoreFoundation, UniformTypeIdentifiers, Symbols, and the whole import list of the
generated Foundation wrapper module.

So the wrapper `extension CGSize { public var hh: CGFloat { @_transparent get { self.height } } }`
compiled with `import Foundation` serialises
`%2 = struct_extract %0, #CGSize.height; %3 = struct $CGFloat (%2)` (a Double field wrapped into a
CGFloat by the implicit conversion). The same source compiled with `import CoreGraphics` serialises
`struct_extract; return`. A client that has CoreGraphics loaded sees `CGSize.height : CGFloat`, the
deserializer finds the field with another type than recorded, and
`ModularizationError::diagnose` itself segfaults (fields, ObjC methods) or aborts with a real message
(C functions: "reference to declaration 'NSMakeSize' broken by a context change").

`@inlinable` instead of `@_transparent` only postpones it: no crash at `-Onone`, the same crash at
`-O` (pass PerformanceSILLinker). Type-checking (`-typecheck`) never reads the SIL body: exit 0.

### F2. The matrix (scratch `matrix/run.sh`, one wrapper module per shape, client `-emit-sil`)

Wrapper module imports `Foundation, CoreFoundation`; client imports `Foundation, CoreGraphics`
(the same result with client `SwiftUI` or `AppKit`):

| shape (body of the transparent wrapper) | result |
|---|---|
| `CGSize.height` get; get+set | segfault (exit 139) |
| `CGPoint.y` get | segfault |
| `CGVector.dx`, `CGAffineTransform.a` get | segfault |
| `NSEdgeInsets.top`, `NSAffineTransformStruct.m11` get | segfault |
| `NSAffineTransform.rotate(byDegrees:)` (ObjC method, CGFloat parameter) | segfault |
| `NSMakeSize(a, b)`, `NSWidth(r)` (C functions, CGFloat in the signature) | abort (exit 134), "broken by a context change" |
| `CGRect.origin` get, get+set; `CGRect.size` get | no crash |
| `CGPoint.init(x:y:)`, `CGSize.init(width:height:)` with Double or CGFloat parameters, `CGRect.init(origin:size:)` | no crash |
| `CGFloat.infinity`, `CGFloat.native` | no crash |
| `NSRange.location` | no crash |

Client importing only `Foundation`: nothing crashes (both sides see Double).
Wrapper module with `import CoreGraphics` added (plain, not `@_exported`): nothing crashes with a
client importing `Foundation`+`CoreGraphics`, only `Foundation`, or `SwiftUI`; and two shapes that
did not even build before (`Self.zero`, an Int-parameter init) build.

The rule: a wrapper is at risk when its body uses a C or Objective-C declaration whose own
signature has the C type `CGFloat` (a struct field of that type, a function or method with it as a
parameter or result), and the wrapper module is compiled without the Swift module `CoreGraphics`
loaded. Not C structs in general, not "a type from a module that is not imported" in general:
struct-typed fields (`CGRect.origin`) and Swift-side members are safe.

### F3. The real library and the real generator

Head library (workspace build), client `import CoreGraphics; import ביבליאָטעק; func f(_ s: CGSize) -> CGFloat { s.הײך }`,
`swiftc -swift-version 6 -parse-as-library -I <products> -emit-sil`: exit 139,
`While deserializing SIL function "$sSo6CGSizeV009___GhcfpEbE006IdbmFe12CoreGraphics7CGFloatVvg"`.
A client that imports only `Foundation` and the umbrella crashes too: the umbrella loads CoreGraphics through the
other wrapper modules. So every program that uses one of these accessors through `ביבליאָטעק` is affected.

Which wrapper modules are compiled in the "Double" world, measured by type-checking
`import <wrapper module>; let _: CGFloat.Type = type(of: CGSize().height)` against the head library:
`_יסוד` (Foundation), `_אײנהײטלעך_טיפּ_אידענטיפֿיקאַטאָרן` (UniformTypeIdentifiers) and `_סימבאָלן` (Symbols) fail with
"cannot convert value of type 'Double.Type' to specified type 'CGFloat.Type'"; CoreGraphics, SwiftUI, Charts,
SwiftData, AppKit and the umbrella pass. Only `״יסוד` has wrappers of the shape at risk today; the other two would
crash the same way the day a CGFloat-typed C declaration is selected in them. With the prototype's library all
nine modules that see `CGSize` pass (the two re-export `״יסוד`, which now loads CoreGraphics).

The generator already knows the set. `docs/bibliotek-generator.md` §3.2 (D-0074 item 5) says the importer's typing
"depends on the imports", and the type probes are compiled "as a program importing ביבליאָטעק sees them". The
probes corrected the declared type of the wrapper to `CGFloat`; nothing made the wrapper module itself be compiled
in that same context. `gikh bridge --generate` prints:
`type probes: 7 declarations, 18 probe lines, 4 corrected: Foundation.CGPoint x; Foundation.CGPoint y; Foundation.CGSize height; Foundation.CGSize width`.

Affected wrappers in the current library (all in `Sources/ביבליאָטעק/״יסוד/״יסוד.swift`): the getter and the setter of
`CGPoint.איקס`, `CGPoint.איגרעק`, `CGSize.הײך`, `CGSize.ברײט`. Not affected, checked through the real library by the
held client: `CGPoint.init(איקס:איגרעק:)`, `CGSize.init(ברײט:הײך:)`, `CGRect.אורשפּרונג`, `CGFloat.אומענדלעכקײט`.

### F4. The proposed generator change, and the experiment

**The rule in general.** A wrapper module must be compiled with the same Clang-importer view as its clients. For
this SDK that is one fact: where a C `CGFloat` can be seen, the Swift module `CoreGraphics` must be loaded.

**What I propose and prototyped** (`evidence/W09/0151-prototype.diff`, about 45 lines in three GikhCore files):
an optional top-level list in `bibliotek/config.yaml`,

    typeImports:
      - {type: CGFloat, module: CoreGraphics}

and in the emitter (BG §7.4): a wrapper module one of whose generated declarations names `type` as a whole
identifier gets a plain `import <module>` among its "other modules" (sorted, written once), unless `module` is one
of the group's own modules. Plain, not `@_exported`: the wrapper module of CoreGraphics depends on `״יסוד`, and a
plain import is enough (matrix: a client importing only Foundation plus such a wrapper does not crash). The
corrected type text is what the emitter sees, so every probed and corrected declaration triggers the rule.

**Experiment** (scratch copy, `gikh bridge --generate`, 4m57s): exactly two generated files change, by one line
each: `״יסוד.swift` and `״דיאַגראַמען.swift` (Charts; it names CGFloat and did not import CoreGraphics by name; harmless,
Charts loads it anyway) gain `import CoreGraphics`. `bibliotek/manifest.yaml` and
`Sources/GikhCore/Generated/CompiledBibliotek.swift` are byte-identical. Then:

| | head library | prototype library |
|---|---|---|
| four-line client, CoreGraphics / SwiftUI | exit 139 | exit 0 / exit 0 |
| swiftui Mode C, `-wmo -emit-sil` (the task's commands) | exit 139, `CGSize.הײך.getter` | exit 0, 0 errors |
| charts Mode C, `-wmo -emit-sil` | exit 139, `CGPoint.איקס` getter (`$sSo7CGPointV009___GhcfpEbE006Edbsyx12CoreGraphics7CGFloatVvg`) | exit 0, 0 errors |
| the same with `-typecheck` | exit 0 (both apps) | exit 0 |

**Costs.** No locked file changes and no golden changes:
- `swift test` in the scratch copy with the prototype: `Test run with 1005 tests in 142 suites passed`.
- `scripts/checks/W07.2.sh` against the copy: exit 0 (it compares only the leading `@_exported import` lines).
- `gikh bridge --generate --check` after regenerating: `15 files identical`, exit 0.
- The W07 and W08 fixture configurations have no `typeImports` key and generate as before (the key is optional).
- Files the implementer changes: `Sources/GikhCore/BibliotekConfig.swift`, `BibliotekConfigLoader.swift`,
  `BibliotekGenerating.swift`; `bibliotek/config.yaml` (2 lines); the two generated files (1 line each);
  `docs/bibliotek-generator.md` §4 and §7.4; a decision in `DECISIONS.md`.
- Not run against the prototype: W07.1, W07.3 to W07.11, W08.x, the xcodebuild checks.

**What the rule does not cover.** A declaration the probes cannot form (generic, mutating, effectful getter,
operator, subscript: "type not probed") keeps the synthesized `Swift.Double`, so its text does not name CGFloat and
would not trigger the import. There is none today (7 probed, 0 not probed), and in `״יסוד` the import is there
anyway. The held test `everyWrapperModuleThatSeesCGSizeTypesItsFieldsAsCGFloat` and check W09.0b cover that gap
from the outside.

### F5. What swiftui and charts hit next

With the prototype library both apps' Mode C compile to SIL. Linking by hand
(`xcrun swiftc -swift-version 6 -parse-as-library -module-name App -I <products> -L <products> -lביבליאָטעק -wmo -o app c/*.swift`)
fails for both with the same single undefined symbol:

    Undefined symbols for architecture arm64:
      "opaque type descriptor for <<opaque return type of (extension in SwiftUI):SwiftUI.View.tag<A where A1: Swift.Hashable>(_: A1, includeOptional: Swift.Bool) -> some>>"

The English originals (`.mode-a/swiftui`, `.mode-a/charts`) link with the same command. Reduced to four lines:
`import SwiftUI; import ביבליאָטעק; struct V: View { var body: some View { Text("a").עטיקעט(1) } }` plus a `@main`,
same error, with and without `-O`. In SwiftUICore's interface `View.tag(_:includeOptional:)` is
`@export(implementation)` with its body printed: it is emitted into each client and the framework exports no
opaque type descriptor for it. The wrapper `עטיקעט(_:אַרײַנרעכענען־אָפּציאָנעל:)` in `״גיך־ו״י.swift` (line 3058) returns
`some SwiftUICore::View` by forwarding to it, so the wrapper's own opaque type refers to that descriptor. I did not
investigate further (435 `@export(implementation)` lines in that interface; how many are wrapped and return
`some` is not counted). This was a hand link, not xcodebuild; W09b.7 and W09c.7 were not run.

### F6. W09.0 and the deeper check

W09.0 (`scripts/examples/w09-0.sh`, `tcpf.sh`) runs `swiftc -typecheck`, one frontend job per file. A type check
never deserializes a function body from a library module, so it is blind to this class by construction, not by a
bug: at head `-typecheck` of both apps exits 0. The first check that sees it is W09x.7 (xcodebuild), late and with
no error line.

New, as new files (the existing ones are untouched): `scripts/checks/W09.0b.sh` and its helper
`scripts/examples/w09-0b.sh`. For each of the five apps it makes Mode C as W09.0 does, then compiles it as one
module with `swiftc -emit-sil -wmo`, at `-Onone` (transparent wrappers are inlined) and at `-O` (`@inlinable`
bodies are read too). Nothing is linked or run; about 55 s. A crash is reported with its "While deserializing"
line. Runs (`evidence/W09/0151-w09.0b-runs.txt`):
- head: exit 1, `W09.0b failed (4 failures); first: swiftui: swiftc -emit-sil -wmo -Onone exit 139: 5. While deserializing SIL function "$sSo6CGSizeV…"`; cli, swiftdata and viewer compile.
- scratch copy with the prototype: exit 0, `W09.0b: the Mode C of every app compiles to SIL, -Onone and -O`.

It does not link, so it does not see F5.

## The tests

All new; held, because they fail at head. Sums: `evidence/W09/0151-tests-before-lock.sha256` (16 files).

`Tests/Fixtures/T0151/held/T0151_1_TypeImports.swift.txt`, suite `T0151_1_TypeImports`, 7 tests, generator on the
fixture `Tests/Fixtures/T0151/imports/` (Base stands for Foundation, Graphics for CoreGraphics), lexicon
`Tests/Fixtures/T0151/lexicon/` (placeholder words). No new Swift API is assumed; only the configuration key.
- `theModuleWhoseWrappersNameTheTypeImportsItsModule`: Base's file has the field wrapper and its plain imports are `import Graphics`, `import Swift`; never `@_exported`.
- `theImportIsWrittenBeforeTheFirstDeclaration`.
- `aModuleThatNeverNamesTheTypeIsUnchanged`: `ScalarField` is not `Scalar` (whole token).
- `theGroupThatOwnsTheModuleImportsItOnlyAsExported`.
- `aModuleWhoseInterfaceAlreadyImportsItWritesItOnce`.
- `nothingElseChanges`: against `config-without-rule.yaml`: same files, same manifest, one file differs by one line.
- `aMalformedItemIsRejectedAtItsLine`: unknown key, missing `type`/`module`, a non-identifier, each at the item's line.

`Tests/Fixtures/T0151/held/T0151_2_Library.swift.txt`, suite `T0151_2_Library`, 4 tests (7 cases), through
`swiftc` and the library beside `gikh` (as `T0145_2_Meaning`). The Yiddish names come from
`CompiledBibliotek.manifest`; none is pinned. Client template: `Tests/Fixtures/T0151/clients/client.swift.txt`.
- `aProgramUsingTheFieldWrappersCompilesPastSILAndRuns(importing:)` for CoreGraphics, SwiftUI, Foundation: `-emit-sil`, then an executable with `-warnings-as-errors`, run, output equals `clients/expected.txt` (getter and setter of the four properties, the two initializers, `CGRect.origin`, `CGFloat.infinity`).
- `theSameProgramCompilesOptimized(importing:)` for CoreGraphics, SwiftUI: `-O -emit-sil` (guards against "fixing" with `@inlinable`).
- `everyCorrectedDeclarationIsUsableFromAProgramThatLoadsCoreGraphics`: one small client per manifest `typeCorrections` entry (read and write), so a failure names the wrapper; a correction that is not a property records an issue asking for the test to be extended.
- `everyWrapperModuleThatSeesCGSizeTypesItsFieldsAsCGFloat`: the cause, type-check only, for every wrapper module of the manifest.

A compiler crash is seen as `swiftc` exit 1 with "signal 11" or "Stack dump" on standard error; nothing hangs.

**Red** (workspace at head; held files copied to `Tests/GikhCoreTests/`, `swift build --build-tests -Xswiftc -warnings-as-errors` complete, `swift test --skip-build --filter 'T0151_'`, copies removed): exit 1,
`Test run with 11 tests in 2 suites failed after 4.939 seconds with 36 issues`: 11 of 11 fail. Suite 1 fails on
`.unknownKey(config.yaml:14, key: "typeImports")`; suite 2 on `!crashed` and on
`wrapper modules compiled without CoreGraphics loaded`. Lines: `evidence/W09/0151-red-run.txt`.

**Green** (scratch copy with the prototype and the regenerated library, same commands):
`Test run with 11 tests in 2 suites passed after 6.550 seconds`.

**What a wrong implementation could still pass.**
- Suite 2 passes with any change that makes `״יסוד` load CoreGraphics (a hand edit of the generated file, an
  unconditional import); only suite 1 pins the rule, and `gikh bridge --generate --check` pins that the committed
  library is the generator's.
- Suite 1 does not pin how "names the type" is decided beyond whole-token matching in the generated text.
- Neither sees a link failure (F5), nor a wrapper of the same class that no app and no `typeCorrections` entry uses
  in a module that sees `CGSize` correctly for another reason.

## Choices the task did not settle

1. **Rule or list.** I propose the derived rule with a small table in the configuration (`typeImports`). The
   alternative is a per-group `imports: [CoreGraphics]` key: simpler, covers the unprobed gap in that group, but
   nothing adds it for a future group. Suite 1 pins the first; with the second, suite 1 is rewritten and suite 2
   stands.
2. **The trigger is broader than the risk.** Any declaration naming CGFloat triggers it, so Charts' module also
   gains the line. Triggering only on a group's `typeCorrections` entries would change one file and be exact
   for today's library; it needs the corrections passed to the emitter and a clang-labelled interface in the
   fixture. I chose the simpler text rule.
3. **W09.0b as a separate check, SIL only.** It could instead be folded into W09.0, or go on to link each app
   (which would also catch F5 but needs per-app link flags). Its id and name are mine.
4. **`@_transparent` stays.** `@inlinable` hides the crash at `-Onone` only; I recommend against it as a fix.
5. **F5 needs a task.** It blocks W09b.7 and W09c.7 after 0151 is fixed, on this evidence.
6. **The fixture lexicon words** in `Tests/Fixtures/T0151/lexicon/` are placeholders, as in T0138.

## What I could not do or did not do

- The generator change is not in the workspace (by the brief). The prototype is a diff, not reviewed code.
- W09b.7 and W09c.7 (xcodebuild) were not run with the prototype; "past this point" is shown with `swiftc` only.
- F5 is described, not diagnosed to a rule.
- `python3 -I scripts/testlock.py verify` in the workspace: 32 problems, all "file is not locked" / "uncommitted
  new file" for the 16 new files, as expected.
- No unexplained failure occurred; nothing was written to `evidence/spurious/`. No command was refused.

## Files added (nothing existing was changed)

- `Tests/Fixtures/T0151/held/T0151_1_TypeImports.swift.txt`, `T0151_2_Library.swift.txt`
- `Tests/Fixtures/T0151/imports/` (`config.yaml`, `config-without-rule.yaml`, `selection.yaml`, four `.swiftinterface`)
- `Tests/Fixtures/T0151/lexicon/` (three files), `Tests/Fixtures/T0151/clients/` (`client.swift.txt`, `expected.txt`)
- `scripts/checks/W09.0b.sh`, `scripts/examples/w09-0b.sh`
- `evidence/W09/0151-tests-report.md`, `0151-prototype.diff`, `0151-red-run.txt`, `0151-w09.0b-runs.txt`,
  `0151-matrix.txt`, `0151-tests-before-lock.sha256`

## Disk

Deleted: the workspace's `.build`, the scratch copy's `.build`, the Mode C and link output, the matrix and probe
build output. Afterwards the workspace is 26 MB and the scratch directory 26 MB (the source copy with the
prototype and logs are kept there).

VERDICT: DONE
