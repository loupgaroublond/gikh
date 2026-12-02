# Tasks 0146 and 0155: implementation report

Workspace `.worktrees/t0146-impl` on `e92bc56a`. Nothing is committed; the changes are in the
working copy. Toolchain: Swift 6.4.2, Xcode 27.2.

## 1. What changed

| File | Change |
|---|---|
| `Sources/GikhCore/InterfaceReading.swift` | `ReadDeclaration.needsAnchor`, set by `Reader.needsAnchor(_:)` for functions (the detection, §2) |
| `Sources/GikhCore/BibliotekGenerating.swift` | `generate` fills `manifest.anchors`; `BibliotekEmitter.anchor(_:name:)` writes an anchor's lines |
| `Sources/GikhCore/BibliotekManifest.swift` | `BibliotekManifest.anchors`, public `BibliotekAnchor` |
| `Sources/GikhCore/BibliotekManifestText.swift` | writer (last section, only when non-empty) and loader of `anchors:` |
| `Sources/GikhCore/ImplicitImports.swift` (new) | `ImplicitImports.importedModules(modeB:keywords:)` and `.text(manifest:imports:ifImportable:)` |
| `Sources/gikh/BridgeCommand.swift` | `gikh implicit-imports <output.swift> [--if-importable] [--manifest <file>] [<file.gikh\|dir>...]`; written only on a change |
| `Sources/gikh/BuildCommands.swift` | `gikh compile` writes the same text for its inputs |
| `Sources/gikh/main.swift` | the usage line |
| `Plugins/GikhPlugin/GikhPlugin.swift` | SwiftPM: the command also gets the target's files (arguments and `inputFiles`). Xcode: always when the target has `.gikh` files, `--if-importable`, output `.GikhImplicitImports.swift`. `xcodeDependsOnBibliotek` removed (it could never be true) |
| `bibliotek/manifest.yaml`, `Sources/GikhCore/Generated/CompiledBibliotek.swift` | regenerated (§3) |
| `docs/bibliotek-generator.md` | §9.1 (`anchors:`), §16.1 item 3 (amendment), new §16.1a (the problem, the rule, the record, the command, the limit for plain Swift users), §18 item 24 |
| `docs/b-to-c.md` | §8.2 (`gikh compile`), new §9.1b (the plugin's command under SwiftPM and Xcode) |
| `docs/tooling.md` | the command table |
| `evidence/W09/0146-0155-impl-{report.md,tests.log,checks.log}` | this report and its logs |

The prototype diff was used as a sketch for the command, the plugin and `gikh compile`; its
line-based search for imports was replaced (choice 3).

## 2. The detection rule, as implemented

`Reader.needsAnchor(_ function: FunctionDeclSyntax)` in `InterfaceReading.swift`, on the syntax
tree of the interface (no text search). A function is affected when:

1. one of its attributes is `@_alwaysEmitIntoClient`, or `@export` whose argument is exactly the
   token `implementation`;
2. a token of its result type is the keyword `some`;
3. it has a body in the interface, and a token of that body is `#available` or `#unavailable`
   (anywhere in the body, nested closures included).

Only functions: initializers, properties and subscripts are never marked (a property of this kind
cannot be used even in English, per the diagnosis). A row is written only for a wrapped outcome
(`entry != nil`, kind `func`), in the order of `entries`.

Cross-check against `nm`: the locked test
`T0146_2.theLibrarysObjectsDefineSDKDescriptorsExactlyForTheRecordedOriginals` passes: the
library's objects define exactly two opaque type descriptors of SDK declarations, and the rule
records exactly two rows, `SwiftUI.View.tag(_:includeOptional:)` and
`SwiftUI.View.task(name:priority:file:line:_:)`. So on this SDK and selection the rule has no
false positive and no miss. The fixture's record test (never green before) passes: the generator's
manifest for Kit equals `expected/kit-manifest.yaml` byte for byte.

Known limits of the rule (also in docs §16.1a): an availability condition that does not change
the result's type gives a harmless extra anchor, which the `nm` test would then report as a count
mismatch; a condition hidden in a called inlinable helper is missed, which the `nm` test also
reports.

## 3. The regeneration

`.build/debug/gikh bridge --generate` (3 min 36 s): `871 wrapped, 25 unwrapped (24
no-rename-needed, 1 variadic); 12 modules, 25 interfaces`. Changed files, two:

- `bibliotek/manifest.yaml`: +3 lines at the end (`anchors:` and the two rows);
- `Sources/GikhCore/Generated/CompiledBibliotek.swift`: the same 3 lines inside the embedded text.

The two rows equal `Tests/Fixtures/T0146/expected/real-manifest-anchors.yaml`. No wrapper source
under `Sources/ביבליאָטעק/` changed. After a rebuild, `gikh bridge --generate --check`:
`15 files identical`, exit 0.

## 4. Tests

`swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete`.
`swift test --skip-build`: `Test run with 1028 tests in 145 suites passed`, exit 0, no failure.
The 23 tests of `T0146_1`, `T0146_2`, `T0155_1` all pass (13 were red at the head).
`python3 -I scripts/testlock.py verify`: `1145 locked file(s) verified`.
`lexicon/canonical.yaml`: SHA-256 `8fd811ad…49c6e`, unchanged.

## 5. Checks

All PASS/FAIL lines are in `evidence/W09/0146-0155-impl-checks.log` (34 PASS lines: 31 checks and 3 lock lines; 0 FAIL).

- **W09.1** (`scripts/check.sh --only W09.1`): PASS, all parts (SwiftPM and Xcode, Debug and
  Release).
- **W04**: W04.0 to W04.12 PASS (13 checks). **W04.4b was not run**: it launches an app, which this
  job may not do. To leave it out, the W04, W07 and W08 checks were run by their scripts directly
  (`bash scripts/checks/<id>.sh` with the environment `check.sh` sets), not through
  `check.sh --only W04`, which would have started it.
- **W07.2**: PASS. **W07.1 and W07.3 to W07.11**: PASS (W07.5 included).
- **W08.1 to W08.4**: PASS (W08.4 is `gikh bridge --generate --check` under other locales and
  paths: byte-identical).
- **Goldens: none differs.** No W07 or W08 golden changed because of `anchors:`; no lock change
  is needed.
- **W09d.7** (the Yiddish swiftdata app): PASS. It links now.
- **W09e.7** (the viewer): PASS. It gets past the implicit-imports errors and builds.

## 6. Choices the decision did not settle

1. **Several declarations under one (namespace, signature).** Each affected declaration gets its
   own row (two rows may then share `namespace` and `english`); the same declaration read from two
   interfaces gets one row. Not exercised by today's data.
2. **A `"` or `\` in a declaration line.** The writer escapes both with a backslash in
   `declaration` items only (the loader, which is Yams, reads them back), instead of failing. No
   line has either today, so no byte of today's output depends on it. I did not add a
   `BibliotekError` case: the locked `W07Support.fp` switches over the cases exhaustively.
3. **How the imports of a `.gikh` file are found.** From `ModeBParser.parse` (names with the role
   `module`), not by a search for lines; a comment or a string that looks like an import is not
   one. A file that cannot be lexed contributes no import and no error from this command: the
   file's own conversion command reports it.
4. **Top-level and static originals.** An anchor of a top-level function is a top-level function
   that calls `M::f(…)`; of a static member, a static function that calls `Self.f(…)`. Not
   exercised today.
5. **`--manifest` given twice, or without a value:** exit 64. A manifest that cannot be read or
   parsed: exit 1 with the loader's message.
6. **`xcodeDependsOnBibliotek` deleted** from the plugin rather than left unused.
7. **Section number in the docs:** the new text is §16.1a of `docs/bibliotek-generator.md` (next
   to §16.1 item 3, which it extends), and §9.1b of `docs/b-to-c.md`.
8. **`--if-importable` and the anchors.** Only the `@_exported import` is conditional, as the
   expected file pins. The anchors' `import _גיך_ו_י` is unconditional: it appears only when a
   file of the target imports that group, and then the target links the library anyway.

## 7. Notes

- `jj st` and `jj diff` (read-only commands) were run twice in the workspace to list the changed
  files; they snapshot the working copy. No commit, bookmark, push or rewrite was made.
- No command was refused by the permission system. No spurious failure occurred.
- The job was cut off by the usage limit while the checks ran; they had finished on their own
  (the last at 08:10Z) and nothing had to be rerun.
- Not done: W04.4b (GUI). Nothing else is open.
- Cleaned: the workspace's `.build`, `.swiftpm`, `Examples/swiftdata/.build` and
  `Examples/viewer/.build` are deleted; scratch holds only logs.

VERDICT: DONE
