# Tasks 0193, 0194, 0197: implementation lane report

Workspace `.worktrees/t0193-impl`, parent commit `d11c3b6b`. Apple Swift 6.4.2, swift-syntax 604.0.0.
No locked file was changed. The five held files were copied to `Tests/GikhCoreTests/` without `.txt`
(`cmp` of each copy with its original: identical) and committed alone (change `kxppxoxwqkul`).

## What changed and why

| Task | File | Change |
|---|---|---|
| 0197 | `Sources/GikhCore/ModeBRoles.swift` | A tree token of kind `keyword` that is a `DeclNameArgumentSyntax.name` is a name occurrence (role `argumentLabel`, rule 11 of ML §8.5, which already named the position). swift-syntax keeps a reserved word there as a keyword token, so the word fell into `ParsedModeB.keywords` and B→C wrote its English. Decided by the place in the tree, not by neighbouring tokens. |
| 0193 | `Sources/GikhCore/ModeCKeyPaths.swift` | `OwnNames.extensionProperties`: the `var`/`let` bindings that are members of an extension, directly or inside `#if` at any depth, in every clause. R1 stands back for them. Not nested types' members, not locals. |
| 0193, 0194 | `Sources/GikhCore/ModeCTargetFacts.swift` | Two new facts: `tupleLabels` (labels of tuple types and tuple literals of every file) and `extensionProperties` (the same reading as above, every file). Two new line kinds after `extension-init`: `tuple-label⟶name`, `extension-property⟶name`. A target with neither writes the bytes it wrote before. |
| 0194 | `ModeCKeyPaths.swift`, `Sources/GikhCore/ModeCBuiltins.swift` | R2 (§4.17) and the `tuple-label` rule (§4.16) stand back for the target's tuple labels as they did for the file's. Both and the prepass read labels through the same two functions (`OwnNames.label`, `OwnNames.labels`). |
| all | `docs/b-to-c.md` §3.1, §4.9a, §4.16, §4.17; `docs/mode-b-lexer.md` §8.3, §8.4 | The rules as they now are. |

The change to `ModeBRoles` reaches every reader of the roles, not only B→C. B→A writes the lexer's English for a
name with a keyword spelling, as it did for the keyword use, so its output is unchanged (probes below: B→A exact).

## Runs

- `swift build`: `Build complete!`. `swift build -Xswiftc -warnings-as-errors`: `Build complete!`.
- `swift test` (whole suite, `evidence/W09/0193-impl-run.log`): 1143 tests in 164 suites. The four new suites
  pass, 28 tests (8 + 6 + 10 + 4). 21 tests fail, all in `T0157_*` and `T0158_*` (7 suites, red by design).
  Tail: `✘ Test run with 1143 tests in 164 suites failed after 103.495 seconds with 76 issues.`
- `python3 -I scripts/testlock.py verify`: 6 problems: the five copies `file is not locked`, and
  `commit ab3683480 changes test files together with non-test files (PROGRESS.md)`. Nothing else.
- `scripts/check.sh --only W09a.10` … `W09e.10` (with `NO_COLOR=1`, `GIKH_MODE_A_DIR` at the main checkout's
  `.mode-a`): the five checks `PASS`. Each run also prints three `FAIL LOCK-*` lines; their log holds exactly the
  six lock problems above.
- **The example apps.** `gikh to-hybrid Examples/<app>/Sources -o <dir> --fallback-report <file>` for cli, swiftui,
  charts, swiftdata, viewer, with the tool built at `d11c3b6b` and with the tool after the change; `diff -r` of the
  two trees (Mode C, `.gikhmap`, report; 89 files): **no byte differs.** The facts file (`gikh target-facts`, a
  build intermediate that is in none of those trees) gains lines: cli 2 `extension-property`; swiftui none;
  charts 3 `extension-property`; swiftdata 8 `tuple-label` and 4 `extension-property`; viewer 1
  `extension-property`. None of those words is a library member the apps name in a key path with a known root.

## The seven open choices (for DECISIONS.md)

1. **A false or unknowable condition (0193): a member counts in every clause.** I first implemented the literal
   reading (`#if false`, and what follows `#if true`, is not compiled). The locked test
   `aRootFromDictionary5StandsBackToo` refuses it: its program has `var layoutDirection` in the `#else` of
   `#if true` and requires `\.layoutDirection` to stay Yiddish, without a report row. So the tests report's
   sentence "the tests pin only the value there" does not hold for that test. Standing back never changes a value;
   the cost is the wrapper's key path (another identity, unreported) where the clause is not compiled.
