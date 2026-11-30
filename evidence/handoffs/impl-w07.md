# Handoff: impl-w07 (the ביבליאָטעק generator and library)

Author: impl-w07 (claude-opus-5-5), 2026-11-30. I wrote W07's generator, its CLI and dictionary-5 B→C rules, then
the review fixes 0105 (D-0057/D-0058) and 0108 (D-0061/D-0062). Read first: `docs/bibliotek-generator.md`
(the spec; §18 lists 21 points the implementation settled), then the reports in `evidence/W07/`:
`implementation-report.md` (W07; its §5 counts are wrong, see its §12 correction), `0105-implementation-report.md`,
`0108-implementation-report.md`, the reviews `review.md`, `review-2.md`, `review-3.md`. Decisions: D-0033, D-0044,
D-0055–D-0062, D-0065 in `DECISIONS.md`.

## 1. Architecture in one page

Inputs: `bibliotek/config.yaml` (12 groups, 24 interface items, fallback task ids), `bibliotek/selection.yaml`
(849 symbols, some with `senses`), `bibliotek/macros-and-selectors.yaml` (dictionary 5), `lexicon/*.yaml`,
`bibliotek/interfaces/ArgumentParser.swiftinterface` (committed), and the SDK
(`xcrun --sdk macosx --show-sdk-path`; never plain `--show-sdk-path`, it gives the CLT SDK).

Pipeline (all in `Sources/GikhCore/`, pure functions; the CLI does I/O):
1. `BibliotekYAML.swift`, `BibliotekConfigLoader.swift`, `MacroSelectorLoader.swift`: loaders, errors are
   `BibliotekError` (its cases are switched over exhaustively by locked test support: never add a case;
   reuse `invalidValue`/`notAWrapperForm`).
2. `InterfaceReading.swift`: swift-syntax reader. One `Reader` per interface: evaluates `#if` (rules in BG
   §18.1), tolerates parse diagnostics inside members (`unsupported-feature`), a prepass for declared types and
   hidden (underscored/internal) protocols and their conformers, then emits `ReadDeclaration`s that carry
   *everything the emitter needs as text* (fragments copied by `InterfaceReading.fragment`: tokens joined with
   one space where trivia was). Skip reasons, attribute copy/drop lists (`copiedAttributes`,
   `droppedAttributes`), modifier handling, `originalIsDisfavored`, `reachableWithoutALabel`, `shapeKey` (for
   cross-interface de-duplication: module qualification and ownership words removed), language mode from the
   flags line.
3. `BibliotekGenerating.swift`: `BibliotekTranslator` (NameConverter algorithm with a recording, sense-filtered
   lookup; also the "another keyword's word" guard → reason `keyword-word`), outcomes per selected symbol
   (BG §7.1), collisions via `NameMap`, fallback-task check, manifest, then `BibliotekEmitter` (one block per
   overload, one extension per member, the §7.3 forms; `@_disfavoredOverload` per D-0061; class-static receiver
   `M.T.` per D-0058; imports per group, a module of another group imported as that group's first module,
   SwiftUICore never imported).
4. `BibliotekManifestText.swift`: the manifest's exact text and loader; `compiledSource` for
   `Generated/CompiledBibliotek.swift` (manifest + dictionary 5 as raw strings).
5. `BibliotekForms.swift`: W07.1 form check and W07.3 derivation (must accept wrappers with and without the
   attribute — locked hand-written test sources have none; refuses a repeated declaration).
6. `CompiledBibliotekData.swift`: `CompiledBibliotek.manifest/macrosAndSelectors/fallbacks/modeCDictionaries`
   used by the CLI. `FallbackTable.builtIn` stays EMPTY (a locked W04 test asserts it);
   `FallbackTable.mergedWithBibliotek` merges the compiled requirement fallbacks in front of a project file.
7. `ModeCDictionary5.swift`: B→C's macro/selector/`arguments: english` rewrites as `fallback` map entries.
8. `Sources/gikh/BridgeCommand.swift`: `gikh bridge --generate [--check] | --missing-words | --forms |
   --verify-dictionary | --lexicon-check | --coverage | --diff | --package-interface`, plus
   `gikh implicit-imports <file>` (run by `Plugins/GikhPlugin` for targets depending on the `ביבליאָטעק` product).

