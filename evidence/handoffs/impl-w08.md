# Handoff: W08 implementation (task 0109), agent impl-w08

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w08-impl` (jj workspace, head 3658637a + my
uncommitted edits; I ran no jj/git write). Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/` (= `$S`).
Check scripts live in `/Users/yankee/Documents/Projects/gikh/.worktrees/w08-checks/scripts/` (never in the workspace).
Read the original brief (team-lead message) and `docs/tooling.md`, `evidence/W08/tests-update-report.md`, D-0064.

## 1. Done, file by file; what remains

Done (all in the workspace):
- `Sources/GikhCore/SymbolResolution.swift`: bodies wired; `SymbolGraphTable` got stored dicts (`symbols`,
  `requirementUSRs`, `clangTypes`, `byPath`), `add(graphs:)`, `count`, `homeModule(of:)`. Store search depth 6.
- `Sources/GikhCore/ToolingIndex.swift` (new): `ToolingText` helpers (scalar split, padding, table), `IndexDumpCodec`,
  `IndexStoreLocator` (depth ≤ 6, symlinks skipped, `/var` vs `/private/var` prefixes), reader calling
  `IndexStoreLibrary.occurrences(storePath:includeSystemUnits:false,deduplicateRecords:false)` (W06 §7, no second
  loader), `SymbolGraphReader`, `IndexResolver` (TL §3.3 steps 1–5), `ResolvedOrder`, public `IndexStorePaths`,
  `IndexResolution.modulesToExtract`, `.projectUSRs`.
- `Sources/GikhCore/SyntacticScanner.swift` (new): TL §3.4 with swift-syntax.
- `Sources/GikhCore/Scan.swift` + `ScanCore.swift` (new): classification §3.5, words, merge, table/yaml/diff,
  `yamlText(selection:)` with senses (D-0064 item 2).
- `Sources/GikhCore/Audit.swift`: build/text/hasUncovered + `AuditBuilder` + `droppingUnspelledInitializers`.
- `Sources/GikhCore/LexiconTools.swift` + `LexiconEditing.swift` (new): YAMLAppend, --add, CommonWords, suggester,
  `ProjectDictionaryEditor.respellingNote` (D-0064 item 4).
- `Sources/GikhCore/GikhErrorText.swift` (new): moved `describe(GikhError)` from the CLI.
- `Sources/gikh/ToolingCommands.swift`, `main.swift`, `LexiconCommand.swift`, `BridgeCommand.swift` (describe made
  internal), `TranspileCommands.swift` (to-hybrid `<file>` → stdout).
- `lexicon/common-words.yaml` new (`format: 1\nwords: []\n`). `lexicon/canonical.yaml` untouched:
  SHA-256 `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e` before and at handover.

