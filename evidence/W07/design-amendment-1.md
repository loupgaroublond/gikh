# W07 design amendment 1: sense choices, missing groups, underscored protocols, source-map entries

Designer: design-w07 (claude-opus-5-5), 2026-11-29, workspace `.worktrees/w07-amend`.
Inputs: task 0076; `evidence/W06/design-report.md` §2.8, §3, §6 item 1, §7 item 3 (and the
prototype's `RefAToB.convert(_:lexicon:senses:)`); `evidence/W08/design-report.md` §6 items 5–6,
§7, Q4; `evidence/W05/design-report.md` §5 item 6; D-0040, D-0041, D-0043; the current lexicon
(`set`, `open`, `reading` with two senses each; module-name words added by task 0077). I read the
held W07 tests in `.worktrees/w07-tests` without changing them, to list exactly what they need.
Experiments ran under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07/` (`exp/a1`–`a3`, `pile/`,
`synth/`, `testfix2/`); command-line builds only, no GUI app launched.

`NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: clean after every skeleton
edit (25.4 s, then 1.4 s, "Build complete!", no warning). I did not run the test suite: no test
code changed, and the skeleton changes only add API (default arguments keep every existing call
site compiling, including W08's `Scan.swift`).

---

## 1. What changed, file by file

### `docs/bibliotek-generator.md` (BG)

| Section | Change |
|---|---|
| header | experiments of this amendment are cited **E-A***n* |
| §4 | the complete `bibliotek/config.yaml` for SDK 27.2: groups **`ObjectiveC`** and **`Symbols`** added; `Foundation` re-exports `ObjectiveC`; `SwiftUI` re-exports `Symbols`; `CoreGraphics` re-exports `Foundation`; every interface item listed (25), including the Clang parts of `ObjectiveC`, `CoreFoundation`, `CoreGraphics`, `UniformTypeIdentifiers`, `Symbols`; six `fallbackTasks` with `NNNN` placeholders for the orchestrator. Notes: what `ObjectiveC` and `Symbols` hold; **`CGPoint`, `CGSize`, `CGRect` are in CoreFoundation's Clang part and `CGFloat` in its Swift part, so their namespaces are `Foundation.CGPoint` etc.**; the twelve wrapper module names as they now convert |
| §5 | the example selection has a `senses` item; members of an internal or underscored protocol are selected on the conforming type; validation: `namespace` and `english` required, `senses` optional, anything else `unknownKey` |
| §5.1 (new) | **choosing a word's sense**: format, validation, how the generator applies it, its errors, no choice = unwrapped `ambiguous-words`, the manifest does not record the choice, W08 consequence |
| §6.1 | **members of a non-public or underscored protocol** are counted once per conforming type of the same interface, in that type's namespace |
| §7.1 step 2 | translation uses the item's sense choices as the lookup filter |
| §7.2 | modifiers `consuming`/`borrowing` (`__consuming` written `consuming`) copied; **parameter attributes** before the first name (`@_inheritActorContext`) copied |
| §7.3 | *params* grammar includes parameter attributes |
| §8.2 | `compiledModuleName(ofTarget:)` gives W04's `ModuleName.compiled` result for every Gikh name |
| §12.4 (new) | **source-map entries**: every English rewrite of dictionary 5 is one entry of the existing kind `fallback` per rewritten word token |
| §14 | `--missing-words` prints an ambiguous word's sense tags |
| §15.1 | senses are used only where a selection item chooses them |
| §16.1 item 3 | **implicit stdlib import, replaced**: no Mode C change; one extra generated file `_GikhImplicitImports.swift` with `@_exported import <Swift group's wrapper>` per target |
| §16.1 items 5–6 | dictionary-5 source-map entries; **W04's built-in fallback table = `manifest.requirementFallbacks`** |

### `docs/w07-test-plan.md` (TP)

§1.3 (fixture lexicon), §1.5 (selection), new §1.12 (`pile/`), §2, §3.1, §4.2, §6.1, §7.1, §8.1;
the exact list for the test writer is §5 below.

### Skeleton (`Sources/GikhCore/`)

| File | Change |
|---|---|
| `BibliotekConfig.swift` | `SelectedSymbol.senses: [String: String]`; `init(namespace:english:location:senses: = [:])`; `BibliotekSelection.load` doc: keys `namespace`, `english`, optional `senses` |
| `BibliotekError.swift` | new cases `unknownSense(SourceLocation, word:sense:)` and `senseForUnusedWord(SourceLocation, word:)` |
| `BibliotekGenerator.swift` | `BibliotekMissingWord.senses: [String]` (`init(…, senses: = [])`); `compiledModuleName` doc ties it to `ModuleName.compiled` |
| `BibliotekManifest.swift` | `requirementFallbacks: [FallbackEntry]` (W04's type) |

No existing source file outside these was edited. The manifest **format** is unchanged.

---

## 2. Experiments

| # | What | Setup | Result |
|---|---|---|---|
| E-A1 | `Array.filter` (`_ArrayProtocol`) | Swift interface: `internal protocol _ArrayProtocol` (`@usableFromInline`), `extension Swift::_ArrayProtocol { @_alwaysEmitIntoClient public consuming func filter<E>(…) throws(E) -> [Self.Element] }`, conformances `extension Swift::Array : Swift::_ArrayProtocol` (also `ArraySlice`, `ContiguousArray`). Wrapper (`exp/a1`): `extension Swift::Array { @_transparent public consuming func פילטרירן<E>(_ isIncluded: (Self.Element) throws(E) -> Swift::Bool) throws(E) -> [Self.Element] where E : Swift::Error { try self.filter(isIncluded) } }` **and** a `Sequence` wrapper with the same Yiddish name | builds with `-warnings-as-errors`; `[1, 2, 3].פילטרירן { $0 > 1 }` → `[2, 3]`, `Set([5]).פילטרירן`, `(1...4).פילטרירן`, `[String]` too; **no ambiguity**. SIL (`-emit-sil`): the Array call reaches `_ArrayProtocol.filter`, the others `Sequence.filter`; no wrapper symbol referenced. The interface's `Self.Element`, copied verbatim, works inside `extension Swift::Array` |
| E-A2 | Implicit stdlib import | module `_סוויפט` with `typealias ״שטריקל = Swift::String` and an extension member; client of two files: `main.swift` (with a `#sourceLocation` line, no import) and `imports.swift` | `@_exported import _סוויפט` in `imports.swift`: builds and runs, in Swift 6 mode and with `-enable-upcoming-feature MemberImportVisibility`. Plain `import`: "cannot find type '״שטריקל' in scope" (both modes). Same line as the directive: "extra tokens at the end of #sourceLocation directive". Import appended at the end of the file, or prefixed to line 2 with `;`: both compile (rejected for the source map, BG §16.1) |
| E-A3 | The three sense-chosen symbols | `exp/a3`: `typealias ״מענגע<Element> = Swift::Set<Element> where Element : Swift::Hashable`; both overloads of `Binding.init(get:set:)` with the interface's `@preconcurrency`, `@_inheritActorContext` (before the label), `@escaping @isolated(any) @Sendable` copied: `init(@_inheritActorContext קריגן get: …, @_inheritActorContext שטעלן set: …)`; `NSMutableAttributedString.setAttributedString(_:)` → `שטעלן־אטריבוטירט־שטריקל(_:)` | builds and runs (`2 7 8 שלום`) |
| E-A4 | `pile/` fixture | real module `Pile` with `@usableFromInline protocol _PileProtocol`, an `@_alwaysEmitIntoClient public` member in its extension, conformers `Stack` (in its declaration) and `Queue` (in an extension); interface by `swiftc -emit-module-interface`; TP §1.12's expected wrapper and umbrella compiled against it; client through `import ביבליאטעק` only | builds, prints `Optional(2) Optional(3)`; `nm -u` finds no wrapper symbol; every file parses with swift-syntax 604 (0 diagnostics). Without `@usableFromInline`/`@_alwaysEmitIntoClient` the interface printer drops the protocol and the member entirely (so only that shape, the stdlib's, needs the rule) |
| E-A5 | Config paths | `find` for each `sdk:` path; `swift-synthesize-interface … -print-fully-qualified-types` for each `clang: true` module | all 18 Swift interfaces exist; Clang parts of `ObjectiveC` (2 011 lines), `CoreFoundation` (8 885), `Symbols` (1 427), `UniformTypeIdentifiers` (2 920), `CoreGraphics` (6 009) synthesize and parse with 0 diagnostics. `CGPoint` (line 1 776), `CGSize`, `CGRect` are in CoreFoundation's Clang part; `CGFloat` in CoreFoundation's Swift part; `NSObject` and its `init()` in ObjectiveC's Clang part; `ObjCBool` in ObjectiveC's Swift part; `SymbolEffect.bounce` in Symbols' Swift part (`extension Symbols::SymbolEffect where Self == Symbols::BounceSymbolEffect`) |
| E-A6 | Fixtures | amended fixture lexicon through `gikh lexicon --check`; every YAML through Ruby's YAML; every Swift/interface file through swift-syntax 604; source-map columns of TP §8.1 computed from the two fixture files | "33 entries, 0 candidates, no conflicts"; all parse; no `\u` + four hex digits anywhere |

---

## 3. Decisions (for `DECISIONS.md`)

1. **A sense is chosen per selection item, by sense tag: `senses: {set: collection}`** (BG §5.1).
   Alternatives: by Yiddish word (`{set: מענגע}`, what W06's prototype used) — breaks when the user
   respells the word; a global choice per word in the config — the point of senses is that
   different symbols need different ones (`Set` vs `Binding.init(get:set:)`); dictionary-2
   overrides written by hand — not generated, not derivable. The sense tag is the lexicon's own
   identifier for a sense.
2. **Applied as the lookup filter of that symbol's conversion only**, to the base name and every
   label (BG §5.1). One sense per word per symbol. Alternative: per position — no symbol needs it.
3. **A wrong or idle choice fails generation** (`unknownSense`, `senseForUnusedWord`), checked in
   key order by Unicode scalars, usage before existence. Alternative: warn and ignore. Reason: a
   choice that does nothing hides a typo or a lexicon change.
4. **No choice for an ambiguous word: unchanged** (unwrapped, `ambiguous-words`, class
   `untranslated`); `--missing-words` now lists the senses to choose from.
5. **The manifest does not record choices** (format unchanged). The Yiddish result is in the
   entry, which is all B→C and A↔B read; the choice is in `selection.yaml`, an input of the
   deterministic run. Alternative: a `senses` key on entries — redundant, and it would change the
   format the held tests check byte for byte.
6. **Groups `ObjectiveC` and `Symbols`** added; Foundation re-exports ObjectiveC, SwiftUI
   re-exports Symbols (BG §4). Alternative: fold them into Foundation and SwiftUI groups — but
   their modules are imported by name elsewhere (`import ObjectiveC` is legal Mode A), and the
   module-name words exist.
7. **CG geometry types live in the Foundation group** because the SDK declares them in
   CoreFoundation; namespaces follow the declaring module (BG §6.2, unchanged rule). The
   CoreGraphics group stays for `CGContext` and the rest.
8. **Members of internal/underscored protocols are projected onto each conforming type of the
   same interface** (BG §6.1) and selected there (`Swift.Array filter(_:)`). Alternative: a
   fallback class — E-A1 shows the projection compiles, resolves to the original and does not
   collide with `Sequence`'s wrapper. Conformances in other interfaces are not followed (none
   needed).
9. **`consuming`/`borrowing` method modifiers and parameter attributes are copied** (BG §7.2).
   Found while checking E-A1 and E-A3; without them those wrappers would not match the original.
10. **Dictionary-5 rewrites get source-map entries of the existing kind `fallback`**, one per
    rewritten word token (BG §12.4). Alternative: new kinds `macro`, `selector` — would change
    W04's `SourceMapEntryKind` and W05's C→B list for no gain: C→B already restores every
    `fallback` entry. Counting by class (W09x.10) can use dictionary 5 to tell them apart.
11. **The implicit stdlib import is a separate generated file with `@_exported import`**, not a
    line in Mode C (BG §16.1 item 3). Alternatives (all measured in E-A2): on the directive line
    (does not compile); before the directive (breaks "Mode B line L is Mode C line L+1"); at the
    end of the file or before line 2's first token (compile, but add tokens with no Mode B origin:
    source-map invariant 2 fails and C→B would copy them into Mode B). The file name is reserved.
    Accepted side effect: the target re-exports the stdlib wrapper.
12. **W04's built-in fallback table is computed from the manifest** (`requirementFallbacks`),
    for non-initializer requirements; initializer requirements are matched from
    `fallbackContexts` (W04's table is keyed by member base name). Alternative: a second
    generated file — one more output to keep in step.

---

## 4. Questions for the user (each with the answer in use)

- **QA1. Is a sense chosen per wrapped symbol (in `bibliotek/selection.yaml`) acceptable**, next
  to the per-project choice in `לעקסיקאן.yaml` (D-0041 item 4)? Tentative: yes; the three symbols
  of task 0076 get `senses` items: `Swift Set {set: collection}`, `SwiftUI.Binding
  init(get:set:) {set: assign}`, `Foundation.NSMutableAttributedString setAttributedString(_:)
  {set: assign}`; symbols with `open` or `reading` get theirs when the selection is written.
- **QA2. `ObjectiveC` and `Symbols` as their own Yiddish modules** (״אָביעקטיוו־צע,
  ״סימבאָלן)? Tentative: yes.
- **QA3. `CGPoint` under `Foundation`** (where the SDK puts it) rather than `CoreGraphics` (where
  a reader expects it)? Tentative: follow the SDK.
- **QA4. The implicit stdlib import re-exports the Yiddish stdlib names from every Gikh module**
  to its importers. Tentative: acceptable.

---

## 5. Test-plan changes for the test writer (held tests in `.worktrees/w07-tests`)

### 5.1 Fixtures that change (`Tests/Fixtures/W07/`)

1. **`lexicon/suggested.yaml`**: the line `  - {yiddish: אפשטעל, english: reset, note: placeholder}`
   becomes two lines, `  - {yiddish: אפשטעל, english: reset, sense: restore, note: placeholder}` and
   `  - {yiddish: נייסטארט, english: reset, sense: restart, note: placeholder}`; after the `sort`
   line, four lines are added: `pile` הויפן, `stack` שטאפל, `queue` שלאנג, `top` שפיץ (exact text
   in TP §1.3). 33 entries in all.
2. **`selection.yaml`** line 11 becomes
   `  - {namespace: Kit.Box, english: "reset(to:)", senses: {reset: restore}}` (TP §1.5).
3. **Unchanged**: `Kit.swiftinterface`, `Kit-v2.swiftinterface`, `config.yaml`,
   `expected/״קיט/״קיט.swift`, `expected/ביבליאטעק/ביבליאטעק.swift`, `expected/manifest.yaml`
   (the choice reproduces them byte for byte), `forms-bad.swift`, `macros-and-selectors.yaml`,
   `w07-6.gikh`, `w07-6.expected`, `lexicon/canonical.yaml`, `lexicon/candidates.yaml`.
4. **New directory `pile/`**: `Pile.swiftinterface`, `config.yaml`, `selection.yaml`,
   `expected/״הויפן/״הויפן.swift`, `expected/ביבליאטעק/ביבליאטעק.swift`,
   `expected/manifest.yaml`, contents in TP §1.12.

### 5.2 Existing tests that change or must be checked

- `W07_0_Loaders.theFixtureSelectionLoadsInFileOrder`: still passes if `fp` ignores `senses`;
  if `fp` compares whole values, the expected symbol for line 11 needs `senses: ["reset":
  "restore"]`. Add the assertion that line 11 has that `senses` and the others `[:]`.
- `W07_0_Loaders.selectionErrorsAreThrownWithTheirLocations`: the "extra key" case still holds;
  the rule it stands for is now "an item has `namespace`, `english` and optionally `senses`". Any
  assertion that a `senses` key is rejected must be removed.
- Every test that loads the fixture lexicon and expects **no ambiguity** (the standard run,
  `missingWords` == only `frobnicate`, `W07_4`'s `slot` and `value` variants, `W07_5`'s coverage
  counts) keeps its expectations **only with the amended selection**: a test that builds its own
  selection without line 11's `senses` now sees `reset(to:)` unwrapped. The `value` variant edits
  the `value` entry; it does not touch `reset`, so it is unchanged.
- `W07_4_Words` lexicon-check test over the manifest and dictionary 5: unchanged (the new words are
  in the lexicon).

### 5.3 New tests

- `W07_0_Loaders`: the `senses` parsing and the three `senses` errors (TP §2).
- `W07_1_Reader` / `W07_1_Generate` / `W07_3_Derivation`: the `pile/` reader list, generation
  and derivation (TP §3.1).
- `W07_4_Senses` (new suite, selected by `\.W07_4_`): the six sense cases (TP §6.1).
- `W07_5_Coverage`: `requirementFallbacks` for the standard and the `pile/` runs (TP §7.1).
- `W07_6_MacrosAndSelectors` (the second batch, with W04's B→C): the seven `module`/`fallback`
  source-map entries and the C→B round trip (TP §8.1).

### 5.4 Check-script consequences

- **`W07.2.sh`** gains step 4 (TP §4.2): a plugin package `Spikes/bibliotek-implicit/` (new, a
  reviewed addition under the `Spikes/` lock) proving the implicit import. It needs **W04's plugin
  and `gikh compile` change** (BG §16.1 item 3): write `_GikhImplicitImports.swift`, reject a
  `.gikh` file of that name. Without it the step fails.
- **`W07.4.sh`, `W07.5.sh`**: unchanged commands; `--missing-words` and `--coverage` output now
  name senses. `W07.5.sh`'s step 1 list of groups may include `ObjectiveC` and `Symbols` once the
  selection has their symbols.
- **`W07.1.sh` step 3**: add `ObjectiveC` and `Symbols` to the frameworks whose interface labels
  must appear in the manifest's `inputs`.

### 5.5 Consequences for other waypoints

- **W04:** the plugin and `gikh compile` write `_GikhImplicitImports.swift` (BG §16.1 item 3);
  B→C writes `fallback` source-map entries for every dictionary-5 rewrite (BG §12.4);
  `FallbackTable.builtIn` is built from `manifest.requirementFallbacks` (BG §16.1 item 6).
- **W05:** nothing; C→B already restores every `fallback` entry.
- **W08:** `gikh scan --format yaml`/`--format diff` must carry existing `senses` keys over from the
  committed selection (BG §5.1); its "no-group" findings for `ObjectiveC` and `Symbols` are
  resolved by the new groups; `Foundation.CGPoint` is the namespace it already reports.
- **D-0043 note:** `w07-6.gikh` writes `#selector` in Latin. B→C accepts it (the W07.6 test is a
  B→C test), but `gikh verify` would report it; the fixture is not a `verify` fixture.

---

## 6. Contradictions or gaps found

1. The original BG §16.1 item 3 (import "as the first line … before the first `#sourceLocation`")
   contradicted W04's rule "Mode B line L is Mode C line L+1" and the source-map invariants; fixed
   by decision 11.
2. W04 (docs/b-to-c.md §4.4) expects W07 to generate `FallbackTable.builtIn`; BG only offered
   `fallbackContexts`. Fixed by decision 12.
3. BG §7.2 did not list `consuming` or parameter attributes, which real wrappers need
   (`_ArrayProtocol.filter`, `Binding.init(get:set:)`). Fixed.

VERDICT: AMENDMENT COMPLETE