Outputs: `Sources/ביבליאָטעק/<target>/<target>.swift` ×12 + umbrella, `bibliotek/manifest.yaml`,
`Sources/GikhCore/Generated/CompiledBibliotek.swift`. `Package.swift`'s wrapper targets are HAND-KEPT: when a
group's language mode or the module list changes, edit them to match the manifest (10 targets carry
`.swiftLanguageMode(.v5)`).

## 2. Traps and dead ends (all found the hard way)

- **The Clang synthesis of Foundation includes the Swift overlay**: without the shape-key de-duplication every
  overlay member is wrapped twice ("ambiguous use"). The key must ignore `__shared`/`__owned`/`borrowing`/
  `consuming` (F3: six `URL`/`Data`/`String` inits were doubled).
- **Interfaces have `#if compiler(>=5.3) && $Feature … #else`** duplicates; `$Embedded` must be false.
- **`import SwiftUICore` is refused** (`-public-module-name SwiftUI`); also from other groups' files.
- **Class statics through `Self.` crash swift-frontend 6.4.2** when called (`@_transparent` + dynamic Self).
  Write `Module.Type.member` (D-0058). The crash only shows when a wrapper is CALLED: no build of the library
  shows it. Check W07.8 calls them.
- **Overload ranking.** A label-free initializer wrapper ties with its original (`Text("a")` ambiguous, F2).
  D-0057 "every wrapper disfavored" fixed that but broke Yiddish ranking and, with "never wrap a disfavored
  original", removed 84 overloads (19 app errors). Current rule D-0061 (the mirror): disfavored exactly when the
  original is, or when the wrapper is reachable without a Yiddish label (init/subscript, labelled params all
  defaulted / `wrappedValue` / LAST param a function type). Disfavored AND reachable → not wrapped. There is
  only one level of "disfavored"; do not try to stack.
- **Language mode.** Built in Swift 6, a wrapper parameter `@MainActor () -> Void` demands Sendable where the
  mode-5 original does not (G1). Mode = lowest stated in the group's interfaces; Clang syntheses state none.
