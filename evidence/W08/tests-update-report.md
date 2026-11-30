# W08 tests update report (before the lock)

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/w08-tests. Only my own W08 files changed (Tests/GikhCoreTests/W08*.swift, Tests/Fixtures/W08/**, this report, evidence/W08/tests-before-lock-2.sha256). No Sources/, scripts/, Spikes/ or locked test touched; no jj/git write; no `.build`/`.swiftpm` left under Tests/, scripts/, Spikes/.

## 1. Build
`NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: first build FAILED once, my fault: `expectBytes` (W08Support.swift) is now also declared by the locked `W05Support.swift:243` (invalid redeclaration). Fix: my helper is renamed `expectTextBytes` in every W08 file (W08Support, W08_1_Formats, _IndexDump, _Resolve, _Syntactic, _SymbolTable (none), W08_2_Add, _Append, _Scan, _Suggest, W08_3_Audit). Then clean, warnings as errors: "Build complete". No other W06/W07 symbol clashes (`maqaf`, `gershayim`, `AddCase` etc. compile).

## 2. Expectations checked against W06, W07 and the decisions
Method: the real W07 loaders now exist, so a throwaway probe suite (deleted afterwards) loaded every fixture with them: `scan/{config,manifest,selection,macros-and-selectors}.yaml`, `audit/{config,manifest,macros-and-selectors}.yaml`, the three lexicon directories and the project dictionary: all load. The fixtures needed no change for `languageMode` (optional, default 6), for `senses` (optional key), or for the new fallback classes.

| Item | Result |
|---|---|
| Index layer (W06 report §7; task 0079) | No test change. Tests use `IndexOccurrence` as in the skeleton (fields module, file, line, column, roles (OptionSet: `.contains`, `rawValue`), kind, subkind, name, usr, relations (`IndexRelation(roles:usr:)`), and assign `file`). If 0079 unifies the occurrence types, `IndexOccurrence` must keep exactly those members and `IndexRoles` must stay an OptionSet over UInt64 (the same declaration the skeleton has). `IndexStoreReader` is only used by script checks, never by locked tests. |
| `senses` carried over by `scan --format yaml` (D-0044 item 1) | WRONG/INCOMPLETE in the plan, tooling.md and the skeleton: `ScanReport.yamlText` is a property that cannot see the selection. HELD tests added (see section 4): `W08_1_Senses`, assuming `ScanReport.yamlText(selection:)`. |
| Namespaces follow the declaring module's group; real config has 12 groups | No change: the fixture config keeps its two groups and the fixtures are self-contained. The anchors (`apps/{cli,swiftui}/anchors.txt`) are still consistent: `Foundation.CGPoint` (CoreFoundation) and `ArgumentParser`/`SwiftUI` namespaces match the real config. |
| New unwrapped reason `keyword-word` (D-0045/D-0056 item 10, class `untranslated`, task 0103) | INCOMPLETE: not in tooling.md §3.5.1 / §4.3 reason lists, though the generic "any other reason" rows cover it. Added two active tests: `W08_1_Formats.aKeywordWordUnwrappedSymbolIsUntranslatedWithItsFallbackClass` (note `keyword-word; fallback: untranslated`, still selectable, table row) and `W08_3_Audit.aKeywordWordUnwrappedSymbolIsAFallbackWithTheTaskOfItsClass` (`fallback`, `keyword-word; fallback: untranslated (task 0903)`). |
| Keyword-variant warnings of D-0045/D-0049 (fmt, verify) | Do not touch scan/audit/lexicon tools: no change. But the REAL `gikh fmt` now respells names (`אדרעס` becomes `אַדרעס`), which affects the audit-build fixture (section 5). |
| D-0054 (refuse a `--lexicon` whose words merge after respelling) | Applies to `to-yiddish`/`to-english`, not to `lexicon --add/--scan/--suggest` or `scan --lexicon`: no test change. Open design question (below): `--add` does not respell its Yiddish words to the official spelling. |
| D-0056 item 15 (`--lexicon` drops dictionaries 2/5 in A<->B) | `lexicon --add` compares with 1, 2, 5 as B->C sees them (plan decision 11): unchanged. |
| W08.4 is `gikh bridge --generate --check` | Plan section 5 already says so: no change (script only). |
| W08.3 step 2 (manifest with the init entry) | Added the ready fixtures `audit/manifest-with-init.yaml`, `audit/expected-with-init.txt` and an active test `W08_3_Audit.aManifestEntryMakesTheRowWrappedAndNothingIsUncovered` (also proves the entry line loads with the real manifest loader). |

Unchanged and still right: all other tests and goldens (index dumps, symbol graphs, the three formats, syntactic goldens, add/scan/suggest goldens). The lexicon grew, but locked W08 tests never read `lexicon/`.

## 3. Counts and how classified
- Active W08 test functions (`swift test list`): **91** (88 before, +3: two keyword-word, one with-init). Held (not compiled): **4** (`W08_1_Senses`). Total 95.
- `swift test --skip '\.W08_'`: **559 tests in 71 suites passed**.
- Classification: each of the 91 was run alone (`swift test --skip-build --filter '<Suite>/<test>'`, one process each, so a crash cannot hide another test): **91 CRASH** (`Fatal error: unimplemented: W08` from `IndexDump`, `SymbolGraphTable`, `ScanReport`, `AuditReport`, `YAMLAppend`, `CommonWords`, ...), 0 fail, 0 pass. This is expected: every test reaches a skeleton body. Which would FAIL rather than pass cannot be known until the implementation; the goldens come from `scanref.py`. The loader parts were proven by the probe above.

## 4. Held files (Tests/Fixtures/W08/held/)
- `W08_1_Senses.swift.txt` (4 tests), `selection-senses.yaml`, `expected-senses.yaml`, `expected-senses.diff`. Activation: copy the .swift.txt to `Tests/GikhCoreTests/W08_1_Senses.swift` and the three fixtures to `Tests/Fixtures/W08/scan/`, after the implementation declares (exact assumption, also in the file header):
  `extension ScanReport { public func yamlText(selection: [SelectedSymbol]) -> String }`: `yamlText` with the `senses` of every selection item that is also an item line carried over as `, senses: {<key>: <tag>, ...}` (flow mapping, keys sorted by scalars) after `english: "<sig>"`; with `[]` it equals `yamlText`. And `diffText` compares namespace and signature only (senses never produce a diff line; a removed item prints without senses).
  The fixtures were made from `scan/selection.yaml`, `scan/expected.yaml`, `scan/expected.diff` by changing the `Date` item (`senses: {date: moment}`), the unused `lastPathComponent` item (`senses: {path: location}`, so dropped), and the `---` label. The exact output syntax of senses is MY CHOICE: the orchestrator must confirm it in tooling.md.

## 5. The two left-over items
### 5a. `audit-build/` (written now)
`Tests/Fixtures/W08/audit-build/`: `Package.swift` (tools 6.4, macOS 27.0; target `״פרוב`, executable `קליענט` depending on it, `GikhPlugin` from the root package by path `../../../..`, `sources: ["main.gikh"]`, like W04's hello-package), `Package.resolved` (copy of W04's hello-package pins; SwiftPM may rewrite `originHash` in a temp copy), `Sources/״פרוב/Wrap.swift`, `Sources/קליענט/main.gikh`, `expected.txt`.
- `main.gikh` was produced by the real tool: the three Mode B lines were written with the canonical keywords (`אימפּאָרט`, `לאָז`, official spellings from W04's hello fixture; the plan's placeholder `אימפארט`/`לאז` are NOT keywords and fmt leaves them alone) and piped through `gikh fmt -`; fmt is idempotent on the result (`fmt - | cmp`). Bytes (marks included) can be read with `xxd`.
- DEVIATION from the plan: the plan copies `audit/wrapper/Wrap.swift` unchanged. The real `gikh fmt` spells the name `אדרעס` as `אַדרעס` (pattah), so Mode C says `״אַדרעס(...)`. The audit-build copy of `Wrap.swift` therefore declares `typealias ״אַדרעס = Foundation.URL` (only change). Proof it works: `gikh transpile-for-build` of this `main.gikh` gives Mode C identical to `audit/modec/main.swift` except the pointed name; wrapper plus that Mode C compile and run with `xcrun swiftc` (prints `/tmp/x x`). The full `swift build --enable-index-store` of the package was NOT run (it compiles gikh and swift-syntax again, 20+ minutes; left to W08.3.sh).
- `expected.txt` is derived from `audit/expected.txt` with the label `audit-build` and the path `Sources/קליענט/main.gikh`, padded by TL §4.4 (the rendering script reproduces the golden `audit/expected.txt` byte for byte before it was used). No column changes width: all three rows share the path.
- Script notes for W08.3.sh: the fixture's relative path `../../../..` is valid in the tree; a copy in a temp directory needs the path rewritten (as W04's checks do); step 2 can use `audit/manifest-with-init.yaml` (expected first line in the plan; whole text in `audit/expected-with-init.txt` with label `fixture`, and the audit-build variant is a re-labelling).
### 5b. Real-app goldens of W08.1
`.mode-a/{charts,cli,swiftdata,swiftui,viewer}` exist (English originals with project.yml). NOT created now, because they need the implementation or would be pinned to a moving target:
- Needs the implementation: `apps/<a>/scan.table.txt`, `scan.yaml`, `scan.diff` (real `xcodebuild` index stores + the real `gikh scan`); the E8 experiment tables predate W07, so they cannot stand in.
- Can be done now but should be done by `scripts/w08-goldens.sh` in the same run, so that all pinned inputs agree: copies of `bibliotek/{config,manifest,macros-and-selectors,selection}.yaml` and `lexicon/{canonical,suggested,candidates}.yaml` at the head, and `sources.sha256` (SHA-256 of every file under `Sources/` plus `Harness/`, `Support/`, sorted by path) of `.mode-a/<a>`. I did not write them: `.mode-a` is gitignored and may still change with W09, and a stale pin fails W08.1 for the wrong reason.
- Already present and still consistent: `apps/cli/anchors.txt`, `apps/swiftui/anchors.txt`.

## 6. Design changes needed (docs/tooling.md, not edited by me)
1. Add `keyword-word` to the manifest-reason list of §3.5.1 (and §4.3 wording): untranslated, class `untranslated`, words = the manifest's.
2. Specify how `scan --format yaml` carries `senses` over (needs `--selection`; API in section 4) and that `diff` ignores senses; the skeleton needs the `yamlText(selection:)` declaration (or equivalent) before the CLI can do it.
3. The plan (§4.2) says the audit-build wrapper is the unchanged `audit/wrapper/Wrap.swift`: it must be the respelled copy (section 5a).
4. Question: `lexicon --add` takes Yiddish words as written (normalized) but D-0047 writes names in the official spelling; should `--add` refuse or respell a non-official spelling? Tests do not cover it.
5. If task 0079 unifies `CompilerIndexOccurrence` and `IndexOccurrence`: keep the members listed in section 2.

## 7. Files
New SHA-256 list of ALL W08 test files and fixtures (74 entries, `shasum -c` format): `evidence/W08/tests-before-lock-2.sha256`. Changed since tests-before-lock.sha256: 10 Swift files (the helper rename, plus the new tests in W08_1_Formats and W08_3_Audit); added: `audit-build/` (5 files), `audit/manifest-with-init.yaml`, `audit/expected-with-init.txt`, `held/` (4 files). `testlock.py verify --tree-only`: only "file is not locked" for these W08 files.

VERDICT: DONE
