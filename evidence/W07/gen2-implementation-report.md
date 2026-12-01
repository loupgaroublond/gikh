# Tasks 0138 to 0141: implementation report (impl-gen2)

Workspace `.worktrees/gen2-impl` at head d5cd74e1. Scratch
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-gen2/`. Evidence files named below are in
`evidence/W07/gen2-implementation/`. No jj or git write; no file under `Tests/`, `scripts/`,
`Spikes/`, `Examples/` or `lexicon/` is changed; no command was refused; no spurious failure.

## 1. Summary

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`.
  `swift test`: `✔ Test run with 992 tests in 140 suites passed after 8.351 seconds.`
  (`swift-test-tail.txt`; run after the last source change).
  `python3 -I scripts/testlock.py verify`: `lock: 1090 locked file(s) verified`.
- The five apps (`evidence/W09/btoc-implementation/run.sh`, target facts): **18 errors before,
  0 after** (cli 0, swiftui 0, charts 0, swiftdata 0, viewer 0); A→B→A byte-exact 42 of 42
  files; `verify` clean (§7).
- Checks: all of the list pass except two that need the orchestrator's attention, and one
  that passed although the brief expected it to fail:
  - **W07.8 fails, for a reason that is the check's** (§5.1): its text parser does not read
    `wrappedValue: Value` as an English label, the form the locked test T0139_1 demands. With
    one token changed in a scratch copy of the check it passes. Not worked around.
  - **W09.0 fails with 5 type errors, none of them of these tasks** (§8): its locked helper
    runs `gikh to-hybrid` without `--target-facts`, so the cross-file `id` requirement
    fallback is not applied. Its other two parts pass (no missing word, no `+` line).
  - W08.1 passes (it scans against the pinned copies in the goldens); the regenerated goldens
    differ as predicted (§6).
- One choice the decisions do not settle had to be made to keep W07.4 and W07.10 green:
  `gikh bridge --lexicon-check` no longer counts the label `wrappedValue` as a Latin-letter
  name (§9 item 1). **Please record or overrule it.**

## 2. Hand-written files changed

List made by content hash against the head's tree (`changed-files.txt`).

