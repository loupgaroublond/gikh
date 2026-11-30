# Task 0108: tests before the fix (tests-w07)

Author: tests-w07 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/t0105` at `0c24ca3b`. Scratch:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0108/`. The prepared lock changes are in
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0108/lockchange/` (README there). I ran no jj or git command that writes. I
changed no locked file: only the 36 new files listed at the end were added. No GUI app was launched. I did not run
`scripts/check.sh` and spawned no helper agent.

## Summary

- **D-0061 holds on its prototype, with one cost.**
  - Built in mode 5, every wrapper compiles with `-warnings-as-errors`.
  - English code resolves to the same declarations with and without the library (36 507 + 2750 references).
  - Yiddish calls rank exactly as their English twins in every probe.
  - The non-Sendable closure is accepted.
  - In the five apps' Mode C, errors go from 152 to 134. No new ambiguity appears and no Sendable error remains.
  - **The cost:** 2 erroneous expressions (each with a member that has no wrapper) now end in "unable to
    type-check this expression in reasonable time" instead of naming the missing member. That is a worse
    diagnostic for incorrect code, not a failure of correct code. Details in "Prototype findings".
- **Tests.** 6 new test functions (`W07_9_Mirror` 4, `W07_9_LanguageMode` 2) on new fixtures under
  `Tests/Fixtures/W07/review2/`. Two more tests are held because they need the new `WrapperModule.languageMode`
  API; they are in `held/`.
- **The prepared lock change** covers six locked files:
  - `W07_8_Disfavored.swift`: the expectations D-0061 contradicts;
  - the two expected wrappers and `W07_4_Senses.swift`: D-0059 undone, by the rule;
  - `W07.8.sh`: step 4 rewritten to the mirror rule, step 5 (G1 call, ranking assertion), step 6 (`-dump-ast`
    comparison);
  - the bibliotek-calls README.
- **Three new fixture files** were added in the tree for W07.8: `templates/Sendable.swift.in`,
  `templates/Ranking.swift.in` and `samples/English/Sample.swift`.
- **Full suite today:** 557 tests. The 551 existing tests pass. Exactly 4 new test functions fail, for the rule's
  reasons.

## Tests → D-0061 item → what they assert → status today

### `W07_9_Mirror` (item 2)

The fixture is `review2/mirror/`: a real swiftc 6.4.2 interface of `Kit.swift`, every case commented there.

The rule tested comes from the generator's parameter model. An init or subscript is reachable without a Yiddish
label when every parameter whose Yiddish label differs from its English label either has a default or is the last
parameter and has a function type. That excludes `_` and the labels that stay English (`wrappedValue`).
Functions, properties and enum-case wrappers always have a Yiddish base name, so they are never reachable.

| Test | Asserts | Today |
|---|---|---|
| `theAttributeMirrorsTheOriginalAndReachability` (25 cases; 3 added after review 15) | for each case, the attribute leads the declaration line exactly once (with), appears nowhere in the block (without), or no wrapper exists (absent) | **16 fail, 9 pass.** The 9 passing are the guards: the 8 reachable "with" cases (trailing closure, default, closure only, `_` mix, subscript with a default, the `wrappedValue` init, and after review 15 an unlabelled closure first followed by a defaulted label, and a last parameter that is a function returning a function) and the 1 "absent" case (`init<S>(_ title: S, action:)`, disfavored and reachable). The 16 failing: 3 "with" cases where the original is disfavored (`init<S>(name:)`, `make(text:)`, `var label`), `found.count == 1` (no wrapper today); 13 "without" cases (required label, closure not last, a labelled closure first followed by a required label, labelled subscript, functions, properties, enum cases, the second `wrappedValue` init), `total == 0` (they carry the attribute today) |
| `theRunWritesExactlyTheExpectedWrappers` | 24 forwarding wrappers, 11 with the attribute | **fail** (`members.count == present.count`, `disfavored.count == …`) |
| `typeAliasesNeverCarryTheAttribute` | the 4 type aliases, the header and the imports carry none | pass (guard) |
| `disfavoredOriginalsAreWrappedUnlessReachableWithoutALabel` | `unwrapped == [init() no-rename-needed]`; entries for `init(name:)`, `make(text:)`, `label` and `init(_:action:)` (the last through its non-disfavored overload) | **fail** (unwrapped has `init(name:)` and `label`, `make(text:)` as `unsupported-feature`) |

### `W07_9_LanguageMode` (item 1)

Fixtures are under `review2/mode/`. `five/`, `six/` and `mixed/` are real swiftc output, from
`-language-mode 5`/`6`. Three were edited by hand, as their configs say: `swiftversion/` (`-swift-version 5`),
`none/` (no flags line) and `clang/Cell.swiftinterface` (no flags line, as a Clang part).

**The rule:** a group's mode is the lowest `-language-mode N` or `-swift-version N` (the major version) among the
`swift-module-flags` lines of its interfaces. An interface without the line does not count. With none stated, the
mode is 6, the root package's own.

| Test | Asserts | Today |
|---|---|---|
| `theManifestRecordsTheModulesLanguageMode` (6 cases) | the exact module line with `, languageMode: 5` for five, swiftversion, mixed (6 + 5) and clang (5 + none); no key for six and none | **4 fail** (no key is written today); six and none pass (guards) |
| `theManifestWithItsLanguageModeRoundTrips` (6 cases) | `BibliotekManifest.load(text).text == text` | pass today (no key); after the fix it proves the loader reads the key |

### Held: `Tests/Fixtures/W07/review2/held/W07_9_LanguageModeAPI.swift.txt`

It holds 2 test functions that use the assumed property and initializer directly:
- `modules.map(\.languageMode)` for the six fixtures, before and after `load`;
- the default of 6;
- that a mode of 5 is written.

**Activation:** `cp Tests/Fixtures/W07/review2/held/W07_9_LanguageModeAPI.swift.txt
Tests/GikhCoreTests/W07_9_LanguageModeAPI.swift`, then lock it with the fix. It passes against the generator
prototype.

### Counts

| | Functions |
|---|---|
| Active | **6** (W07_9_Mirror 4, W07_9_LanguageMode 2) |
| Held | **2** |
| Total | **8** |

Full suite today: **557 tests, 4 fail**: `theAttributeMirrorsTheOriginalAndReachability`,
`theRunWritesExactlyTheExpectedWrappers`, `disfavoredOriginalsAreWrappedUnlessReachableWithoutALabel` and
`theManifestRecordsTheModulesLanguageMode`. `swift test --skip '\.W07_9_'` gives **551 passed**.
`swift build --build-tests -Xswiftc -warnings-as-errors` is clean.

**Validated on a generator prototype** (`tmp/t0108/gproto2`, patched by `tmp/t0108/gproto2-patch.py`; not the
implementation). The prototype:
- reads `_disfavoredOverload` as a fact rather than as `unsupported`;
- computes reachability in the reader and makes disfavored and reachable `unsupported-feature`;
- emits the attribute exactly when the original is disfavored or the wrapper is reachable;
- reads `-language-mode`/`-swift-version` per interface;
- writes `languageMode` into the module line when it is not 6.

With it and the prepared lock change, **all 559 tests pass**: 551, 6 new, 2 held.

## Assumed API (new; the active tests use only the manifest text)

- `WrapperModule.languageMode: Int` and `WrapperModule.init(english:yiddish:compiled:reexports:languageMode: Int
  = 6)`. The existing init call sites keep compiling.
- The manifest module item gains `, languageMode: N` after `reexports: [...]` **only when N ≠ 6**. The locked Kit
  and pile manifests (both mode 6) therefore stay byte-identical, and so do every locked test that compares them
  and the W07_2 module comparisons, since the locked `fp(WrapperModule)` ignores the new field.
- `BibliotekManifest.load` accepts the key.
- No new `BibliotekError` case (the 0085 pattern: the locked `fp` switch is exhaustive).
- `Package.swift`: per wrapper target, `swiftSettings: [.swiftLanguageMode(.v5)]` where the manifest says 5. The
  prototype's `package-modes.py` does exactly this for 10 of 12 targets.

**Recommendation, not mine to change:** W07.2 compares Package.swift's targets with the manifest. It should also
compare the language mode; it is locked.

## Prototype findings (the question asked: is D-0061 right?)

The prototype is the patched generator above. I regenerated the real library with `gikh bridge --generate`
(2 min 10 s), then set the per-target mode. Results:

1. **Language modes, by the rule:**
   - mode 5: Swift, Foundation, Observation, CoreGraphics, UniformTypeIdentifiers, Symbols, SwiftUI, Charts,
     SwiftData, AppKit;
   - mode 6: **ObjectiveC** (its Swift interface is 6; its Clang part states none) and **ArgumentParser**.
     ArgumentParser's committed interface, `bibliotek/interfaces/ArgumentParser.swiftinterface`, says
     `-language-mode 6`.

   D-0061 says "mode 5 for every framework today except ObjectiveC". By its own rule, ArgumentParser is 6 too.
   That is a wording point, unless ArgumentParser's interface should be regenerated in its package's mode.
   **Every wrapper module builds in its mode with `-warnings-as-errors`, 0 warnings.** No wrapper fails in mode 5.
2. **The counts D-0061 states are reproduced exactly:**
   - 62 disfavored originals get wrappers, all disfavored;
   - the 22 disfavored and reachable ones stay unwrapped (84 − 62). All 22 are overloads of symbols that keep
     other wrapped overloads, so the manifest's `unwrapped` list gains nothing: 0 `unsupported-feature`, against
     2 today;
   - 63 reachable wrappers carry the attribute; 125 attributes in all, against 629 today;
   - 691 forwarding declarations.
3. **English code is unaffected.** W07.8's new step 6 (`-dump-ast` with and without the library) gives identical
   `decl=` lists for the committed sample (2750 references) and the five apps' Mode A sources (charts 7253,
   cli 2128, swiftdata 7389, swiftui 11071, viewer 2666, exactly the reviewer's numbers).
4. **Yiddish ranks like English** in every probe:
   - all 14 marked calls of `Ranking.swift.in` (Label, Toggle, navigationTitle, Button; literal → localized key,
     `String` → StringProtocol);
   - the non-Sendable closure passes to all three Button actions and `onAppear`;
   - the existing W07.8 calls (English, Yiddish, class statics; 21 equal values);
   - the sweep (65 wrappers, 9 calls) finds no ambiguity.
5. **The five apps' Mode C**, per file type-checked with the reviewer's method (`tmp/t0108/tcpf.sh`, the
   reviewer's Mode C files): **152 errors today → 134 with the prototype.**
   - **Gone (23):** the D-0060 errors (`String` → `LocalizedStringKey`, `navigationTitle`,
     `ParseStrategy.איסאָ8601`, `PlottableValue.ווערט`, `toolbar`'s Button), G1 (`PaneViews.gikh:54`), and 5 more
     errors inside the same SwiftUI expressions. Two of those 5 are the ones replaced by the time-outs below.
   - **New (5).** None is an ambiguity; no new error mentions Sendable.
     - **3 are earlier masked errors**, exposed once the expression gets further. `swiftdata ContentView:51`
       `.עטיקעט` (`tag(_:includeOptional:)` is unwrapped, the word *include* is missing). `charts
       HeatMapScreen:23` ×2 (`.שפּאַן`, a stride without a wrapper). I confirmed the charts pair on today's
       library by replacing line 14's `.ווערט(` with the English `.value(`: the same two errors appear.
     - **2 are new type-checker time-outs**: `swiftui ContentView:51:21` and `RecipeDetailView:17:37`, "unable to
       type-check this expression in reasonable time". Today the same expressions fail fast with "no member
       `עטיקעט`" or "no member `אינהאַלט־פֿאָרעם`": their `.tag`/`.contentShape` have no wrapper (missing words).
       With the 62 extra overloads the solver gives up before it reports the missing member. **I verified that it
       is only the erroneous expression:** with those two members written in English, the same files type-check
       with the prototype, with no time-out and no error on those lines, as they do on today's library.
   - **Recommendation:** D-0061 is right for correct code. Its cost is a worse diagnostic (a time-out instead of
     "no member X") in large SwiftUI expressions that already contain an error. That is worth a sentence in the
     decision, and maybe a known-limit note for W09's diagnostics mapping.
6. **What the mirror rule does not settle:**
   - the 22 disfavored and reachable originals keep no Yiddish labelled form (task 0107). The mutation m3 in the
     lockchange README shows why they must not be wrapped: a wrapper without the attribute makes English
     `Button("lit") { }` silently take the String overload (96, 40 and 64 differing references in the sample,
     swiftdata and swiftui);
   - beyond that, I found no English call that becomes ambiguous or picks another declaration, no Yiddish call
     that ranks differently from its English twin, and no wrapper that fails in mode 5.

## Corrections after review 15 (2026-11-30)

Review 15 (`evidence/W00/review-15-d0062.md`) found that the prepared W07.8 scanner's splitter treated the `>` of
`->` as a closing bracket. The tests' helpers have no such splitter: `W07_9_Mirror` matches text markers. To make the
generator-side rule and the script's rule meet on the same shape, I added three cases to the fixture
`review2/mirror/` and to `W07_9_Mirror`:
- `init(_ f: () -> Int, value: Int = 1)`: with the attribute;
- `init(transform: (Int) -> Int, value: Int)`: without;
- `init(make: () -> () -> Int)`: with.

The changed files: `Kit.swift`, its regenerated `Kit.swiftinterface` (swiftc 6.4.2), `selection.yaml`, the lexicon
(word `transform`) and `W07_9_Mirror.swift`.

The generator prototype passes all 559 tests with them. Its own `isFunctionType` had the same slip, now fixed; the
regenerated real library is byte-identical. The prepared lock change's corrections are in
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0108/lockchange/corrections-report.md`.

Today: 557 tests; the 551 existing tests pass; the same 4 new test functions fail.

## Decisions I had to make

1. **Reachability counts a label that stays English** (`wrappedValue` of a property-wrapper init) as not a Yiddish
   label, because `Wrap(wrappedValue: 1)` reaches such a wrapper. Tested both ways in the fixture. **A trailing
   closure** is the last parameter with a function type (including `(() -> T)?`). A closure that is not last does
   not make a parameter optional; tested.
2. **Subscripts count like initializers** (same base name). A subscript whose labelled parameter has a default is
   reachable, as `box[1]`; tested. A function or property never is, even with defaults.
3. **The language mode rule:** the lowest stated mode among a group's interfaces; an interface without a flags
   line does not count; 6 when none is stated. The manifest writes the key only when it is not 6. Both choices
   keep the locked manifests byte-identical.
4. **`W07_8_Disfavored`'s third test is renamed** in the prepared change. It now asserts the opposite of its old
   name: a disfavored original that needs a Yiddish label is wrapped. The two other changed tests keep their
   names.
5. **The ranking is asserted from the AST**: the first parameter type in the resolved `declref`'s type, for
   English and Yiddish alike. It is not inferred from the fact that the call compiles.
6. **The G3 step appends** `import ביבליאָטעק` at the end of each file. That keeps every line and column, and the
   lists are compared with locations removed. It always compares the committed sample (floor 2000 references) and
   compares `.mode-a` when present, printing what it used.
7. **The new fixture files of the client** (two templates, one sample) are new files in the tree, compiled by the
   check with `swiftc` against the package's build products. The client's `Package.swift` does not change.
8. **The prepared step 4's matching of originals** (type, name, labels, parameter types, requirements, result;
   properties by type and name) is textual. On today's SDK it finds 62 of 62 on the prototype, with no false
   positive across 691 declarations. A future SDK that prints a disfavored original differently from its copied
   wrapper would show as "attribute without reason": a loud failure, not a silent pass.

## SHA-256 of every new file (also `evidence/W07/0108-tests-before-lock.sha256`, 36 files)

```
8540476a40b9a420c0909fd5ee3dc776784999b1e01ccfa5d46b2a4c89d7f736  Spikes/bibliotek-calls/samples/English/Sample.swift
b05d922ab811eec1a4d6ef9a008aef89e2d68f94f803476b9870bd329dab40bd  Spikes/bibliotek-calls/templates/Ranking.swift.in
7491a4d1311e3cf5be8e0151f2d11e262a839b61ce9695c6bf7f79fe658bd993  Spikes/bibliotek-calls/templates/Sendable.swift.in
e825d244d8f746aa60053f05f70245ec173e26df7f88a8ecef3ed3b4f9c76b39  Tests/Fixtures/W07/review2/held/W07_9_LanguageModeAPI.swift.txt
2dc6401fcb41b5b3aab1e5ec0acd1aa26865722c9c4265703572ffaafb736e27  Tests/Fixtures/W07/review2/lexicon/candidates.yaml
1b093940c03b2e371663f32d4fb4c34af672ffa99848f451783c202262d5c46e  Tests/Fixtures/W07/review2/lexicon/canonical.yaml
e2e918bee1b3759bcf084b9391e725b2185b961b4ea93991101a0b56a94e2fe8  Tests/Fixtures/W07/review2/lexicon/suggested.yaml
56c89225ad54b63ff602c260ece8e546a77a8d925efe1269f22e148ed9881342  Tests/Fixtures/W07/review2/mirror/Kit.swift
dafb0e769ae7144668cebbcaab746ba93878da2abf4819d5a59f86b47a5c242a  Tests/Fixtures/W07/review2/mirror/Kit.swiftinterface
556140f403abe2307fd7de4deffe145dc4308135fd373cc3d180c9254a484184  Tests/Fixtures/W07/review2/mirror/config.yaml
6cc3c633c40480086b98e96b66a1610d942d8ca63ad7b26f287a1eb8d19750bc  Tests/Fixtures/W07/review2/mirror/selection.yaml
ecc49bd51076d4949a4dceab3aa98a39290437c219220d315ea47d3a8362d83b  Tests/Fixtures/W07/review2/mode/Cell.swift
21cc15f233251ab5460fca626a9baee91039c7b9b7dd5d9820a68e5a2222bcbb  Tests/Fixtures/W07/review2/mode/Kit.swift
878b2ba8feea91b080ebc783299fbdf86aa15adc8c6dc445435897c4810c08ab  Tests/Fixtures/W07/review2/mode/clang/Cell.swiftinterface
c00b2885ed280c8cf29d2813ad003e49959ddbce945455abdb7754f153849821  Tests/Fixtures/W07/review2/mode/clang/Kit.swiftinterface
85ce2f0a74b57d710445c17f39747e2d8d4756d8a5b524daff69efb642843163  Tests/Fixtures/W07/review2/mode/clang/config.yaml
dd74c544a185979c7395e49168c93c254371d1afb73e5220d1a74fc10d16c898  Tests/Fixtures/W07/review2/mode/clang/selection.yaml
c00b2885ed280c8cf29d2813ad003e49959ddbce945455abdb7754f153849821  Tests/Fixtures/W07/review2/mode/five/Kit.swiftinterface
dae7fd9d020cb5794d4508c837a2e1993c4e20854eca7aeed40713c4ef1070ab  Tests/Fixtures/W07/review2/mode/five/config.yaml
2cefd010b1c76d299d8612082839b3416ffe359c8e30ff163995fe367be06c46  Tests/Fixtures/W07/review2/mode/five/selection.yaml
173733b96bca4863a4df17ee3943c83d9c0d593497a47b58164a9e996754eb53  Tests/Fixtures/W07/review2/mode/mixed/Cell.swiftinterface
18ae2133caabfc9b52332e754d870d86defc854049552808e168716b08c0b8c4  Tests/Fixtures/W07/review2/mode/mixed/Kit.swiftinterface
a87a5725e065287c7929ff267bcc3a0253867142d3c5408fba87835392699839  Tests/Fixtures/W07/review2/mode/mixed/config.yaml
dd74c544a185979c7395e49168c93c254371d1afb73e5220d1a74fc10d16c898  Tests/Fixtures/W07/review2/mode/mixed/selection.yaml
7c1ebb24995fcd92f5e59389a030ed59416e460260b84ca70dbdfeb658520350  Tests/Fixtures/W07/review2/mode/none/Kit.swiftinterface
fa88ad3493a22cc4e0f3fcfb1c3ebf7f3323d9f438ce67635159cf66a2a18de8  Tests/Fixtures/W07/review2/mode/none/config.yaml
2cefd010b1c76d299d8612082839b3416ffe359c8e30ff163995fe367be06c46  Tests/Fixtures/W07/review2/mode/none/selection.yaml
18ae2133caabfc9b52332e754d870d86defc854049552808e168716b08c0b8c4  Tests/Fixtures/W07/review2/mode/six/Kit.swiftinterface
fd4be87d665c71c49689c41d7c845d3acf3f21e86b2574093d91ad4902b0ea90  Tests/Fixtures/W07/review2/mode/six/config.yaml
2cefd010b1c76d299d8612082839b3416ffe359c8e30ff163995fe367be06c46  Tests/Fixtures/W07/review2/mode/six/selection.yaml
37121b3e21d0faed336bd867cc3c51748ac4da198d373e0575bf358638448558  Tests/Fixtures/W07/review2/mode/swiftversion/Kit.swiftinterface
d472b1afd89d7eff8ac68fb6ce27172e6f78d362867d971309a06a3fa63cd606  Tests/Fixtures/W07/review2/mode/swiftversion/config.yaml
2cefd010b1c76d299d8612082839b3416ffe359c8e30ff163995fe367be06c46  Tests/Fixtures/W07/review2/mode/swiftversion/selection.yaml
7797bebf16c3c1bfca1662ca0c86e4aa5e6758ebc781f1ba36e103ed92e7f097  Tests/GikhCoreTests/W07Review2Support.swift
2ad5d0a5f46edd2ddd1b00041ca51a7e1c2607a7a2f18f8a8d545f3c5b983402  Tests/GikhCoreTests/W07_9_LanguageMode.swift
2daeae43ea6e23000396ad0d0cef80d0d2d0ee394db38068a4a37a774456da75  Tests/GikhCoreTests/W07_9_Mirror.swift
```

VERDICT: DONE
