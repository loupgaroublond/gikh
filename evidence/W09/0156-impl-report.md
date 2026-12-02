# Task 0156 — implementation report (key-path literals in Mode C)

Workspace `.worktrees/t0156-impl` at `f185fcf9`; nothing committed, the changes are in the working copy. Swift 6.4.2.
The work was cut off once by the usage limit (about 13:46Z) while the last check runs were going; they had finished,
their logs were read afterwards, the build and `--generate --check` were repeated.

## Summary

- The rule of D-0127 (R1 and R2) is implemented; the 10 red `T0156_*` tests pass; `swift test`: 1082 tests, 1074
  pass, 8 fail, exactly the `T0163_*` and `T0164_*` tests of the other lane.
- The 8 diagnosed key-path lines are gone from W09x.11: cli 17 → 15, swiftdata 11 → 8, viewer 11 → 8; none of the 31
  remaining lines holds a key-path literal (list in `0156-impl-checks.log`).
- W09.13, W07.1 to W07.11, W08.1 to W08.4, W09.0, W09.0b pass; no W07 or W08 golden differs.
- **One locked script needs a reviewed lock change**: `scripts/examples/fallbacks.py:26` has a fixed list `CLASSES`
  without `key-path`, so W09a.10, W09d.10 and W09e.10 now report `unknown fallback class 'key-path'` for every such
  row (2, 8 and 3 problems) beside the problem they had before (the missing table in PROGRESS.md). I did not touch it.

## What changed

| File | Change |
|---|---|
| `Sources/GikhCore/ModeCKeyPaths.swift` (new) | `KeyPathRules.plan(file:dictionaries:)`: the tables from dictionaries 2 and 5 (`Tables`), what the file declares (`OwnDeclarations`: tuple labels, properties declared in extensions), and the visitor (`knownRoot`, `visit(KeyPathExprSyntax)`) |
| `Sources/GikhCore/ModeCWriter.swift` | one line in `ModeCWriter.write`: the plan is merged last, after `BuiltinRules` |
| `Sources/GikhCore/BibliotekGenerator.swift` | `FallbackClass.keyPath = "key-path"`, between `variadic` and `untranslated` |
| `Sources/GikhCore/BibliotekGenerating.swift` | the generator carries the class's task into the manifest whenever the configuration names one (no entry carries the class) |
| `Sources/GikhCore/MacroSelectorDictionary.swift`, `MacroSelectorLoader.swift` | the optional section `key-path-roots:`; namespace `#key-path-root.<type>`, no task |
| `bibliotek/config.yaml` | `- {class: key-path, task: "0168"}` |
| `bibliotek/macros-and-selectors.yaml` | `key-path-roots:` with the two rows of D-0127, and three comment lines |
| `bibliotek/manifest.yaml`, `Sources/GikhCore/Generated/CompiledBibliotek.swift` | regenerated (below) |
| `docs/b-to-c.md` | §4.11 (the report's row), §4.12 (order), new §4.17 (R1, R2, examples, `--no-target-facts`, limits), §8.5 |
| `docs/bibliotek-generator.md` | §4 (config example, `fallbackTasks`), §9.1, §10 (the class), §12.1, new §12.1b |
| `evidence/W09/0156-impl-report.md`, `0156-impl-tests.log`, `0156-impl-checks.log` | this report and its logs |

Not touched: `ModeCFallbackContexts.swift` (rule B), `ModeCBuiltins.swift`, `gikh scan` and its syntactic path,
anything under `Tests/`, `scripts/`, `Spikes/`, `Examples/`, `lexicon/`. `python3 -I scripts/testlock.py verify`:
`1203 locked file(s) verified`. `lexicon/canonical.yaml` SHA-256 `8fd811ad…49c6e`, unchanged. `jj st` lists no file
under `Examples/`.

### Dictionary 5

`bibliotek/macros-and-selectors.yaml` is owned by people and agents (docs/bibliotek-generator.md §2), with macros and
selectors written by hand, so a hand-written section is allowed. The Yiddish names are those dictionary 2 already has:
`SwiftUI.Environment` → `״סביבה` (manifest line 562) and `SwiftUI.View.environment(_:_:)` → `סביבה(_:_:)` (line 859).
No word was added. W07.4 (every word of dictionary 5 is in the lexicon) passes.

### Where I departed from the prototype

1. The rule is its own file and its own plan, merged after `BuiltinRules`, instead of code inside the built-in rules'
   visitor. `ModeCBuiltins.swift` is unchanged. The order is the same in effect: the tuple-label rule claims its
   tokens first, and R2 also leaves every `tuple-labels:` word alone (limit 8(d), the locked `W09_5` test).
2. Generated data came from `gikh bridge --generate`, not from hand edits; the task id is 0168.
3. R1(b) for a method compares the call's labels with the entry's labels (the prototype compared only their number
   and required all unlabelled), and stands back when a file of the target declares the method's base name (the
   prototype did not). See choices 1 and 2.
