# Handoff: W09 check scripts (checks-w09, lane L1 of docs/w09-test-plan.md)

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w09-checks` (head 880042a, lock 684 files).
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/` (call it $SC). Nothing committed; no jj/git
write; no GUI run; no Examples/ in the workspace. All files below are NEW, unlocked, under
`scripts/examples/` in the workspace. **No `scripts/checks/W09*.sh` wrapper exists yet.**

## 1. Files written (all in `.worktrees/w09-checks/scripts/examples/`)

| File | What it does / asserts | State |
|---|---|---|
| `lib.sh` | sourced by every helper: `export NO_COLOR=1`, `set -u -o pipefail`, ROOT (GIKH_ROOT), MODE_A (GIKH_MODE_A_DIR), app table `app_info` (cli a TextTool, swiftui b RecipeBook, charts c WeatherCharts, swiftdata d Library, viewer e GikhViewer), `w09_init <app>` (WORK mktemp + trap cleanup on EXIT/INT/TERM/HUP, EVID = `$GIKH_EVIDENCE_OUT/<app>` refused if inside the tree, else `$WORK/evidence/<app>`), `require_converted` (prints `NOT CONVERTED: …` and exits 1), `build_gikh` (`swift build -Xswiftc -warnings-as-errors` in ROOT, sets GBIN, GIKH, UMB), `project_copy`, `regen_mode_a <out>` (to-english with a COPY of the project dictionary), `check_disk` (<10 GB refuses), `swift_flags` (SDK, arm64-apple-macosx27.0, -swift-version 6, -I GBIN), `gui_preflight` (Swift snippet: no session / locked / asleep / no Screen Recording -> `NOT RUN: … GUI check …`, exit 1; never works around a lock) | written; exercised indirectly via tcpf.sh |
| `swifttok.py` | independent Swift tokenizer, modes "B" (slashes swapped, `/(` interpolation, markers) and "swift"; follows docs/mode-b-lexer.md §3–§4; asserts it loses no text; `is_latin_letter` (category L* with LATIN in name) | exercised: 0 `other` tokens on all 42 real .gikh (converted at head) and all .mode-a .swift |
| `mode-a.sh <out> [apps]` | regenerates Mode A of converted apps into <out>/<app>/Sources, checks mode-a.sha256, copies the .md files, dictionary, mode-a/project.yml as project.yml, cli Samples + transcript files, viewer Resources/Support/Harness | written, NOT run |
| `tcpf.sh <app> [<ModeC dir>]` | per-file type check: plans frontend jobs with `xcrun swiftc -typecheck -disable-batch-mode … -###` (so plugin paths are the toolchain's), runs each job, prints distinct `<file>:<l>:<c>: error: …` (basename), last line `<app>: N distinct errors`; cli without -parse-as-library like the W07 reviews | exercised: swiftdata at head = 17 errors (equals the design report's baseline) |
| `classify.py` | W09.0 work list: groups errors by §0 causes P1–P13 from message + Mode A line | written, not run |
| `w09-0.sh` | W09.0: per app to-yiddish of original (MODE_A or regenerated from Examples), to-hybrid, tcpf; `gikh bridge --missing-words` empty; index stores via `swiftc -typecheck -index-store-path` (cli: ArgumentParser.swiftmodule copied into the built dir) then ONE `gikh scan <5 projects> --built … --format diff`, no `+ ` line | written, NOT run as a whole. Pieces verified: index store from swiftc -typecheck works (49 s swiftdata); `gikh scan .mode-a/swiftdata --built <that> --format diff` works (2m45 first run, symbol-graph cache in ROOT/.build/gikh); it printed 1 `+` line (SwiftUI.DismissAction callAsFunction()) |
| `checklist.py <app> <Examples/app> <ModeA Sources>` | W09x.1: table rows, required areas per app (regexes in AREAS), locations `<Stem>.gikh:N`, `:N-M`, `:N,M`, bare `:N` continues last file, `project.yml:N` allowed, refuses `.swift` and `Sources/`; line exists; each backticked API name's key (last component of leading dotted name) must be a word token on a cited line of regenerated Mode A, cited line extended over attribute-only lines and over open ( [ (not braces); string-text words count; file/UTI/flag spans skipped (`is_api_name`) | exercised on .mode-a CHECKLISTs sed-converted (`Sources/X.swift`->`X.gikh`): fails today: cli 8, swiftui 9, charts 5, swiftdata 3, viewer 2 problems — real imprecisions for L6 to fix (e.g. `URL` cited at FileLoader:16 but on :12; `.value(_:_:)` rows naming `String`/`Double` that are not written; `NSTextView`, `FileManager` not on cited line). Logs: $SC/cl-<app>.log |
| `build.sh <app> mode-a|mode-b` | xcodegen (paths relative to the spec, so `packages: gikh: path: ../..`) into `.build/xcode`, DerivedData `.build/DerivedData`; mode-a regenerates into `.build/mode-a/` with mode-a/project.yml (+Resources/Support/Samples) and checks the hashes; product path from `-showBuildSettings -json` printed last; refuses a product outside `.build`; R5 resolution failure reported as such | written, NOT run (no xcodebuild was run at all) |
| `check-3.sh <app>` | W09x.3 + 3b exactly per plan §2.2 (0 ambiguous, no warning on stderr, SHA set equality, cmp vs MODE_A when present, mode-a.sha256 == evidence/W09/<app>/mode-a-sources.sha256, 3b to-yiddish+fmt byte-identical, dictionary copy unchanged) | written, NOT run |
| `check-4.sh <app>` | W09x.4 via `xcodegen dump --type json` (no YAML lib in python), Harness for viewer, no hidden/symlink, count ≥ mode-a.sha256 lines, `git ls-files` (skipped with NOTE outside git), no .swift/.xcodeproj outside .build | written, NOT run |
| `latin_scan.py` | W09x.5 scanner: Latin letters in word/pound tokens (incl. interpolations) and comment text (minus leading MARK:/TODO:); strings, numbers, regex exempt; platform names inside availability args exempt (spellings read from keyword table); comment hits end ` (comment)` | exercised informally: 0 hits on the 42 head conversions (A→B always yields Yiddish names) |
| `check-5.sh <app>` | runs negative controls first (Latin name in code; Latin word in comment), scan, `gikh lexicon --scan` on same files, the two must agree on code hits, gikh count 0 | written, NOT run |
| `check-6.sh <app>` | verify (count of verified files == .gikh files outside .build), fmt on a copy is a no-op, viewer `tools/make-keywords.py --check` (interface ASSUMED; L6 writes it) | written, NOT run |
| `check-7.sh <app>` | build.sh mode-b, BUILD SUCCEEDED, SWIFT_TREAT_WARNINGS_AS_ERRORS in spec, `-warnings-as-errors` on compile lines (NOTE if incremental compiled nothing), warning allow-list (W04.4b's), product exists, name has no Latin letter (Q3), every .gikh has a generated .swift with `#sourceLocation(file:"<it>",line:1)` equal to to-hybrid after line 1, ≥1 imports `_…`, tree unchanged, nothing outside .build | written, NOT run |
| `fallbacks.py` + `check-10.sh <app>` | W09x.10: to-hybrid `--fallback-report` (fails today: P12 not implemented — the right reason); Mode C == build's if DerivedData exists else NOTE; report rows 7 tab fields, known classes, task file kind fallback, untranslated 0, hidden-English cross-check by multiset (stem, .gikh line, english token) against my tokenizer minus keyword-table English, strings, comments, #sourceLocation, imports, `_`, `_GikhImplicitImports.swift`; PROGRESS.md table between `<!-- W09-fallbacks:begin/end -->`, header `| App | <13 classes> |`, cell `occ/distinct` | written, NOT run (I was here) |
| `sil_parity.py resolution|witness <A dir> <A.sil> <C dir> <C.sil> <out> [min]` | W09x.11/12 (see §3) | **exercised and proven**, see §3 |

Not started: `check-1.sh`, `check-2.sh`, `check-8.sh`, `check-9.sh`, `check-11.sh`, `check-12.sh` (shell
wrappers around checklist.py / sil_parity.py), `launch-with-document.sh`, `scripts/examples/ui/` (AX/CGEvent
helper + screens.tsv driver), cli `transcript` comparison for W09a.8 with derived-name substitution, all
`scripts/checks/W09*.sh` wrappers, the sha256 file, the report.

## 2. The throwaway tree

- `$SC/root`: `rsync -a --exclude .jj --exclude .git --exclude .build <workspace>/ $SC/root/`, then
  `NO_COLOR=1 swift build -Xswiftc -warnings-as-errors` in it (2 min, .build 841 MB). Products:
  `$SC/root/.build/out/Products/Debug` (gikh, wrapper modules, ArgumentParser.swiftmodule).
- `$SC/root/Examples/<app>/Sources`: `gikh to-yiddish /Users/yankee/Documents/Projects/gikh/.mode-a/<app>/Sources -o Examples/<app>/Sources --project Examples/<app> --module <M>` (dictionary copied first from .mode-a when present) then `gikh fmt`. CHECKLIST.md = sed-converted .mode-a one; project.yml = the MODE A one copied (placeholder! not a Mode B spec); swiftdata has empty mode-a.sha256 placeholder. Not a git repo yet (`git init` + commit there for W09x.4's ls-files step).
- `$SC/mini/{cli,swiftui}/Sources`: two tiny Mode A apps that compile in Mode C at head:
  cli/Tool.swift = `AsyncParsableCommand` with `static let configuration = CommandConfiguration()` and
  `enum Speed: String, ExpressibleByArgument` with explicit `init?(argument:)`; swiftui/Greeting.swift =
  `Text("a").overlay(Color.red)` (task 0110 H1). `$SC/mini/out-<app>/{b,c}` = to-yiddish / to-hybrid +
  implicit-imports. SIL: `$SC/mini/{cli,ui}-{A,C}.sil`. SIL of the five real Mode A apps: `$SC/<app>-A.sil`.
- SIL command: `xcrun swiftc -emit-sil -sdk $SDK -target arm64-apple-macosx27.0 -swift-version 6 -I $GBIN -module-name App -parse-as-library -g -Xllvm -sil-print-debuginfo -wmo *.swift -o X.sil` (4 s per app).
- Disk: 14–16 GB free during my run; I did no xcodebuild. Delete $SC/root/.build when done.

## 3. Choices the plan does not fix (with reasons)

1. **Naming:** one shared helper per check number `scripts/examples/check-<n>.sh <app>` (W09.0: `w09-0.sh`);
   the 60 ids are thin wrappers `scripts/checks/W09<x>.<n>.sh` (line 2 `# name: …`, line 3 `# GUI check: …`
   where applicable) that `exec bash "$(dirname "$0")/../examples/check-<n>.sh" <app>` — helpers taken next to
   the wrapper (same tree), data from GIKH_ROOT. Per-app files because §2.0 rule 4 joins each app's checks
   separately. 3b lives inside W09x.3 (one id). Generate the wrappers with a throwaway script; commit the files.
2. **check.sh order is lexicographic** (W09d.1, .10, .11, .12, .2 …): .10 must not rely on .7 having run;
   it compares with DerivedData only if present, else relies on W09x.7's own build==to-hybrid check (transitive).
3. **W09x.11/.12 observe resolution through canonical SIL, not -dump-ast or the index.** All library wrappers are
   `@_transparent` (checked: every accessor/func/init in Sources/ביבליאָטעק), so mandatory inlining replaces a
   wrapper call with the original declaration it forwards to, located at the call site. No manifest mapping
   needed. App names are matched by token-aligning Mode A and Mode C line by line (difflib on token shapes)
   into union-find classes, applied to demangled symbols (`swift-demangle --compact`) and `#Decl.refs`.
   .11: per (stem, line) multiset of referenced decls, excluding `loc *` (compiler-generated: thunks) and
   default-argument generators (wrappers redeclare defaults) — both counted. .12: every `sil_witness_table … module App`
   entry; witness = first function_ref of the thunk; app witnesses keyed by the callee's sil_scope line (macro
   buffers `@__swiftmacro_…` keyed by their demangled, normalized name); quoted `@_opaqueReturnTypeOf("$s…")` demangled.
   **Proof:** mini cli: .12 FAILS naming both silent defects — `ParsableCommand.configuration.getter` witnessed by
   `App.Tool.configuration` at Tool:5 in A but by the `ParsableCommand` extension default in C; `ExpressibleByArgument.init(argument:)`
   by `App.Speed.init(argument:)` Tool:16 in A but by the RawRepresentable extension in C; .11 PASSES (17 refs). Mini swiftui:
   .11 FAILS at Greeting:14 (`overlay(_:ignoresSafeAreaEdges:)` vs `overlay(_:alignment:)` + `Alignment.center`); .12 PASSES.
   Real apps, Mode A vs itself: refs compared cli 1164, swiftui 1171, charts 1569, swiftdata 1278, viewer 1540; witness entries
   261/137/143/135/77. Alignment of real Mode A vs head Mode C: 990–1534 pairs, 7–10 lines with differing shapes, 0 merged
   English classes. Proposed floors: 1000 refs per app, 50 witness entries. Real Mode C does not compile at head, so .11/.12
   on the real apps fail today with "Mode C does not compile" — the right reason.
4. **GUI:** GUI ids = W09{b,c,d,e}.8, .9, and .2 only with GIKH_REBUILD=1 (default .2 checks committed evidence, no screen).
   W09a.2/.8/.9 are not GUI (transcript). Existing GUI checks have no skip switch; the orchestrator leaves them out of
   non-GUI runs. Mine add line 3 `# GUI check:` and call `gui_preflight`, which prints `NOT RUN: …` and FAILS (never passes).
   Evidence goes to GIKH_EVIDENCE_OUT (refused inside the tree), path printed.
5. W09x.1 rule details (attribute/bracket extension, string words, skipped non-API spans) are my loosening of "on one of the
   cited lines"; the area regexes per app (viewer "opening .gikh files" = `document type|FileDocument|open`, "tiled" = `til(ing|ed|e)`;
   charts kinds = the eight marks of today's CHECKLIST).
6. W09x.10 compares report rows to Latin tokens by (stem, .gikh line, english TOKEN), not column, and requires `english` to be the
   token text (P12's format is not fixed yet). Table format in PROGRESS.md defined by me (see fallbacks.py header).
7. W09x.5 also exempts platform names in availability args (D-0070 items 3, 5); no app uses them today.
8. W09.0 builds index stores with `swiftc -typecheck -index-store-path` in $WORK (Examples/ does not exist then), not xcodebuild.

## 4. Traps

- The Write/Edit tools turn `\uXXXX` inside written text into the literal character (invisible markers ended up literal in
  swifttok.py; fixed with a python rewrite using chr(92)). Write escapes via python or bash printf bytes.
- Python `\w` does not match Hebrew points (Mn): never split Yiddish identifiers with regex `\w`; use swifttok.word_char.
- Mode C SIL locs name the absolute .gikh path (#sourceLocation), Mode A the relative .swift: compare by stem.
- Private discriminators `in _<32 hex>` and `(extension in <module>):` are stripped/normalized.
- `gikh scan` first run 2m45 (symbol graphs cached under ROOT/.build/gikh/symbolgraphs); `.mode-a/cli/.build` holds an
  ArgumentParser checkout with .swift files — check whether scan of `.mode-a/cli` picks those up.
- `to-yiddish --project <dir>` appends missing names to the dictionary: always pass a copy (lib.sh does).
- Head conversions have 0 Latin names in Mode B, so W09x.5 PASSES on them today; failures show only in Mode C (W09.0).
- I wrote two stray files in /tmp (x-scan.*) and deleted them.

## 5. Next steps

1. Finish and run `check-10.sh` against $SC/root (expect: fails on `--fallback-report` unknown). Test fallbacks.py with a
   hand-made report TSV + PROGRESS.md table (good, and broken: hidden token, wrong count, unknown class, non-fallback task).
2. Write `check-11.sh`/`check-12.sh`: regen Mode A ($WORK/a), to-hybrid + implicit-imports ($WORK/c), emit SIL for both (fail
   with "Mode C does not compile: <first error>" otherwise), run sil_parity.py with floors; evidence resolution-parity.txt / witnesses.txt.
   Re-run the mini proofs through them (put mini apps as $SC/root/Examples/{cli,swiftui} with mode-a.sha256 and a project.yml).
3. Write `check-1.sh` (build_gikh, regen, checklist.py, evidence checklist.log), `check-2.sh` (evidence rules of §2.2 W09x.2,
   GIKH_REBUILD=1 path using build.sh mode-a + gui_preflight + scripts/launch-app.sh), `check-8.sh` (cli transcript: run
   Examples/cli/transcript.sh on the built executable from a scratch copy of Samples, cmp with expected-transcript.txt, plus the
   derived-name substitution of the English transcript; b–e GUI: launch-app.sh / launch-with-document.sh, crash reports check),
   `check-9.sh` (cli: transcript has --help of root and each subcommand; b–e GUI: screens.tsv rows == SCREENS.md rows, UI helper).
4. `launch-with-document.sh` (copy launch-app.sh's logic, `open -a App file`), `scripts/examples/ui/` Swift helper (CGWindowList,
   AXUIElement click/type, CGEvent drag, `screencapture -l<id> -o`) — written, never run (no GUI allowed).
5. Write a real Mode B project.yml for the scratch apps (gikh path ../.., product ביבליאָטעק, plugin GikhPlugin,
   EXCLUDED_SOURCE_FILE_NAMES "*.gikh", Yiddish target names) and real mode-a.sha256 (`cd .mode-a/<app>/Sources && shasum -a 256 *.swift`);
   `git init` $SC/root; run .3, .4, .5, .6 (good runs) and broken variants: hand-edited .gikh (3b), stale hash (3), .swift in
   Sources (4), English name / comment (5), unformatted file (6), missing CHECKLIST area (1). One xcodebuild only if df > 10 GB.
6. Generate the 60 wrappers + `scripts/checks/W09.0.sh`; run W09.0 once (expect 134 errors grouped).
7. `shasum -a 256` of every new file -> `evidence/W09/checks-before-lock.sha256`; complete `evidence/W09/checks-report.md`.

HANDOFF: COMPLETE
