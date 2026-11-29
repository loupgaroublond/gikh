# W08 tests report

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/w08-tests (nothing under Sources/, scripts/, Spikes/ or existing Tests/ changed; no jj/git write).

## Files added
- Tests/Fixtures/W08/: 50 files (apps 2, audit 10, lexicon 21, scan 17), copied with `cp -R` from evidence/W08/fixtures/. Checksum: `shasum -a 256 -c evidence/W08/fixtures.sha256` -> 50 of 50 OK. No fixture was generated or retyped.
- Tests/GikhCoreTests/: 12 Swift files (W08Support.swift + 11 suite files).
- `grep '\\u[0-9A-F]{4}'` over the W08 Swift files: 0 hits. Maqaf and gershayim are written `\u{05BE}` / `\u{05F4}`.

## Results
- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: clean.
- `swift test --skip '\.W08_'`: 275 tests in 25 suites passed.
- `testlock.py verify --tree-only`: 62 problems, all "file is not locked" (50 fixtures + 12 Swift files); no other kind.
- New W08 tests were NOT run (skeleton bodies are fatalError; the W07 loaders they use are also still `fatalError("unimplemented: W07")` in this tree).

## Test functions (from `swift test list`; a parameterized test counts once)
W08_1_IndexDump 11, W08_1_SymbolTable 6, W08_1_Resolve 9, W08_1_Formats 10 (+ suite W08_1_Merge 2, same file), W08_1_Syntactic 5, W08_1_Words 7 (same file as Syntactic),
W08_2_Append 7, W08_2_Add 6 (parameterized over the 7 table rows), W08_2_Scan 8, W08_2_CommonWords 4, W08_2_Suggest 8,
W08_3_Audit 5. Total 88. W08_4 has no Swift test (script check only, per plan).
`swift test --filter '\.W08_N_'` selects each criterion.

## Left for implementation/lock time (not invented)
- Tests/Fixtures/W08/audit-build/ (W08.3.sh): Package.swift and `Sources/קליענט/main.gikh` in `gikh fmt` form, plus `audit-build/expected.txt`; needs W05 `gikh fmt` (plan section 4.2).
- Tests/Fixtures/W08/apps/<a>/{config,manifest,macros-and-selectors,selection}.yaml, lexicon/, sources.sha256, scan.table.txt, scan.yaml, scan.diff for the five apps: produced by scripts/w08-goldens.sh at implementation time, reviewed against evidence/W08/experiments and SYMBOLS.md, then locked (plan section 2.2). Only apps/{cli,swiftui}/anchors.txt exist now.
- Script checks scripts/checks/W08.1-4.sh are not mine (scripts/ off limits).

## Ambiguities and readings chosen
1. "project files = relative paths without a `.` component": read per TL §3.3 as relative AND no component starting with `.` (`W08.isProjectFile`).
2. "excluded = declaredUSRs + project-module prefix rule": `excludedUSRs` is a Set, so the test adds every USR (and relation USR) starting `s:<utf8 length><module>` for project-file modules (`W08.excludedUSRs`).
3. Empty scan report: plan says "first line only"; I assert `gikh scan: Empty: 0 symbols, 0 covered, 0 untranslated (resolution: index)\n` and YAML `...\nformat: 1\nsymbols: []\n` (trailing newline as in all goldens).
4. Empty audit: first line with `0 symbols used in English in Mode C: 0 fallback, 0 wrapped, 0 uncovered\n`.
5. The audit "unwrapped removed" expectation is derived by replacing one row and the counts in the golden (`1 fallback, 0 wrapped, 2 uncovered`); column widths stay unchanged because the widest signature is still `print(...)`.
6. Add table: parse errors (not qualified; shapes differ) and add errors are exercised through one helper that runs `parse` then `add`, since the plan does not say which stage raises the shape error.
7. Diff against the scan's own YAML is asserted as exactly `--- selection.yaml\n+++ gikh scan: NoteTool\n` (TL §3.6.3/plan step 7).
8. Item text with `--note` asserted as the item plus `    note: "<note>"\n` (TL §5.2.1).
9. Duplicate common-words test appends a second `encode` item at file indentation and expects `.duplicateSense` per the plan.
10. Extra tests beyond the plan (all derived from TL): accessor occurrence at 15:35, aFileOutsideTheProject, declaredUSRs variants, ScanEntry.note examples, groupLabel, merge of one report, `.noProposal`/second-run `--suggest` idempotence, empty-list common words, appending two items. If an implementer disputes one, it is mine to review, not the plan's.
11. `W08_1_Words` contains `init(fileURLWithPath:)` -> file, URL, with, path (lexicon words, matching the syntactic golden), distinct from the manifest's `words: file, with` shown in the index table.

## Deferred tests
None. No planned test needed API missing from the skeleton.

## Golden vs TL
No disagreement found (not re-derived with scanref.py; goldens used as given).

## shasum -a 256 of the Swift test files
04ea94e0acbbf0daf855590c2f7f37786828b7dab77c7f5b78ffdac5907401f2  W08_1_Formats.swift
b6195f817706a96ff654110dbc60f23a4ff5caa47a907ea35d8d2da0ec5e1ad5  W08_1_IndexDump.swift
47e4e4752ef799e99a8996a0bd0e092a3ca6251499c365ec64e5c32c73f6053e  W08_1_Resolve.swift
540fe8e304b5940d07112bf20aea068c97325aefb79e26da050d8fdd4de4e447  W08_1_SymbolTable.swift
f9659eef693aab11bbb224b067acd926222e3dd5671c26c58c2adcd076e0be31  W08_1_Syntactic.swift
67c7ecca181007efde4fb676e79be3928fec2e5b5ffcdab836c02d248b7ba040  W08_2_Add.swift
7a7107e1a8f11d839de624e985ff042c8843036fe9f3f65428479123d9c55d0f  W08_2_Append.swift
88732f4fb9524d44aaccc52feccb8da6d6ca9c150139b9a6cefec7ade3fc9cf0  W08_2_CommonWords.swift
62992a6f33ec45333de15fd72da91a163e6734cfabb8d6b716394d9349314e30  W08_2_Scan.swift
91c5a80da496863dd9647a11232327d3c958b186eae36892a4830a4bd6ad9234  W08_2_Suggest.swift
c3157dd481ce818dbf5426a7e59ae698cd4199f1b3b8b8862079dbac229e2c23  W08_3_Audit.swift
1f1478475e2ab84e1eb6a80b9f1a6bcd5b6402e3a6b19aa9e89d77a26a9075c8  W08Support.swift

VERDICT: TESTS WRITTEN, SOME DEFERRED