4. R1(b) for an attribute requires a name without generic arguments.
5. A manifest type entry counts as a type only when its Yiddish name has no labels (as the other rules do).

## Regeneration

`gikh bridge --generate` (authorised in the brief), exit 0, 4m23s: `871 wrapped, 25 unwrapped (24 no-rename-needed,
1 variadic); 12 modules, 25 interfaces`. Generated files changed:

- `bibliotek/manifest.yaml`: +1 line (`  - {class: key-path, task: "0168"}`);
- `Sources/GikhCore/Generated/CompiledBibliotek.swift`: +7 lines (that line, and the six lines added to dictionary 5).

No wrapper source changed. After rebuilding, `gikh bridge --generate --check`: `15 files identical`, exit 0 (run
twice: after the regeneration and again at the end). W08.4 (the same under another locale, time zone and path) passes.

## Tests

`swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`. `swift test`:
`Test run with 1082 tests in 153 suites failed with 16 issues`; 1074 pass, 8 fail (`evidence/W09/0156-impl-tests.log`):

- `T0163_1_OwnInitializerRuleB`: `aSingleNameParameterKeepsItsNameAsTheInternalOne`,
  `theCallAndTheOwnInitializerOfTheSameFileKeepTheSameLabels`
- `T0163_2_OwnInitializerMeaning`: `anOwnInitializerInAnotherFileOfTheTarget`,
  `anOwnInitializerInAnotherFileWithoutTheFacts`, `anOwnInitializerInTheSameFile`
- `T0164_OwnNestedSyntactic`: `aTypeDeclaredInAnExtensionInsideIfConfigIsLeftOut`,
  `aTypeDeclaredInAnExtensionOfAFrameworkTypeIsLeftOut`, `everyNameOfATuplePatternStaticIsLeftOut`

Both `T0156_*` suites pass (18 tests). The run was made before the docs were written; no source changed after it.

## Checks (`evidence/W09/0156-impl-checks.log`)

