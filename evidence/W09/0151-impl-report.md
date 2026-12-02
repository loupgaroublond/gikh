# Task 0151: implementation report

Implementer of task 0151 (D-0123), in the workspace `t0151-impl` at `5643b183`.

## Plan

1. Read D-0123, the tests report, the prototype diff and the locked tests.
2. Configuration: an optional `typeImports` table (`{type:, module:}`), a malformed item rejected at its line.
3. Generator: a generated module whose wrappers name a listed type gets a plain `import` of the module.
4. `bibliotek/config.yaml`: the row `{type: CGFloat, module: CoreGraphics}`.
5. Regenerate with `gikh bridge --generate`; expect two wrapper files with one more line each, the manifest identical; `--check`.
6. Build with warnings as errors, `swift test` (expected 1026 pass, 13 known red of T0146_*/T0155_*).
7. Checks W09.0b, W09.0, W07.2, W07, W08, W09b.7, W09c.7.
8. Docs.

## Progress

- Step 1, sources (done). The tests author's prototype applied cleanly; changes to it below.
  - `Sources/GikhCore/BibliotekConfig.swift`: new `public struct TypeImport {type, module}`; `BibliotekConfig`
    gains the stored property `typeImports` and a last initializer parameter `typeImports: [TypeImport] = []`.
  - `Sources/GikhCore/BibliotekConfigLoader.swift`, `BibliotekConfigLoader.load(_:)` only: `typeImports` is a
    known, optional top-level key; a new `case "typeImports":` in the switch (after `fallbackTasks`); the value is
    passed to the initializer at the function's end.
  - `Sources/GikhCore/BibliotekGenerating.swift`, `BibliotekEmitter.files(_:modules:wrapped:)`: five lines after
    the loop that collects `others` and before the loop that writes them; one new function after it,
    `BibliotekEmitter.names(_:in:)` (whole-token search). Nothing else in the file is touched or moved.
  - `bibliotek/config.yaml`: two lines before `fallbackTasks:`.
  - Against the prototype: doc comments; `names(_:in:)` compares slices in place instead of building an array
    at every position of every wrapper's text; the initializer assigns in declaration order.
  - `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`; `swift test --skip-build --filter T0151_1`: 7 of 7 pass.
- Step 2, regeneration (done). `.build/debug/gikh bridge --generate`: exit 0, 3m41s,
  `871 wrapped, 25 unwrapped (24 no-rename-needed, 1 variadic); 12 modules, 25 interfaces`. Changed files: exactly
  two, one added line `import CoreGraphics` each: the Foundation group's file (between `import Combine` and
  `import CoreServices`) and the Charts group's file (between the `@_exported` lines and `import Foundation`).
  `bibliotek/manifest.yaml` and `Sources/GikhCore/Generated/CompiledBibliotek.swift` unchanged.
  `gikh bridge --generate --check`: exit 0, `15 files identical`.
- Step 3, tests (done). After the regeneration: `swift build --build-tests -Xswiftc -warnings-as-errors`:
  `Build complete!`; `swift test --skip-build`: `Test run with 1039 tests in 147 suites failed ... with 41 issues`:
  1026 pass, 13 fail, all 13 in `T0146_1_AnchorRecord`, `T0146_2_AnchorsLink` and `T0155_1_ImplicitImportsCommand`
  (the other lane's, red by design). The 11 `T0151_*` tests pass. Names: `evidence/W09/0151-impl-tests.log`.
- Step 5, docs (done): `docs/bibliotek-generator.md` §2 (the table row), §3.2 (a pointer after the type
  probes), §4 (the key in the file listing; the `typeImports` note: what it does, why the row exists, why the
  trigger is the name, when to add a row; the validation paragraph), §7.4 (how the import joins the other modules).
- Step 4, checks (done). Lines: `evidence/W09/0151-impl-checks.log`.
  - `--only W09.0b`: PASS (all five apps; 4 passed, 0 failed).
  - `--only W09.0` (runs W09.0 and W09.0b): PASS both (5 passed, 0 failed). A first run showed
    `FAIL W09.0b — this check changed files in the working tree`: that was me editing this report and `docs/`
    while it ran; rerun with the tree left alone, clean.
  - `--only W07.2`: PASS. `--only W07`: 14 passed, 0 failed (W07.1 to W07.11). `--only W08`: 7 passed, 0 failed
    (W08.1 to W08.4; W08.4 is `gikh bridge --generate --check` under another locale, time zone and path).
  - No golden differs; no lock change is needed.
  - (Cut off by the usage limit at about 08:04Z during W08; resumed 11:21Z; the three runs had finished.)
  - `--only W09b.7` and `--only W09c.7`: FAIL, as expected, at link. In both `xcodebuild` logs the first and
    only error is `Undefined symbols for architecture arm64: "opaque type descriptor for <<opaque return type of
    (extension in SwiftUI):SwiftUI.View.tag<A where A1: Swift.Hashable>(_: A1, includeOptional: Swift.Bool) -> some>>"`,
    then `ld: symbol(s) not found`, `clang: error: linker command failed`, `** BUILD FAILED **` (task 0146). No
    compiler crash: both apps' Mode C compile. Before the error each log has two linker warnings (auto-linked
    framework `CoreAudioTypes` not found; `SwiftUICore.tbd` cannot be linked directly); they are not errors and
    not this task's.
