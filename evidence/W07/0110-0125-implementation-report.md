# Tasks 0110, 0125 (and the dictionary-5 part of 0127): implementation report

Implementer: gen-0110. Workspace `.worktrees/gen-0110`, base e2d66808. Scratch
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/gen-0110/` (logs: `build.log`, `test.log`, `checks2/*.log`).

STATE: finished. Sections 4 and 5.1 describe the first round (prepared lexicon without `damping`);
section 9 is the final state, with `damping`, and is what the workspace holds.

## 1. What is implemented

- **Task 0110 (D-0084 items 1 to 5)** in the generator: call shapes, completion to a fixpoint,
  together-or-not-at-all, own-rule gaps recorded, never an error, `gikh bridge --families`, the two
  optional manifest sections, item 5 (R4). Ported from the tests author's prototype
  (`evidence/W07/0110-prototype.diff`), without its environment switches; an added overload is marked
  by a field `added` on the outcome, not by a pseudo file name.
- **A new reader skip rule** (found by building the regenerated library): a closure default the
  compiler would use to infer a generic parameter that another parameter also names. See 6.1.
- **Item 5 narrowed** so that it does not fire where no call could reach both wrappers. See 6.2.
- **Task 0125**: four selection items (`Foundation UserDefaults`, `UserDefaults.standard`,
  `UserDefaults.set(_:forKey:)` with `senses: {set: assign}`, `SwiftUI.DismissAction
  callAsFunction()`). `CGPoint.y` was already selected and wrapped. All four are wrapped.
- **Task 0127, dictionary 5**: `autoclosure`, `discardableResult`, `unknown` now have words; the
  generated sections of `bibliotek/macros-and-selectors.yaml` were regenerated with
  `python3 -I evidence/W09/btoc-dictionary5-gen.py <gikh> 0127 0128 0129` (three lines added, none
  changed) and the comment's "not there until" sentence removed.
- **Words**: the prepared `lexicon/suggested.yaml` and `candidates.yaml` copied in (first delivery:
  SHA-256 `c5aab842…`, `4ad0b7f2…`; 0 lines removed, 59 and 81 added); `lexicon/canonical.yaml`
  untouched (`8fd811ad…`). `CompiledLexiconText.swift` and `CompiledSpellingTable.swift`
  regenerated; `CompiledKeywordTable.swift` came out identical.

## 2. Hand-written files changed

- `Sources/GikhCore/BibliotekFamilies.swift` (new): `OverloadGap`, `UnwrappedOverload`, `FamilyGap`,
  `BibliotekFamilies` (shapes, `head`, `couldTakeTheSameCall`), `BibliotekManifest.familiesText`,
  `BibliotekGenerating.families`.
- `Sources/GikhCore/BibliotekGenerating.swift`: `candidates`, `BibliotekOutcome.added`; `generate`,
  `typeProbes` and `missingWords` all go through `families`; the emitter honours `familyDisfavored`.
- `Sources/GikhCore/InterfaceReading.swift`: `disfavoredSkip`, `familyDisfavored`; `Reader` no longer
  `private` (its `isFunctionType` is used by the families code); the new skip rule.
- `Sources/GikhCore/BibliotekManifest.swift`, `BibliotekManifestText.swift`: the two sections
  (written after `unwrapped`, before `typeCorrections`), rendered and loaded.
- `Sources/gikh/BridgeCommand.swift`: `--families`.
- `bibliotek/selection.yaml` (4 items), `bibliotek/macros-and-selectors.yaml` (3 lines, comment).
- `lexicon/suggested.yaml`, `lexicon/candidates.yaml` (the translator's prepared files, copied).
- `docs/bibliotek-generator.md`: new §7.1a; §6.3 (the new skip rule); §9.1 (the two sections);
  §14 (`--families`).
- `Tests/GikhCoreTests/W07_11_Families.swift`: byte copy of the held file (`cmp` clean); not locked
  yet, which is the only reason `check.sh` reports LOCK failures in this workspace.

## 3. Generated files changed (by `gikh` commands only)

`bibliotek/manifest.yaml`, the five wrapper files `Sources/ביבליאָטעק/{״גיך,״יסוד,״גיך־ו״י,״גיך־דאַטן,״דיאַגראַמען}/…swift`,
`Sources/GikhCore/Generated/CompiledBibliotek.swift`, `CompiledLexiconText.swift`,
`CompiledSpellingTable.swift`. In the first round a second `gikh bridge --generate` changed nothing
(SHA-256 snapshot of `bibliotek/ Sources/ lexicon/ Package.swift` before and after: 0 differences).

## 4. Results so far (first lexicon, without `damping`)

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, rc 0.
- `swift test --skip-build`: `✔ Test run with 880 tests in 121 suites passed` (859 + 21).
- Generation: `863 wrapped, 25 unwrapped (23 no-rename-needed, 1 missing-words, 1 variadic); 12
  modules, 24 interfaces`; the one missing word was `damping` (5.1).
- `gikh bridge --families`: `45 overloads in incomplete families: missing-words 1,
  disfavored-original 25, variadic 6, unsupported-feature 9, deprecated 4`.
- Checks (`NO_COLOR=1 GIKH_MODE_A_DIR=…/.mode-a scripts/check.sh --only <id>`), all on the final
  code of that round: **PASS** W07.1, W07.2, W07.3, W07.4, W07.5, W07.6, W07.7, W07.8, W07.10,
  W04.11, W04.12, W06.6, W08.1, W08.2, W08.3. W08.4: see section 9. **FAIL W07.9**, for one
  reason only (5.2). Every run also prints three LOCK failures, all for the not-yet-locked copy of
  the held suite (`file is not locked: Tests/GikhCoreTests/W07_11_Families.swift`).
- Task 0125's line: `UserDefaults.standard.set(true, forKey: "AppleTextDirection")` becomes
  `״באַניצער־געוויינטלעכקייטן.סטאַנדאַרט.שטעלן(אמת, פֿאַר־שליסל: "AppleTextDirection")` and comes back
  byte for byte (`to-yiddish`, `to-english`, `cmp`); `dismiss()`, `dismiss.callAsFunction()` and
  `p.y` convert too.

## 5. Findings

### 5.1 `damping`
Completion adds `SwiftUI.Animation spring(response:dampingFraction:blendDuration:)` (it shares the
call `spring()` with the selected `spring(duration:bounce:blendDuration:)`); without the word
`damping` item 2 withholds the selected one, which the recipe app uses. Reported to the
orchestrator; the translator added the word; see section 9.

### 5.2 Check W07.9's hard-coded "the 22 by type" is out of date (locked; not touched)
W07.9 passes every step but one line of step 4: fixture 7 of 7 pairs, SDK 28 of 28 pairs, the three
D-0061 loudness probes, `--families`. Step 4 requires `unwrappedOverloads` to hold exactly
`{Button 2, LabeledContent 2, Section 5, WindowGroup 3, ForEach 5, Group 5}`; the library now has
three more, each correct by the rules:
- `SwiftUI.DragGesture init(minimumDistance:coordinateSpace:)` and
  `SwiftUI.SpatialTapGesture init(count:coordinateSpace:)`: the `@_disfavoredOverload` overloads
  taking `CoordinateSpace`. When the check was written these symbols were unwrapped for the missing
  word `coordinate` (one of D-0084's eleven), so nothing was recorded for them.
- `SwiftUI.ForEach init(_:content:)` at SwiftUI interface line 28689 (`Range<Int>`, table rows):
  disfavored, without `@_semantics("swiftui.requires_constant_range")`. The prototype classed it by
  its type as unsupported; D-0074 item 3 (task 0106) removed the rule by type.
The expectation needs a reviewed lock change to 25:
`{Button 2, DragGesture 1, ForEach 6, Group 5, LabeledContent 2, Section 5, SpatialTapGesture 1, WindowGroup 3}`.
Log tail: scratch `w079-tail.txt`.

## 6. Choices no decision settles

1. **New skip rule (`unsupported-feature`)**: a parameter with a closure-literal default whose
   function type returns a bare (unqualified) name that another parameter's type also names. Three
   added `Slider` initializers (`…neutralValue:enabledBounds:label:currentValueLabel:minimumValueLabel:maximumValueLabel:…`)
   declare `minimumValueLabel: () -> ValueLabel = { EmptyView() }` beside `maximumValueLabel`; a
   wrapper in source gets "cannot use default expression for inference of '() -> ValueLabel' because
   it is inferrable from parameters #6, #7" (an error with warnings as errors). They are recorded in
   `incompleteFamilies` (R3), not wrapped. It is a rule by text: it leans on interfaces qualifying
   every concrete type.
2. **Item 5 (R4) narrowed.** As decided it marked two `SwiftData.Query` wrappers
   (`init(filter:sort:order:transaction:)` over a key path), because the fewest-parameter overload
   of the shape `(sort:)` is `init(filter:sort:transaction:)` over `[SortDescriptor]`; locked check
   W07.8 then failed ("attribute without reason: 2"), since it holds D-0061 item 2 as "exactly a or
   b". Now another wrapper of the shape is disfavored only if it could take the same call: not when
   some written parameter has a different concrete outermost type (optionality ignored; generic
   parameters, `some`, `any`, `@autoclosure` are open). Fixture pair 4 still resolves correctly;
   the SDK library has no such attribute; W07.8 passes. D-0084 item 5 allowed another way.
3. An added overload inherits the sense choices of the selected overloads it is confusable with
   (the prototype's behaviour; the tests do not pin it).
4. An added overload's `SelectedSymbol.location` is its interface label and line.
5. The sections' items start with `{namespace:`, which §9.1 had promised no later section would;
   the locked expected manifest pins it. No check or test failed on it.
6. `gikh bridge --families` reads the manifest on disk (no SDK needed), like `--coverage`.

## 7. Doubts

- Rule 6.2 judges by outermost types: two different concrete types that one literal fits (`Int`
  and `Double` for `2`) count as "cannot take the same call". No such family exists in the SDK
  library today.
- Rule 6.1 would also skip a declaration where the closure default type-checks without inference
  (`{ $0 }` for `(V) -> V`); the cost is a missing wrapper, never a wrong one.
- H2 (D-0097, task 0131): `shapes` and the reachability rule both treat an `@autoclosure` last
  parameter as never a trailing closure. When H2 is corrected, `BibliotekFamilies.shapeParameters`
  (the `!p.isAutoclosure` test) and `head` (autoclosure is "open") change with it, and the
  records for fixture cases 14 and 15 move.
- Task 0122 (iso8601): untouched, not made worse (no change near it).
- `gikh bridge --generate` takes about 4.5 minutes of CPU in a debug build; sampling shows the time
  in `InterfaceReading.read` (as before this work), not in the families pass.

## 8. Permission refusals

None.

## 9. Final round with `damping`

Done so far (kept current): prepared files copied again (SHA-256 `9e796818…`, `14e3a8ae…`, verified;
against the head's files 0 lines removed, 68 and 92 added; canonical unchanged);
`CompiledLexiconText.swift` and `CompiledSpellingTable.swift` regenerated (keyword table identical);
`gikh bridge --missing-words` prints nothing; dictionary-5 sections regenerate identically;
`gikh bridge --generate` run 1 rewrote `bibliotek/manifest.yaml`, `Sources/ביבליאָטעק/״גיך־ו״י/״גיך־ו״י.swift`,
`Sources/GikhCore/Generated/CompiledBibliotek.swift`; run 2 changed nothing (snapshot diff 0 lines).
`865 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic)`. Build with warnings as errors clean;
`✔ Test run with 880 tests in 121 suites passed`. All sixteen checks rerun on this state
(`checks3/summary.txt` in scratch): PASS W07.1 to W07.8, W07.10, W04.11, W04.12, W06.6, W08.1 to
W08.4; FAIL W07.9 for the stale expectation of 5.2 only (7/7 fixture pairs, 28/28 SDK pairs, 36
unwrappedOverloads, 44 incompleteFamilies items). Copies: `evidence/W07/0110-0125-checks/summary.txt`
and `W07.9.log`. `gikh bridge --families` ends `44 overloads in incomplete families:
disfavored-original 25, variadic 6, unsupported-feature 9, deprecated 4`.
`python3 -I scripts/testlock.py verify`: 2 problems, both the unlocked copy of the held suite.

Against the head's manifest the library gains 35 entries by completion and selection (among them
`overlay(_:ignoresSafeAreaEdges:)`, `Shape.fill(style:)`, `View.gesture(_:)`, the `Slider`,
`onTapGesture`, `withAnimation`, `SortDescriptor`, `spring(response:dampingFraction:blendDuration:)`
siblings, `UserDefaults` and its two members, `DismissAction.callAsFunction()`); no entry is lost
and nothing is withheld.

## 10. W08 goldens that would change (locked; not touched)

Made with `GIKH_MODE_A_DIR=…/.mode-a scripts/w08-goldens.sh --out <scratch>/goldens/apps` (rc 0) and
compared with `Tests/Fixtures/W08/apps/`. Diffs of the scan outputs:
`evidence/W07/0110-0125-goldens/<app>-<file>.diff`. (With `--out` elsewhere the first line of each
`scan.diff` names the scratch path; that line is not a real change.)

- In all five apps, the copied inputs: `selection.yaml` +4 lines; `manifest.yaml` −17 +134 (it
  becomes byte-identical to `bibliotek/manifest.yaml`; the 17 removed lines are the protocol entries
  that gained `parents:` in the W09 merge, D-0096, not in this work); `macros-and-selectors.yaml`
  +18 (3 of them this work's, the rest D-0096's sections); `lexicon/suggested.yaml` +68,
  `lexicon/candidates.yaml` +92, additions only. `config.yaml`, `lexicon/canonical.yaml`,
  `sources.sha256` unchanged.
- Scan outputs, as `evidence/W08/checks-fix-report.md` §14.3 predicted for task 0125, plus
  `DismissAction`:
  - swiftui: summary `266 covered, 5 untranslated` → `270 covered, 1`; `Foundation: 16 covered, 3`
    → `19, 0`; `SwiftUI: 216, 2` → `217, 1`; the lines `Foundation UserDefaults`,
    `Foundation.UserDefaults set(_:forKey:)`, `standard` and `SwiftUI.DismissAction
    callAsFunction()` go from `untranslated … not-selected` to `covered … wrapped` (the two
    members with `fallback: override`); table −7 +7, yaml −6 +6, `scan.diff` loses the 4 `+` lines.
  - swiftdata: the same four symbols; table −7 +7, yaml −6 +6, `scan.diff` −4.
  - charts and viewer: the three `UserDefaults` lines, the summary and the `Foundation:` heading;
    table −5 +5, yaml −4 +4, `scan.diff` −3 and +1 (a `-` line for the now selected, unused
    `DismissAction.callAsFunction()`).
  - cli: table and yaml unchanged; `scan.diff` +4 `-` lines (the four new selection items, which
    the cli app does not use).
- Still untranslated afterwards: `SwiftUI.App init()` (four apps), `Swift print(_:separator:terminator:)`
  (cli, swiftdata), `sin(_:)` (charts), `Foundation.NSRange init(_:in:)` (viewer).

## 11. The five apps' Mode C per-file errors

`evidence/W09/btoc-implementation/run.sh` (a copy with its scratch path changed), with target facts,
reading `.mode-a` only. Before 22 (cli 11, swiftui 1, charts 6, swiftdata 2, viewer 2); **after 18
(cli 11, swiftui 0, charts 5, swiftdata 1, viewer 1)**. All five still round-trip exactly and
verify. The four errors gone are `cannot find '״באַניצער־Defaults' in scope`. No new error site;
the swiftdata error at `LibraryStore.gikh:37` (the variadic `ModelContainer(for:configurations:)`)
now reads "no exact matches in call to initializer", because completion added the array overload
beside the unwrappable variadic one. Logs: `evidence/W07/0110-0125-apps/`.

## 12. Cleanup

Deleted: the workspace's `.build` and `.swiftpm`; in scratch the app measurement outputs, the
conversion probe and intermediate files. Kept in scratch: logs, snapshots, `goldens/apps` (text,
for the lock change; regenerate in place with `--replace` rather than copying, because of the
`scan.diff` header). `du -sh`: workspace 22M, scratch 4.5M. No spurious build failure occurred; no
permission refusal occurred. One usage cut-off interrupted the work before the final regeneration;
nothing was lost.

## 13. For the orchestrator

1. Lock `Tests/GikhCoreTests/W07_11_Families.swift` (byte copy of the held file).
2. W07.9's expected dictionary (5.2): a reviewed lock change to the 25, or a decision that the
   three should be classed otherwise.
3. The W08 goldens (section 10).
4. Record choices 6.1 to 6.6; 6.2 amends how D-0084 item 5 is applied.

VERDICT: NOT DONE — implementation, regeneration, tests (880 pass) and every check but one are done (16 pass); check W07.9 fails only on its locked, out-of-date count of disfavored originals (22 expected, 25 by the rules), which needs a reviewed lock change