| Check | Result |
|---|---|
| W09.13 | PASS (`13 key-path fallbacks in the three apps` in the script's own line; run twice) |
| W07.1 to W07.11 | PASS, no golden differs (W07.6 again after the docs: PASS) |
| W08.1 to W08.4 | PASS, no golden differs |
| W09.0, W09.0b | PASS |
| W09a.11, W09d.11, W09e.11 | FAIL as expected, fewer lines: cli 17 → **15**, swiftdata 11 → **8**, viewer 11 → **8** |
| W09a.5, W09d.5 | PASS |
| W09e.5 | FAIL, as at the head: 51 Latin-letter tokens in `Examples/viewer` (first `Harness/main.gikh:1:6`); the apps are untouched |
| W09a.6, W09d.6, W09e.6 | PASS |
| W09a.7, W09d.7, W09e.7 | PASS (xcodebuild with warnings as errors builds each app from its `.gikh` files with the new Mode C) |
| W09a.3, W09d.3, W09e.3 | FAIL at their precondition, as at the head, before any round trip: `evidence/W09/cli/mode-a-sources.sha256 does not exist`; swiftdata and viewer: `mode-a.sha256 differs from evidence/W09/<app>/mode-a-sources.sha256` |
| W09a.10, W09d.10, W09e.10 | FAIL: the old problems (PROGRESS.md has no `W09-fallbacks` table; swiftdata also `1 report rows name no Latin token of Mode C; first: LibraryStore:37: for`), and **new**: `unknown fallback class 'key-path'`, 2, 8 and 3 rows |

The round trip that W09x.3 did not reach is shown by W09.13 (every `.gikh` of the five apps comes back byte for byte
from its Mode C) and by the locked tests.

**W09x.11, the remaining lines.** The check prints only the first, so I ran `scripts/examples/parity.sh 11 <app>` with
`GIKH_EVIDENCE_OUT` in scratch and listed every line with its English source (end of the checks log). None contains a
key-path literal: cli's 15 are Foundation calls (`Locale(identifier:)`, `FileManager` methods, `String(data:encoding:)`,
`URL(string:)`, a `Dictionary` subscript with a default, `$0.count` in a closure); swiftdata's 8 are
`.foregroundStyle(.red)` and the like, `.tag(…)`, `.formatted(.dateTime.year())`; viewer's 8 are `FileManager`,
`String(data:encoding:)`, `FileWrapper`, `NSMutableAttributedString`. Note for task 0169: the key path that stays
Yiddish in cli (`\.count`, TextStatistics:44) is not among the differing lines either, before or after, so this
check does not see every wrapper key path.

**Goldens needing a lock change:** none in W07 or W08. One locked script does: `scripts/examples/fallbacks.py` line
26, add `"key-path"` to `CLASSES`. Until then W09x.10 fails for every app with a key-path fallback, also once
PROGRESS.md has its table.

## Choices the decision did not settle

1. R1(b), method: the call must have exactly the entry's labels (today all unlabelled, two arguments), be a member
   call and have no trailing closure.
2. R1(b), method: no root is read when a file of the target declares the method's base name (the call could be the
   program's own method; R2 then decides). The attribute already stood back in the prototype and the tests.
3. A written root may carry generic arguments (`/״מערך<…>.x`); a root that is not a plain name (qualified, optional,
   nested) is not known to R1, R2 still applies. A member the root only inherits is not R1's; R2 still applies.
4. "This file declares W in an extension" means a `var` with a plain name directly in any `extension` of this file,
   whatever type it extends.
5. The class's position in `FallbackClass` (after `variadic`), which is the order of the manifest's `fallbackTasks`.
6. The class is optional in the configuration: without a row the manifest has none and the fallback's task is empty.
7. Nothing checks that a `key-path-roots:` Yiddish name is still dictionary 2's name for that API; a drifted row is
   inert, never wrong (documented in BG §12.1b). A check in `gikh bridge --lexicon-check` would be small.
8. The docs' section numbers: b-to-c §4.17, generator §12.1b.

## Not done, limits

- W09a–e.12 (witness parity) and W09b, W09c checks were not run (not in the brief).
- No SIL was read by hand; the evidence that the 8 lines are gone is W09x.11's counts and the full parity lists.
- The limits of D-0127 item 8 are as decided and are in `docs/b-to-c.md` §4.17; no new target fact was added.
- `tasks/0156-*.md` and `PROGRESS.md` were left to the orchestrator.
- No command was refused by the permission system. No unexplained failure occurred; nothing was saved under
  `evidence/spurious/`. The check runs were slow (W08.4 about 25 minutes) while other lanes were building.

## Cleanup

Deleted: the workspace's `.build` and `.swiftpm`, the `.build` that W09x.7 left under `Examples/cli`, `swiftdata` and
`viewer` (ignored by jj), and the scratch copies of the parity evidence. Kept in scratch
(`tmp/impl-0156/`): the check logs, the full test log and the generator's log.

VERDICT: DONE