- Final state: after the docs edits, `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`;
  `swift test --skip-build`: 1039 tests, 1026 pass, the same 13 fail (suites `T0146_1_AnchorRecord`,
  `T0146_2_AnchorsLink`, `T0155_1_ImplicitImportsCommand`). `python3 -I scripts/testlock.py verify`:
  `1162 locked file(s) verified`. `lexicon/canonical.yaml`: SHA-256 `8fd811ad…49c6e`, unchanged.

## Result

### What changed

| File | Where | What |
|---|---|---|
| `Sources/GikhCore/BibliotekConfig.swift` | new `struct TypeImport`; `BibliotekConfig.typeImports`; `BibliotekConfig.init` (new last parameter with default `[]`) | the table's value |
| `Sources/GikhCore/BibliotekConfigLoader.swift` | `BibliotekConfigLoader.load(_:)` only | optional top-level key; items validated (`unknownKey`, `missingKey`, `invalidValue … "not an identifier"`, at the item's line) |
| `Sources/GikhCore/BibliotekGenerating.swift` | `BibliotekEmitter.files(_:modules:wrapped:)` (5 lines between the two `others` loops); new `BibliotekEmitter.names(_:in:)` right after it | the import |
| `bibliotek/config.yaml` | before `fallbackTasks:` | `typeImports: - {type: CGFloat, module: CoreGraphics}` |
| the Foundation group's and the Charts group's generated files under `Sources/ביבליאָטעק/` | import block | `import CoreGraphics`, one line each, written by `gikh bridge --generate` |
| `docs/bibliotek-generator.md` | §2, §3.2, §4, §7.4 | the table, why, when to add a row |
| `evidence/W09/0151-impl-report.md`, `0151-impl-tests.log`, `0151-impl-checks.log` | new | evidence |

Not touched: anything under `Tests/`, `scripts/`, `Spikes/`; `lexicon/`; the manifest; the manifest's writer and
reader, `gikh implicit-imports`, the plugin (the other lane's area); `DECISIONS.md`, `PROGRESS.md`, the task file.

### Goldens

None differs (W07, W08, W09.0, W09.0b all pass). No lock change is asked for.

### Choices the decision did not settle

1. **How "names the type" is decided:** a whole-token search (neighbours are not `_` or XID_Continue scalars) in
   the text of each generated declaration of the group, comments and string literals of that text included. The
   tests pin only whole-token matching.
2. **A module already among the group's other imports is left as it is**, `@preconcurrency` included; the rule
   never adds a second line and never removes the attribute.
3. **`module` is written as given.** The interface imports are mapped to the first module of the group that owns
   them (SwiftUICore becomes SwiftUI); a `typeImports` module is not. The docs say it must be importable by that
   name. Mapping it too would be two more lines; not needed for CoreGraphics.
4. **No cross-checks on the table:** a repeated row, the same type with two modules (both are imported), and a
   module the SDK does not have are not rejected by the loader (the last fails when the library is built).
5. **`TypeImport` is a public type** and `BibliotekConfig.init` got a defaulted parameter, so existing callers
   compile unchanged.
6. **The manifest does not record the table** (the manifest must stay identical, by the brief).
7. **Docs:** in `docs/bibliotek-generator.md` (there is no `docs/bibliotek.md`).

### What I could not do

Nothing was refused and nothing failed unexplained (nothing in `evidence/spurious/`). One self-inflicted false
failure, explained above (editing the tree during a check run). The DECISIONS, PROGRESS and task-file updates are
the orchestrator's.

### Disk

Deleted: the workspace's `.build` and `.swiftpm` and the examples' `.build` directories. Scratch keeps only logs.

VERDICT: DONE