- **Mutability.** `_modify`, `yielding mutate`, `unsafeMutableAddress` all mean settable (F4).
- **`ForEach(0..<n)`-style initializers** need a literal range: forwarding a parameter fails ("non-constant
  range"); skipped by group+type rule (F9 wants the `@_semantics` attribute instead).
- **Keyword parameter names** (`as: P.Type`) need backticks as internal names (`Reader.reservedWords`).
- **Protocol member aliases** (`FileDocument.ReadConfiguration`, `ViewModifier.Content`) must be read from the
  protocol body and wrapped as `typealias Y = Self.E` (D-0057 item 4).
- **Derivation order** (`--verify-dictionary`): modules in config order, then entries sorted by
  namespace+signature, because one namespace's wrappers sit in several files. Repeat detection must include the
  extension's `where` clause (`removeLast()` exists under two constraints).
- **Measuring app errors**: never use `swift build` (stops at the first failing file). Use the per-file
  type-check `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105-impl/apps/tcpf.sh` (reviewer's method; it points at
  the t0105 workspace's `.build/out/Products/Debug`). My W07 report's first counts were wrong because of this.
- **The checks rewrite locked `Package.resolved`** files when the root package's dependencies change (D-0055),
  and the W01/W04 scripts leave `Spikes/*/.build`: delete them after a run. Never build inside `Spikes/`/`Tests/`.
- **Two builds at once** on this machine gave spurious warnings-as-errors: run checks one at a time.
- **`--lexicon <dir>` drops dictionaries 2 and 5** in A↔B (they belong to the compiled lexicon; W06 fixtures).

## 3. Regenerate and verify after a selection or lexicon change

From the repository root (or the workspace), foreground, `NO_COLOR=1`:
1. If the lexicon changed: `gikh lexicon --compiled-lexicon lexicon` (W06.6 checks it); build `swift build --product gikh`.
2. `G=$(swift build --show-bin-path)/gikh; $G bridge --missing-words` (what still lacks words) then
   `$G bridge --generate` (~2 min; prints wrapped/unwrapped by reason). Fix `selectedSymbolNotFound`,
   `senseForUnusedWord`, `unknownSense`; a `collision` is the user's decision (lexicon), never silence it.
3. If a group's mode or modules changed: edit `Package.swift` to match `bibliotek/manifest.yaml`.
4. `swift build --build-tests -Xswiftc -warnings-as-errors`; `swift test -Xswiftc -warnings-as-errors`.
5. `$G bridge --generate --check` twice (identical); `$G bridge --verify-dictionary`, `--lexicon-check`, `--coverage`.
6. Checks, one at a time: `GIKH_ROOT=$PWD bash scripts/checks/W07.{1..8}.sh`, W07.8 also with
   `GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`; W07.5 with that variable shows SYMBOLS.md
   false alarms (apps' own types) — known.
7. Apps: `bash /Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105-impl/apps/run.sh` (copies `gikh` first: `cp
   <bin>/gikh` into that dir), then `python3 ctxa.py <app> > all.tsv` per app and `classify.py` there for causes.
   Baseline: 42/42 byte-exact, 134 per-file Mode C errors (0108 report §5).
8. `python3 -I scripts/testlock.py verify --tree-only`; `find Tests scripts Spikes -name .build -o -name .swiftpm`.

## 4. What I suspect is weak

- Text-based helpers in the reader: `normalize`, `isFunctionType`, `@available` parsing by argument text, the
  "Builder"/upper-case custom-attribute drop rules (§18.16). A new SDK printing differently fails loudly in
  W07.8 step 4 or the build, but some could fail silently (an attribute dropped that mattered).
- Settability for a stored `var` in a class/struct is assumed when no accessor block is printed.
- `_read`/`read` getters are still `unsupported-feature`.
- Hidden-protocol projection only follows conformances in the same interface.
- The selection was mechanically extracted once (`tmp/w07-impl/sel/`, `-dump-ast`); W08 `gikh scan` must replace
  it and carry `senses` over. Families of overloads are incomplete (0110).
- CGPoint/CGSize members are `Double` in the Clang synthesis (F5, 0106).
- `gikh verify` still uses W05's dictionaries (no dictionary 5); fine because C→B restores `fallback` entries.
- Generation reads every interface with debug swift-syntax and re-runs `swift-synthesize-interface` each time.

## 5. Open tasks

- **0104** (`gikh compile` and ביבליאָטעק): decide how `compile` finds the built wrapper modules (option or a
  search next to the tool), then add `-I`/`-L` and the implicit-import file (`gikh implicit-imports`); W01.5/W04.7
  hello programs must keep working. B→C does not yet apply `override`, `enum-case-pattern`, `variadic` contexts
  (`manifest.fallbackContexts`; tasks 0093–0095); 15 app errors are `print`.
- **0106**: F5 (copy `CGFloat` types: probably map the Clang synthesis's `Swift.Double` field types of
  CoreFoundation geometry back, or read the Swift overlay's declaration in preference), F6 (`BibliotekForms`
  should compare the call's arguments with the wrapper's parameters), F7 (refuse Latin letters in
  `--lexicon-check`), F9 (key the constant-range skip on `@_semantics("swiftui.requires_constant_range")` —
  careful: the TableRow overloads had no such attribute but still failed, keep the type rule or verify), F10
  (doc: arm64e SDK interfaces, `-target arm64-apple-macos…` in `BridgeCommand.swift`), W07.8 step 4 for computed
  properties (a locked-script change).
- **0107** (disfavored originals without a Yiddish form): after D-0061 only the label-free-reachable ones remain
  (labelled forms of `Button(t) { }`, `Section(t) { }` …); the apps do not hit it now. Options in the task.
- **0110** (sibling overloads, D-0065): `outcome()` wraps by full signature; a call omitting defaulted labels
  can reach a sibling that is not selected and silently resolve to another wrapper. Needs: for each wrapped base
  name on a type, find every overload a defaulted-label-free call could reach (same base name, same namespace,
  the call's labels a subsequence of the overload's with the rest defaulted) and either wrap it (add to
  selection automatically?) or refuse with the list. The reader has all parameters with defaults
  (`ReadParameter.defaultValue`), so this is a pass over `prepared.declarations` grouped by namespace+base name.

HANDOFF: COMPLETE