| File | Change |
|---|---|
| `Sources/GikhCore/InterfaceReading.swift` | task 0138: `hiddenTypeAliases` (prepass) and the alias branch of `readExtension`; task 0139: `propertyWrapperTypes`, `parentIsPropertyWrapper` for extensions; helper `Reader.isPropertyWrapper`, `isHiddenType` |
| `Sources/GikhCore/BibliotekGenerating.swift` | task 0139: `parameters(_:yiddishLabels:)` writes a parameter name once when the label written equals the internal name |
| `Sources/GikhCore/BibliotekManifest.swift` | task 0140 rule A: `variadicEntries(converter:)` rewritten (three sources, the wrapped entry's Yiddish first) |
| `Sources/GikhCore/ModeCFallbackContexts.swift` | task 0140 rule B: `variadicInitializer(_:)`; the label matching shared with the function rule as `englishLabels(of:for:)` |
| `Sources/GikhCore/SyntacticScanner.swift` | task 0141: `ownStatics` (static members of extensions of types that are not the project's concrete types) replaces `declared` in `isFrameworkMember` |
| `Sources/GikhCore/LexiconCheck.swift` | new `LexiconCheck.withoutCompilerNamedLabels(_:)` (§9 item 1) |
| `Sources/gikh/BridgeCommand.swift` | `--lexicon-check` applies it before `namesWithLatinLetters` |
| `bibliotek/config.yaml` | `_DarwinFoundation1` in the Foundation group, and its interface line (D-0111 item 1) |
| `bibliotek/selection.yaml` | five items: `ArgumentParser.Flag init(wrappedValue:name:help:)`, `ArgumentParser.Option init(wrappedValue:name:parsing:help:completion:)`, `Foundation sin(_:)`, `Foundation.NSRange init(_:in:)`, `SwiftUI.App init()` |
| `docs/bibliotek-generator.md` | §4 example, §6.1 (alias rule), §7.1 and §7.3 (`wrappedValue` in extensions, the single name), §10 (`variadic` row), §14 (`--lexicon-check` exception), §18 item 23 |
| `docs/b-to-c.md` | §4.7 `variadic`: the table's three parts and the initializer rule |
| `docs/tooling.md` | §3.4: the own-static-member rule and what the syntactic path cannot tell (D-0110) |

New: this report and `evidence/W07/gen2-implementation/` (logs and diffs, 188K).

## 3. Generated files changed (by `gikh bridge --generate`)

`.build/debug/gikh bridge --generate`, twice (`generate1.log`, `generate2.log`; 3 min 40 s
each). Both print
`871 wrapped, 25 unwrapped (24 no-rename-needed, 1 variadic); 12 modules, 25 interfaces`,
the prototype's numbers. The first run rewrote exactly four files; the second changed nothing
(`diff -r` of `bibliotek/`, `Sources/ביבליאָטעק/` and `Sources/GikhCore/Generated/` before and
after it: empty). W08.4 (determinism) and every W07 check's `--generate --check` pass.

| File | Lines |
|---|---|
| `bibliotek/manifest.yaml` | +10 (`manifest.diff`): one input, four `ArgumentParser` initializer entries (two selected, two added by D-0084's completion), `Foundation sin(_:)`, `Foundation.NSRange init(_:in:)`, `SwiftUI.App init()` unwrapped `no-rename-needed`, one `unwrappedOverloads` and one `incompleteFamilies` item (`gap: deprecated`, `ArgumentParser.Option`) |
| `Sources/GikhCore/Generated/CompiledBibliotek.swift` | +10 (the embedded manifest) |
| `Sources/ביבליאָטעק/״אַרגומענט־צעגלידערער/״אַרגומענט־צעגלידערער.swift` | +36: six `init(wrappedValue: …)` wrappers (`wrappers.diff`) |
| `Sources/ביבליאָטעק/״יסוד/״יסוד.swift` | +33: `@_exported import _DarwinFoundation1`, two `סינוס` wrappers forwarding to `_DarwinFoundation1::sin`, three `NSRange` initializers in `extension Foundation::NSRange` |

No lexicon file changed, so the compiled lexicon tables were not regenerated.
`gikh bridge --missing-words` prints nothing (W09.0's second part).

## 4. Deviations from the prototypes

Generator and B→C (`evidence/W07/gen2-tests/prototype.diff`):

1. **Alias rule: the hidden type must be declared in the interface.** The prototype accepted
   any underscored single-component path of the module; I require an underscored top-level
   struct, class, enum or actor that the same interface declares (`isHiddenType`), which is
   D-0111's "same interface". Foundation's Clang-side text declares `_NSRange`, so the result
   is the same. An alias carrying `@_spi` is ignored.
2. **Alias rule and property wrappers.** The prototype passed `parentIsPropertyWrapper: false`
   for the alias branch; I pass whether the hidden type is `@propertyWrapper`, so the two
   rules compose. No case exists; no test pins it.
3. **Emitter.** Same effect; written as "the first name equals the internal name" rather than
   the prototype's nested conditional.
4. **`variadicEntries`.** The prototype marked an `unwrappedOverloads` signature as seen even
   when it had no wrapped entry, so it could never get an entry; mine falls back to the
   converter for it. The prototype gave `incompleteFamilies` items entries only for `init`
   and always through the converter; mine also takes the wrapped entry's Yiddish first and
   does not restrict the base name (§9 item 3). For an `unwrapped` variadic **initializer**
   the Yiddish base name is now empty (as in the manifest) instead of the converter's word
   for `init`; the manifest has no such item.
5. **B→C rule.** The prototype returned from the visitor for every call whose callee is a
   library type; mine returns only when an entry was applied, and it is skipped when the
   program declares the callee's name (D-0080 item 1, as for the function rule). The label
   matching is one shared function instead of a copy.
6. **`selection.yaml`.** The same five items, placed in the file's sort order (the prototype
   put two of them next to their type's line).
7. **Not in the prototype:** the `--lexicon-check` exception (§9 item 1). The tests author
   did not run W07.4 or W07.10 on the prototype; without the exception both fail.

Scan (`evidence/W08/0141-prototype.diff`): the same rule. Differences: one `addType` helper
instead of four expanded visitors, and a closure also ends the walk to the enclosing extension.

## 5. Checks

Each run alone: `NO_COLOR=1 GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a
scripts/check.sh --only <id>` (logs in `checks/`; `first-run-summary.txt` has the times).

| Check | Result |
|---|---|
| W07.1 | PASS (`--only W07.1` also ran W07.10 and W07.11 by prefix; see below) |
| W07.2, W07.3, W07.5, W07.6, W07.7, W07.9, W07.11 | PASS |
| W07.4 | PASS (`W07.4-rerun.log`). The first run printed `PASS W07.4` and then `FAIL … this check changed files in the working tree`: I edited `LexiconCheck.swift` while it ran. Rerun untouched: 4 passed, 0 failed |
| W07.8 | **FAIL: the check's** (§5.1) |
| W07.10 | PASS (`W07.10.log`). Its first run, inside `--only W07.1`, failed on F7 (`W07.10-first-full.log`): that was my code's, fixed by §9 item 1 |
| W04.11, W04.12, W06.6 | PASS |
| W08.1 | PASS (the brief expected a failure; it scans against the configuration copies inside the goldens, so it does not see the regeneration) |
| W08.2, W08.3, W08.4 | PASS |
| W09.0 | **FAIL: 5 errors that are not these tasks'** (§8) |

Every run's LOCK, LOCK-PINNED and LOCK-AFTER lines pass.

### 5.1 W07.8: the check does not read the single-name parameter

```
mirror: 6 attribute without reason: Sources/ביבליאָטעק/״אַרגומענט־צעגלידערער/״אַרגומענט־צעגלידערער.swift:56; …:62; …:68; …:106; …:112; …:118
FAIL: D-0061 item 2 in Sources/ביבליאָטעק and the manifest: attribute without reason: 6
```

Every other step of W07.8 passes (`checks/W07.8-full.log`: 0 missing, 0 misplaced; ranking 14
of 14; the English references of the sample and the five apps compare equal).

The six lines are the six new wrappers `@_disfavoredOverload @_transparent public
init(wrappedValue: Value, נאָמען name: … = .long, …)`. They carry the attribute by D-0061 item
2(b): `wrappedValue` stays English and every other label has a default, so an English call
reaches them. The locked test
`T0139_1.theWrapperIsDisfavoredExactlyWhenEveryOtherLabelHasADefault` demands exactly that.

The check agrees with the rule but not with the text. `scripts/checks/W07.8.sh:486`,
`reachable_params`, takes "the first word of each parameter text" as the wrapper's label:
`strip_attrs(p).split()[0] == e`. For `wrappedValue: Value` the first word is `wrappedValue:`
with its colon, which is not `wrappedValue`, so the check counts the parameter as needing a
Yiddish label. It was written when a kept label was always followed by an internal name
(`wrappedValue wrappedValue: Value`). That form is no longer possible: the compiler warns
"extraneous duplicate parameter name", an error in this build, and the locked test
`T0139_1.theParameterIsWrittenOnceWhenItsInternalNameIsTheLabel` pins the single name.

Shown, not applied: a scratch copy of the check with `.split()[0].rstrip(":")` at that one
place (`W07.8-label-parse.diff`), run with `GIKH_ROOT` on this workspace, exits 0 with
`mirror: 0 attribute without reason` (`W07.8-with-label-parse-fix.log`). The locked file is
untouched. It needs a reviewed lock change.

## 6. The W08 goldens, regenerated into scratch

`GIKH_MODE_A_DIR=… scripts/w08-goldens.sh --out
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-gen2/goldens/apps` (exit 0). Compared with
`Tests/Fixtures/W08/apps/`; full listing in `goldens-differences.txt` (`scan.table.txt`
compared with runs of spaces squeezed, since the column widths move; the first line of each
`scan.diff` is the output path).

In all five apps alike: `config.yaml` (1 line changed, 1 added), `selection.yaml` (+5),
`manifest.yaml` (+10). `macros-and-selectors.yaml`, `sources.sha256` and `lexicon/` are
identical everywhere.

| App | `scan.table.txt` / `scan.yaml` | `scan.diff` |
|---|---|---|
| cli | identical | 5 new `-` lines (the five new items; the cli's own two `wrappedValue` initializers are not seen by the scan, task 0144) |
| swiftui | 270 → 271 covered, 1 → 0 untranslated: `SwiftUI.App init()` now `covered … no-rename-needed` | the `+` line for `SwiftUI.App init()` goes; 4 new `-` lines |
| charts | 265 → 267 covered, 2 → 0 untranslated: the `?` group with `? sin(_:) unresolved` goes, `covered Foundation sin(_:) func 4 wrapped` (Foundation 30 → 31); `SwiftUI.App init()` covered | the `+` line goes; 3 new `-` lines |
| swiftdata | 211 → 212 covered, 2 → 1 untranslated: `SwiftUI.App init()` covered | the `+` line goes; 4 new `-` lines |
| viewer | 242 → 244 covered, 2 → 0 untranslated: `Foundation.NSRange init(_:in:)` now `wrapped` (Foundation 42 → 43); `SwiftUI.App init()` covered | both `+` lines go; 3 new `-` lines |

The swiftdata table still has 1 untranslated row; it is not a `+` line of its `scan.diff`,
and W09.0's scan part reports no `+` line for any app. I did not look further into that row.

## 7. The five apps

`evidence/W09/btoc-implementation/run.sh` with only its scratch path changed (`apps/run.sh`),
`.mode-a` read only, the library built in this workspace, with target facts (`apps/after.log`):

```
cli: files 7 ty=0 te=0 exact 7/7 verify=0 (verified 7 files: no problems) facts=0 hybrid=0 warn=0 errors=0
swiftui: files 8 ty=0 te=0 exact 8/8 verify=0 (verified 8 files: no problems) facts=0 hybrid=0 warn=0 errors=0
charts: files 8 ty=0 te=0 exact 8/8 verify=0 (verified 8 files: no problems) facts=0 hybrid=0 warn=0 errors=0
swiftdata: files 10 ty=0 te=0 exact 10/10 verify=0 (verified 10 files: no problems) facts=0 hybrid=0 warn=0 errors=0
viewer: files 9 ty=0 te=0 exact 9/9 verify=0 (verified 9 files: no problems) facts=0 hybrid=0 warn=0 errors=0
total errors: 0
```

Before: 18 (cli 11, charts 5, swiftdata 1, viewer 1, swiftui 0). None remains. A→B→A is
byte-exact for all 42 files. The new B→C rule fires once in the five apps
(`apps/swiftdata-variadic-rows.txt`): `LibraryStore.gikh:37`, the labels `for` and
`configurations`; every other `variadic` row is `print` or `terminator`, as before
(`apps/variadic-words.txt`).

## 8. Check W09.0

`NO_COLOR=1 GIKH_MODE_A_DIR=… scripts/check.sh --only W09.0` (`checks/W09.0-full.log`):

1. **Type errors: 5** (cli 0, swiftui 3, charts 1, swiftdata 0, viewer 1). FAILED.
2. **Missing words:** `gikh bridge --missing-words: nothing missing`. Passes.
3. **Scan:** `gikh scan --format diff: no '+' line (103 '-' lines, informative)`. Passes.

The five errors are one cause, and it is not in tasks 0138 to 0141:

```
swiftui: Models.gikh:59:25, RecipeStore.gikh:45:25, RecipeStore.gikh:56:25: incorrect argument label in call (have 'אײַדי:…', expected 'id:…')
charts: WeatherStore.gikh:36:93: incorrect argument label in call (have 'אײַדי:…', expected 'id:…')
viewer: Workspace.gikh:19:14: cannot assign to property: 'אײַדי' is a get-only property
```

The check's own grouping calls them "P7 requirement fallbacks" (and two of swiftui's "P1").
`scripts/examples/w09-0.sh:45` runs `gikh to-hybrid "$W/b" -o "$W/c"` without
`--target-facts`, so a type's `id` requirement is written in English where it is declared but
not at its uses in other files. Measured: `run.sh` without its `facts` argument gives the same
five lines (`apps/after-nofacts.log`, `apps/nofacts-errors.txt`); with facts, 0. Either the
locked helper should pass target facts (a lock change) or `to-hybrid` on a directory should
compute them itself; that is for a decision, I changed neither.

## 9. Choices no decision settles

1. **`--lexicon-check` and `wrappedValue`.** D-0074 item 1 refuses any Latin letter in a name
   of dictionary 2; D-0111 item 2 puts `wrappedValue` into four Yiddish signatures. With both,
   `gikh bridge --lexicon-check` exits 1 on the regenerated manifest, and W07.4 and W07.10
   fail. I added `LexiconCheck.withoutCompilerNamedLabels`: the check does not read a label
   `wrappedValue` of an initializer entry whose English label at the same position is also
   `wrappedValue`. The locked function `namesWithLatinLetters` and its tests are unchanged
   (the exception is applied by the command before calling it). Limit: the manifest does not
   say whether a type is a property wrapper, so a hand-edited `(wrappedValue:)` on any
   initializer whose English label is `wrappedValue` would pass; the generator itself
   translates the label for other types (test `aTypeThatIsNoPropertyWrapperHasItsLabelTranslated`).
2. **The alias rule requires the hidden type to be declared in the same interface** and to be
   a struct, class, enum or actor (§4 item 1).
3. **Rule A is not restricted to initializers.** A `gap: variadic` *method* overload would get
   an entry, and task 0095's existing member rule (`x.N(…)`, by base name and labels, no type)
   would then write such calls in English. The manifest has only initializers with that gap
   today (`ModelContainer`, `ModelConfiguration`, `Schema`), so nothing changes now. This
   follows the locked test file's statement of rule A; say so if it should be `init` only.
4. **Rule B is skipped when the program declares the callee's name** (§4 item 5).
5. **Label order is not checked in rule B**, as in the function rule: the labels must each be
   one of the entry's, in any order.
6. **`selection.yaml` order** (§4 item 6).
7. **Task 0141:** the rule is the prototype's, with the limit D-0110 accepts, stated in
   `docs/tooling.md` §3.4.

## 10. Doubts

- Rule B writes English labels on every matching call of the type, also where a wrapper would
  have served (D-0111 accepts this). In the apps it fires once.
- `Schema(_:version:)` with `version:` written, and `ModelConfiguration(for:isStoredInMemoryOnly:)`
  or `(isStoredInMemoryOnly:)` alone, are now written with English labels; only the
  `ModelContainer` call is checked for its declaration (W07.11).
- The alias rule does not count members of the hidden type's body (`NSRange.location`,
  `length`): left open by D-0111, no app needs them.
- The W08 goldens are stale against the configuration though W08.1 passes; regenerating them
  is a reviewed lock change (D-0111), together with W07.8's line 486.
- The first `--only W07.4` run was disturbed by my own edit; from then on I changed nothing in
  the workspace while a check ran.
- The lock verifier inside one check run (W08.2) took about six minutes instead of seconds; it
  passed, and I did not find out why.

## 11. Cleanup

Deleted: the workspace's `.build` (1.3G) and `.swiftpm`; in scratch the before/after copies of
the generated files, the two app measurement output trees and a test log. Kept in scratch: the
goldens text (`goldens/`, 3.6M), logs, the two scratch scripts. `du -sh` afterwards: workspace
25M, scratch 4.3M. `w08-goldens.sh` and the checks left no build directory behind in the
workspace.

VERDICT: NOT DONE — all 992 tests pass and the apps have 0 errors, but W07.8 fails on the check's own label parsing (a lock change) and W09.0 still shows 5 errors of the check's missing target facts