2. **Members of another type's extension (0193): any extension counts** (D-0135 choice 4 otherwise unchanged).
   The extended type can be written through a typealias, so comparing its text with the root could miss an own
   member and silently mean the library's. Same cost as choice 1.
3. **How the labels reach the other files (0194): a new fact**, not `declaredNames`. The rules that read
   `declaredNames` (`variadic`, `attribute`, own protocols) do not stand back for a tuple label. No locked test
   fixes the list of line kinds: `T0134_5_FactsFormat` and `W09_1_TargetFacts` pass, and no locked facts fixture
   changed.
4. **`offset`/`element` as own labels in another file (§4.16): closed with the same fact.** §4.16 now treats a
   label of another file as it treated one of the same file. Consequence, checked by a probe: in a target that
   declares `offset` as a tuple label anywhere, `enumerated().map(\.offset)` stays Yiddish and the compiler
   refuses it. Before, that line compiled and the own label's line did not. Loud both ways; now the same in one
   file and in two.
5. **A library requirement named by a compound name (0197): the wrapper's Yiddish name and label**, as the call
   of the same member is written. No report row is needed. The test `library-requirement` passes.
6. **Text of a compound name of a library member (0197):** the Mode B text, as in a call (`first(where:)` names
   the wrapper by its Yiddish label).
7. **`#selector(f(for:in:))`: not treated specially.** The name inside it now has the declaration's labels
   (read in Mode C). Whether the selector string may differ from the English program's is still open; my probe did
   not compile for other reasons (`NSObject` and `@objc` in a file converted alone), so nothing was run.

**Beyond the seven:** limit 1 of §4.17 (an own extension member of a library root in another file) is closed by
`extensionProperties`. It was a recorded limit (D-0127 item 8), not part of the three tasks; it is the same
silent wrong meaning as 0193 and the fact was being added anyway. It can be taken out by not reading
`extensionPropertySet` in `KeyPathRules.plan`.

## The checklist "what a wrong implementation could still pass"

Probes are English programs outside the tree: compiled with `swiftc -swift-version 6` and run, then
`to-yiddish`, `to-hybrid --fallback-report`, `gikh compile`, run again, and `to-english` compared with the source.

| Case | Covered | How checked |
|---|---|---|
| 0193: R1 (b) forgotten at run time | by construction: (a) and (b) share the one stand-back test | text only (the locked test); **not run** |
| 0193: an extension member under `#if` in another file | yes (`extensionProperties`) | probe: `extension CGPoint { #if true var y … }` and `extension String { var count … }` in one file, the key paths in another: English and Mode C print `own y own count [3.0]`; `\CGPoint.x` beside them is still English with its report row |
| 0194: R2 never applies to a rootless literal | not done that way; the `T0156_*` goldens pass | whole suite |
| 0194: only typealiases, or no tuple literals | types and literals both collected | the locked programs |
| 0194: labels of another module | **not covered** (limit 2, unchanged; the facts are per target) | |
| 0197: a fix by token position | the fix is by syntax node | probe with a ternary inside a dictionary literal over several lines, `default:` after an empty `case`, `f(_:in:for:)`, compound names inside ternaries and dictionary literals, a keyword-labelled subscript: same output, `gikh compile` accepts it, B→A exact |
| 0197: the report beyond the review's program | | the probe's report has only its two `print` rows |
| 0197: `gikh compile` itself | | run on four probes |
| all: macOS only, warnings not checked | **not covered** | |

## Not verified

- No GUI check and no app build was run; the apps' Mode C is byte-identical, so their builds are not affected
  through it. The build plugin was not run with the longer facts file.
- R1 (b) at run time, another module of the project, `#selector`, as above.
- Whether rules that write a **call's** label in English (§4.9 item 3, §4.15) should also apply to a compound
  name of the same member (`T.init(X:)` of a memberwise type): not examined, not changed.
- `scripts/test-counts/` has no file for the 28 new tests (locked directory, the orchestrator's): W00.7 will
  count 28 tests more than it expects until one is added. Not run here.
- No unexplained failure occurred; nothing went to `evidence/spurious/`.

## Clean-up

Probes and logs are in the job's temporary directory, outside the tree. No build directory other than the
workspace's `.build` was created.

VERDICT: DELIVERED (28 of 28 new tests pass; the suite is at its 21 red-by-design tests; the apps' Mode C unchanged)