Tests: all 95 W08 tests pass; full suite 654 pass.
- `cd <workspace> && NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors` → `Build complete!`
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` → `✔ Test run with 654 tests in 85 suites passed`
  (last full run before the final CLI-only edits — re-run it first).
- `NO_COLOR=1 swift test --skip-build --filter '\.W08_'` → `✔ Test run with 95 tests in 14 suites passed`
  (after the last core edit).

Remaining, in order:
1. Rebuild + full `swift test -Xswiftc -warnings-as-errors` (expect 654), then re-run W08.3.sh unmodified (my last
   CLI change — the audit init filter — came after its last pass; it should still pass, ~2 min).
2. Earlier checks W07.2 … W07.8 (W07.8 with `GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`).
   Use `$S/scripts/run-checks.sh` (records into `$S/checks/results.txt`, skips scripts already there, ≤10 min per
   call; call it repeatedly). W00–W07.1 are all exit 0 already (see `$S/checks/results.txt`).
3. `.build` dirs exist under `Spikes/{names,plugin-error,plugin-hello,xcode-error}/` — check whether they predate
   the checks (they may be from the W01 scripts' runs); remove them (build output, not locked files), then
   `python3 -I scripts/testlock.py verify --tree-only` → must say `lock: 638 locked file(s) verified`.
4. Write the goldens' `shasum -c` list: `cd $S/goldens/apps && find . -type f | LC_ALL=C sort | xargs shasum -a 256 > ../goldens.sha256`.
   They belong in `Tests/Fixtures/W08/apps/<a>/` (orchestrator/test author commits and locks them).
5. Update `docs/tooling.md` for D-0064 items 1–4 and add "## 9. What the implementation settled" (list in §4 below).
6. Final `evidence/W08/implementation-report.md` (interim version is there; add the five-app tables from
   `$S/out/<a>.table`, the selection comparison §3 below, audit results, lexicon results, choices, W09 notes) with
   last line `VERDICT: DONE — 654 tests pass (W08.1 needs three script fixes, proven)` or NOT DONE.
7. Delete big scratch dirs at the end if wanted (`$S/w084work`, `$S/w083work`, `$S/dd`).

## 2. Where I stopped

Clean point: no half-made edit. Workspace builds (last `swift build --build-tests -warnings-as-errors` clean after
the audit-filter edit). I was in the middle of running the earlier checks (next: W07.2).

## 3. Things written nowhere else

Results of the real thing (scratch, `$S/out/`):
- Apps built with `xcodebuild -derivedDataPath $S/dd/<a>` from copies `$S/apps/<a>` of `.mode-a`. Scans:
  cli 148 symbols (140 covered, 8 untranslated), swiftui 268 (252/16), charts 263 (247/16), swiftdata 210 (200/10),
  viewer 241 (235/6); merged 768 (724/44). Per-module rows in `$S/out/<a>.table`, `all.table`.
- Merged `--format diff` vs `bibliotek/selection.yaml` (849 items, not 845): 4 `+`, 95 `-`.
  `+`: `Foundation.CGPoint y` (Styling.swift uses `.y`; the AST scripts missed it → index right),
  `Foundation.NSRange init(_:in:)` (index right), `SwiftUI.App init()` (requirement init, nothing to translate),
  `SwiftUI.DismissAction callAsFunction()` (implicit `dismiss()`; no name spelled). Suggest W07 classify the last
  two as no-rename-needed rather than filtering in scan.
  `-`: 72 are enclosing types of members the apps use only through implicit member syntax (`.title` → `Font`) — the
  AST selection adds them on purpose; 23 others are types appearing only in inferred types/signatures, plus
  `Swift CommandLine` from `viewer/Harness/main.swift`, which no Xcode target compiles (index cannot see it), and
  `CoreGraphics sin(_:)` (index: the call is `Darwin.sin(Double)`, USR `s:6Darwin3sinyS2dF`, absent from Darwin's
  symbol graph → reported `unresolved`). Conclusion: `scan --format yaml` alone cannot regenerate the selection
  (it would drop those 95 and 4 of the 7 `senses`: only 3 carried — the others sit on dropped types). Design
  question for the orchestrator: add enclosing types of used members to scan's yaml?
- audit: Mode C of the apps does not compile yet (cli 8 errors, swiftui 1; W09's work), so SwiftPM writes no app
  units. I made the index with the compiler's indexer over the real Mode C against the built ביבליאָטעק:
  scratch package `$S/mc/tc-<a>` (Mode C from `gikh to-yiddish` → `to-hybrid -o`), `swift build --enable-index-store`
  (fails, but builds the wrappers and their units), then per file
  `xcrun swiftc -index-file -index-file-path <f> <all files> -index-store-path <tc>/.build/out/Products/Debug/index/store -index-unit-output-path /modec-index/<name>.o -module-name app -sdk … -target arm64-apple-macos27.0 -I <tc>/.build/out/Products/Debug -parse-as-library -swift-version 6`.
  TRAP: without a distinct `-index-unit-output-path` per file the units overwrite each other.
  Then `gikh audit --compiled $S/mc/tc-<a> --project $S/mc/<a>`: cli 2 rows (both requirement fallbacks), swiftui 6
  (2 macros, 4 requirements), 0 uncovered (`$S/out/audit-*.txt`).
- Finding for W09: cli's `static let configuration` was translated to a Yiddish name, so the index only shows an
  implicit default `configuration` — the app silently uses ArgumentParser's default; audit cannot see it.
- `lexicon --scan` over the five Mode B outputs: 0 Latin names in 42 files. Missing words from the scan's `words:`:
  45 (aliases antialiased backup blend bound cloud collision comparator coordinate database delta design display
  edges eo era include join maximum migration miter modifiers multi names nanosecond omitting ordinal orientation
  outer parsing plan preset priority quarter replacements single span splits subcommand subsequences transaction
  usage user weekday wrapping); `--suggest` on a scratch copy of the real lexicon: all "no proposal" (dictionary 4 is
  empty), copy unchanged. `--add` on a scratch copy of charts' לעקסיקאן.yaml: collision, missing word, success all
  as specified.
- `gikh scan` first run ~60 s (symbol-graph extraction into `--cache`, 114 MB), later ~6 s.

Traps / why:
- TL §3.2.2 says store depth ≤ 4, but SwiftPM writes `.build/out/Products/Debug/index/store` = depth 5 under
  `.build` (6 under the package). W08.3 failed until I raised it to 6. Design text needs correcting.
- Home module: `String.Encoding.utf8` is declared by Foundation inside `extension String`; the member itself has no
  `swiftExtension`, so namespace must come from the enclosing type's extension (`homeModule(of:)` walks parents by
  path in the same graph module). Matches BG §6.2 / the manifest (`Swift.String.Encoding`).
- Members of underscored protocols (`_ArrayProtocol.filter`) and Clang-imported members (`NSRange(…, in:)`) are not
  in the graphs: fallback uses the type the index records at the same position (initializers) or the `receivedBy`
  relation (`IndexUse.hostTypes`). This made `Swift.Array filter(_:)` covered, as the manifest wraps it.
- Identical occurrences recorded by several units are counted once (dedupe ignoring module).
- Syntactic mode skips `Package.swift`/`Package@swift-*.swift` (W08.1 step 2 failed otherwise: NoteTool fixture
  has a Package.swift).
- A configured module whose interface is a committed `file:` (ArgumentParser) is extracted from that file
  (cwd-relative, i.e. run from repo root) when no `--built` dir has its `.swiftmodule`; if neither, a note on stderr
  and it is skipped (otherwise every non-cli app would exit 2).
- Audit CLI drops initializer calls that spell none of their labels in Mode C (`״קאַפּסל()`, trailing-closure
  `״האַ־קופּע { }`): they are not English in Mode C (otherwise 7 false "wrapped" rows in swiftui).
- `limit.pl` in `$S/scripts/` sends SIGINT after N s (there is no `timeout` on this machine); use it to keep runs under
  the 10-minute tool limit. W08.4 needs ~19 min in total: run `$S/scripts/W08.4-proof.sh` with `W08_4_STEPS=1`, `2`,
  `3` separately (`W08_4_WORK=$S/w084work`). All three passed.
- No spurious build failure occurred (nothing for evidence/spurious/).

Script defects (locked? the W08 scripts are not locked yet; their author fixes them): see
`evidence/W08/implementation-report.md` §3 — (1) absolute `--selection` path in scan.diff golden, (2) `.mode-a`
only under ROOT, (3) to-hybrid smoke needs a committed Mode B app. Fixed copies in `$S/scripts/`
(`diff` them against the originals).

## 4. Choices needing a DECISIONS entry

1. Store search depth 6 (design says 4; SwiftPM layout needs 5–6).
2. Home module via enclosing extension (`homeModule(of:)`).
3. Host-type fallback for unknown USRs (same-position type for inits, `receivedBy` otherwise) before `unresolved`.
4. Identical occurrences from several units counted once.
5. Syntactic scan skips package manifests; skips `*.xcodeproj` dirs and dot dirs.
6. Committed `file:` interface used when no build provides the module; module skipped with a note if none.
7. Audit CLI drops initializer calls that spell no label (`AuditReport.droppingUnspelledInitializers`).
8. `CommonWords` duplicate word → `duplicateSense` with `EntryReference(tier: .candidates, …)` (no dictionary-4 tier).
9. `--suggest` failures as GikhError: unappendable file → `wrongType(<file>:1, entries, list)`; a new tier conflict →
   `duplicateSense(first: canonical, second: suggested)`.
10. `--add` messages not fixed by the design: `cannotAppend` → "<file> cannot be appended to: names is not its last
    top-level key"; project-file label = `<--project as given>/לעקסיקאן.yaml` (bare name for `.`); D-0064 item 4 note
    on stderr `gikh: lexicon --add: note: …`, merge refusal message ends "(D-0054)". Dictionary 2 source text is
    literally `ביבליאטעק (dictionary 2)` (unpointed, as the locked test requires).
11. Syntactic macros (`#macro`) are covered when dictionary 5 has the base name; reason stays `syntactic`.
12. `to-hybrid <file>` (no `-o`) → stdout via a temporary `-o` run, first line dropped (keeps W06's `-o` form).
13. `scan --format yaml` reads `--selection` (for senses) only when `--selection` is given (D-0064 item 2).

## 5. Next steps

Exactly the "Remaining" list in §1, then report and final message (3 lines).

HANDOFF: COMPLETE
