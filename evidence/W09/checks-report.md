# W09 check scripts: report (lane L1 of docs/w09-test-plan.md)

Authors: checks-w09 (claude-opus-5-5, retired for context size; braindump `evidence/handoffs/checks-w09.md`
in the main checkout) and checks-w09b (claude-opus-5-5), who took the job over, judged and fixed the
earlier files, wrote the rest, and ran everything below.

Workspace `.worktrees/w09-checks` (head 880042a, not moved). Scratch `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09`
(`$SC`; the predecessor's, handed over). Nothing committed; no jj/git write in the repository; no
`Examples/` in the workspace; no GUI check run against a converted app; no app launched.

## 1. Files (all new; no existing file was edited)

**Wrappers, `scripts/checks/` (61):** `W09.0.sh` and `W09<x>.<n>.sh`, x = a…e, n = 1…12. Line 2
`# name: …`; line 3 `# GUI check: …` for W09{b,c,d,e}.8 and .9 (and, worded "only with
GIKH_REBUILD=1", for W09{b,c,d,e}.2); `export NO_COLOR=1`; then
`exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-<n>.sh" <app>` (W09.0: `w09-0.sh`).
Helpers come from the wrapper's own tree; the data from `GIKH_ROOT`.

**Helpers, `scripts/examples/`** (every `.sh` has line 2 `# name: …` and exports `NO_COLOR=1`; every
`.py` has line 2 `# name: …`):

| File | Role |
|---|---|
| `lib.sh` | sourced by all: `NO_COLOR=1`, `set -u -o pipefail`; `ROOT` = GIKH_ROOT; `MODE_A` = GIKH_MODE_A_DIR (default `.mode-a`); app table; `w09_init` (mktemp WORK removed by an EXIT trap; INT/TERM/HUP exit through it; evidence in `GIKH_EVIDENCE_OUT/<app>`, refused *before anything is created* when inside the tree, else `$WORK/evidence/<app>`); `require_converted` (`NOT CONVERTED: …`, exit 1); `build_gikh` (swift build of the tree checked, never a stale binary); `regen_mode_a`; `project_copy` (a command given `--project` only sees a copy); `check_disk` (< 10 GB refuses a build); `swift_flags`; `gui_preflight` |
| `swifttok.py` | independent tokenizer, Mode B and Swift, asserts it loses no text |
| `mode-a.sh <out> [apps]` | §2.1; output dir inside the tree refused before creation |
| `build.sh <app> mode-a\|mode-b` | §2.1; everything under `Examples/<app>/.build`; product path last; rebases local package paths (finding F1) |
| `tcpf.sh`, `classify.py`, `w09-0.sh` | W09.0 |
| `check-1.sh` + `checklist.py` | W09x.1 |
| `check-2.sh` | W09x.2 |
| `check-3.sh` | W09x.3 and 3b |
| `check-4.sh` | W09x.4 |
| `check-5.sh` + `latin_scan.py` | W09x.5 |
| `check-6.sh` | W09x.6 |
| `check-7.sh` | W09x.7 |
| `check-8.sh` + `transcript_names.py` | W09x.8 |
| `check-9.sh` | W09x.9 |
| `launch-with-document.sh` | §2.1: runs a temporary copy of the locked `scripts/launch-app.sh` whose single `open -n "$APP"` line (checked to occur exactly once) becomes `open -n -a "$APP" <document>` |
| `ui/ui.swift` | Q17 helper: `trusted`, `window`, `shot`, `click-row`, `right-click-row`, `click-button`, `key`, `type`, `drag`, `long-press`, `click-at` |
| `check-10.sh` + `fallbacks.py` | W09x.10 |
| `parity.sh`, `check-11.sh`, `check-12.sh`, `sil_parity.py` | W09x.11, W09x.12 |

## 2. What each check asserts

Each helper's header states it point by point against §2.2; summary:

- **W09.0** (`w09-0.sh`): per app, to-yiddish of the original (`${GIKH_MODE_A_DIR:-.mode-a}/<app>`, or
  Mode A regenerated from a converted `Examples/<app>`), to-hybrid, per-file type check (`tcpf.sh`) with
  0 errors, else the errors grouped by P-item; `gikh bridge --missing-words` empty; one `gikh scan` of the
  five apps (index stores from `swiftc -typecheck -index-store-path`) `--format diff` with no `+ ` line.
- **x.1**: CHECKLIST.md table; every design area has a row (names fixed in `checklist.py`); every row
  cites a location `<Stem>.gikh:N` (`:N-M`, `:N,M`, bare `:N` continues the file), `.swift` and folders
  refused, file exists under Sources/ (viewer: also Harness/) and has the line; every backticked API
  name is a token on a cited line of the regenerated Mode A.
- **x.2**: `evidence/W09/<app>/mode-a-build.log` has `** BUILD SUCCEEDED **`, a Swift compile step (a
  full log, not a tail), no `.swift:N:N: warning|error`, no `warning:` but W04.4b's allowed note; a:
  `mode-a-transcript.txt` cmp `Examples/cli/mode-a/expected-transcript.txt`; b–e: `mode-a-launch.log`
  says "still running after 10s", `mode-a-main.png` is a PNG ≥ 100×100 with ≥ 8 sampled colours;
  `mode-a-sources.sha256` cmp `Examples/<app>/mode-a.sha256`. `GIKH_REBUILD=1`: build.sh mode-a,
  the hashes again, then a: `mode-a/run-transcript.sh <exe>` output cmp the expected; b–e (GUI):
  `gui_preflight` first, then launch-app.sh with a screenshot.
- **x.3**: to-english exit 0, `0 ambiguous places`, no line containing "warning" on stderr; the file
  set equals `mode-a.sha256` and every hash matches; cmp with `${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources`
  when present; `mode-a.sha256` cmp the evidence's `mode-a-sources.sha256`; 3b: to-yiddish (dictionary
  copy) + fmt gives the committed `.gikh` byte for byte, file set equal, dictionary copy unchanged.
- **x.4**: source dirs from `xcodegen dump` (non-resource `sources:`; viewer + Harness/): only regular
  `.gikh` files, no hidden file, no symlink, count ≥ lines of `mode-a.sha256`; `git ls-files
  Examples/<app>` has no `.swift` (a NOTE outside git); no `.swift`/`.xcodeproj` under Examples/ outside `.build/`.
- **x.5**: negative controls first (a Latin name in code, a Latin word in a comment, both must hit);
  `latin_scan.py` over the x.4 file list (viewer Samples/ excluded, Q16); exempt: strings, numbers,
  regex literals, a leading `MARK:`/`TODO:`, platform names in availability arguments (D-0070); hits
  printed `file:line:col: token`; `gikh lexicon --scan` on the same files must agree hit for hit and
  report 0.
- **x.6**: `gikh verify Examples/<app>` exit 0, "no problems", the count it verified equals every
  `.gikh` under the app outside `.build`; `gikh fmt` of a copy changes no byte; viewer:
  `python3 -I Examples/viewer/tools/make-keywords.py --check` exit 0.
- **x.7**: project sets `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES`; build.sh mode-b succeeds, `** BUILD
  SUCCEEDED **`, `-warnings-as-errors` on compile lines (a NOTE if an incremental build compiled
  nothing), no `warning:` but the allowed note; product exists (cli: an executable, b–e: a `.app`) and
  its name has no Latin letter (Q3); for every `.gikh` a generated `.swift` under DerivedData starts with
  its `#sourceLocation` and equals to-hybrid after line 1, ≥ 1 imports a wrapper module; the app's tree
  unchanged; nothing outside `.build/`.
- **x.8**: a: build.sh mode-b, `transcript.sh <exe>` run in a scratch dir holding a fresh copy of
  `Samples/`, output cmp `expected-transcript.txt`, then `transcript_names.py` (Q19, §4 item 9).
  b–e (GUI): `gui_preflight`, build, launch-app.sh 10 s (viewer: launch-with-document.sh with
  `Samples/בײַשפּיל/מאָדעל/״ליסטע.gikh`), no new crash report naming the executable in
  `~/Library/Logs/DiagnosticReports`.
- **x.9**: a: the transcript (as in .8) equals the expected one and contains `$ <tool> --help` and
  `$ <tool> <sub> --help` for every subcommand its root help lists under SUBCOMMANDS. b–e: without the
  screen, `screens.tsv` covers SCREENS.md exactly (§4 item 11); then (GUI) `gui_preflight`, the UI
  helper compiled into WORK and `ui trusted` (Accessibility), one launch, rows in order, a window
  screenshot per row `screens/NN-<slug>.png` ≥ 100×100 and differing from the previous unless `same`;
  `manual` rows fail until the user's PNG is in `evidence/W09/<app>/screens/` or the evidence dir.
- **x.10**: to-hybrid `--fallback-report` (P12); its Mode C equals the build's when a DerivedData is
  there (else a NOTE: x.7 carries it); report rows of 7 TSV fields, known class, task file with
  `kind = "fallback"`; per class occurrences/distinct; `untranslated` 0; nothing hidden (every Latin
  token of Mode C outside the keyword table read from the tool, strings, comments, `#sourceLocation`,
  literals, `_`, import lines, `_GikhImplicitImports.swift` has a row, and every row a token); the
  PROGRESS.md table row equals the counts.
- **x.11 / x.12** (`parity.sh`): Mode A regenerated, Mode C = to-hybrid + implicit-imports, both to
  canonical SIL (`-emit-sil -wmo -g -Xllvm -sil-print-debuginfo`, module App); "Mode A does not
  compile" / "Mode C does not compile (N errors …)" if not; `sil_parity.py resolution` (per source line
  the multiset of referenced declarations, app names matched by token alignment, wrappers inlined since
  all are `@_transparent`) or `witness` (every witness-table entry of the app module witnessed by the
  same declaration, app witnesses identified by line and name). Floors: 1000 references, 50 entries.

## 3. How it was exercised, and the results

**Throwaway tree.** `$SC/root`: rsync of the workspace without `.jj`, `.git`, `.build`; `swift build
-Xswiftc -warnings-as-errors` there; `git init` and scratch commits (so W09x.4's `git ls-files` runs and
every run can be followed by `git status --porcelain --ignored`). The checks always ran from the
workspace (`bash scripts/checks/<id>.sh`) with `GIKH_ROOT=$SC/root`, so the helpers under test are the
workspace's. `Examples/` there held, at different times:

- **real apps**: the final `.mode-a/<app>` of the main checkout (head ac6a6c89, D-0089 sources)
  converted with the workspace's tool (to-yiddish + fmt), `mode-a.sha256` written with `shasum -a 256
  Sources/*.swift` (byte-identical to main's `evidence/W09/<app>/mode-a-sources.sha256` for swiftui,
  charts, swiftdata, viewer; main has none for cli), CHECKLIST.md = the `.mode-a` one with
  `Sources/X.swift` rewritten to `X.gikh`, `project.yml` = the **Mode A spec** (a placeholder: no Mode B
  spec exists yet, so their W09x.7 runs mean nothing);
- **mini1 cli**: `AsyncParsableCommand` with `static let configuration = CommandConfiguration()` and
  `enum Speed: String, ExpressibleByArgument` with an explicit `init?(argument:)` (the design report's
  two silent defects), a project dictionary for the two cases, a real Mode B `project.yml` (tool);
- **mini swiftui**: `Text("a").overlay(Color.red)` (task 0110 H1), real Mode B `project.yml`
  (`packages: gikh: path: ../..`, product ביבליאָטעק, plugin GikhPlugin, `EXCLUDED_SOURCE_FILE_NAMES:
  "*.gikh"`, Yiddish target ״ערשטער־אַפּ);
- **mini2 cli** (`$SC/cli-mini2`, `$SC/mini2`): a root command with two subcommands, `-t/--top`, a flag,
  JSON output, an enum argument, for the transcript logic.

All logs are in `$SC/runs/` (`sweep.txt`, `sweep2.txt`, `final.txt` and one log per run).

### 3.1 Final runs of the final scripts (`$SC/runs/final.txt`; minis; tree unchanged after every run)

```
W09a.1   good                   PASS  W09a.1: Examples/cli/CHECKLIST.md covers every area, and every location holds the names it cites
W09a.1   stale-line             FAIL  1 problems in Examples/cli/CHECKLIST.md; first: CHECKLIST.md line 6: `CommandConfiguration` (name CommandConfiguration) is on none of the row's cited lines in the regenerated Mode A (Tool.gikh:4)
W09a.1   missing-area           FAIL  1 problems in Examples/cli/CHECKLIST.md; first: the area 'networking' of the design has no row in CHECKLIST.md
W09a.3   good                   PASS  W09a.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings) and to-yiddish gives the committed .gikh back
W09a.3   hand-edit              FAIL  3b: Examples/cli/Sources/Tool.gikh is not what the transpiler writes (a hand edit, or a lexicon or library change since conversion: convert again, §1.4)
W09a.3   stale-hash             FAIL  1 of 1 regenerated files differ from mode-a.sha256 (first: Tool.swift)
W09a.4   good                   PASS  W09a.4: Examples/cli's source directories hold only .gikh files
W09a.4   swift-in-sources       FAIL  Examples/cli: 1 problems in the source directories; first: not a .gikh file: Sources/Tool.swift
W09a.5   good                   PASS  W09a.5: no Latin letter in the code or comments of Examples/cli's 1 .gikh files; gikh lexicon --scan agrees
W09a.5   latin-comment          FAIL  the English scan of Examples/cli finds Latin letters: 1 Latin-letter tokens in 1 files (first: Sources/Tool.gikh:24:10: note (comment))
W09a.6   good                   PASS  W09a.6: gikh verify passes on all 1 .gikh files of Examples/cli and fmt is a no-op
W09a.11  mini-floor5            PASS  W09a.11: every reference of Examples/cli's Mode C reaches the declaration Mode A's reaches, line by line
W09a.12  mini-floor5            FAIL  W09a.12: 2 requirements are witnessed differently in Mode C; first: Speed: ExpressibleByArgument: protocol witness for ArgumentParser.ExpressibleByArgument.init(argument: Swift.String) -> A? is witnessed by app Tool:16 App.Speed.init(argument: Swift.String) -> …
W09a.11  default-floor          FAIL  W09a.11: only 17 references were compared, fewer than the floor 1000 (did the SIL carry locations?)
W09b.11  mini-floor5            FAIL  W09b.11: 1 source lines resolve to other declarations in Mode C than in Mode A; first: Greeting:14 resolves differently (Mode A: (extension):SwiftUI.View.overlay<A where A1: SwiftUI.ShapeStyle>(_: A1, ignoresSafeAreaEdges: SwiftUI.Edge.Set) -> some; Mode C: (e…
W09b.12  mini-floor5            PASS  W09b.12: every protocol requirement of Examples/swiftui is witnessed in Mode C by the declaration that witnesses it in Mode A
W09b.7   good                   PASS  W09b.7: xcodebuild with warnings as errors built ״ערשטער־אַפּ.app from Examples/swiftui's .gikh files, with no stray warning
```

The hand edit is the plan's case: `״גיכקײט` → its listed variant `״גיכקייט`, which to-english still
reads as `Speed`: W09x.3 passes its hash and `cmp` steps and only 3b fails.

**W09x.12 on the design report's two silent defects** (mini1, `witnesses.txt`):

```
Mode A: protocol witness for ArgumentParser.ExpressibleByArgument.init(argument: Swift.String) -> A?  <-  app Tool:16 App.Speed.init(argument: Swift.String) -> App.Speed?
Mode C: protocol witness for ArgumentParser.ExpressibleByArgument.init(argument: Swift.String) -> A?  <-  outside (extension):Swift.RawRepresentable< where A: ArgumentParser.ExpressibleByArgument, …
Mode A: protocol witness for static ArgumentParser.ParsableCommand.configuration.getter : …  <-  app Tool:5 static App.Tool.configuration.getter : ArgumentParser.CommandConfiguration
Mode C: protocol witness for static ArgumentParser.ParsableCommand.configuration.getter : …  <-  outside static (extension):ArgumentParser.ParsableCommand.configuration.getter : …
```

The first is the requirement argument label (`init?(אַרגומענט:)` is not `init?(argument:)`, so the
RawRepresentable default witnesses it); the second is `static let configuration` reached through
`AsyncParsableCommand` (the default configuration). Both compile: W09a.7 **passed** on mini1 (sweep 1,
xcodebuild 236 s), and W09a.11 passes on it too. **W09x.11** on H1 (mini swiftui) fails at Greeting:14
with `overlay(_:ignoresSafeAreaEdges:)` in Mode A and `overlay(_:alignment:)` + `Alignment.center` in
Mode C, while W09b.7 and W09b.12 pass. So each parity check catches what the other and the build miss.

### 3.2 Earlier runs (same logic; `$SC/runs/`)

- **W09x.7** broken (mini swiftui, incremental builds): no `SWIFT_TREAT_WARNINGS_AS_ERRORS` → "does not
  set SWIFT_TREAT_WARNINGS_AS_ERRORS: YES"; `EXCLUDED_SOURCE_FILE_NAMES` removed → fails on `warning: no
  rule to process file '…/Greeting.gikh'` (D-0031); product renamed `FirstApp` → "the product name has
  Latin letters (Q3)"; a stray `Examples/swiftui/Stray.swift` → "Examples/ holds .swift or .xcodeproj
  outside .build/ after the build (W04.6)". W09b.4 passed after a build (`.build` ignored).
- **W09x.2** (evidence in scratch; the Mode B build log stood in for a full log; a generated 200×150
  PNG): good PASS; a tail without compile lines → "not a full xcodebuild log (a tail?)"; an added
  `Greeting.swift:3:5: warning:` → fails; 80×60 PNG → "smaller than 100x100"; launch log without
  "still running after 10s" → fails; evidence hash differing → "the evidence is of another original".
- **W09x.3**: evidence hash of another original → "the committed .gikh is not the original that was
  seen running"; with `GIKH_MODE_A_DIR` at the originals, `cmp` ran ("1 files cmp-identical"). Against
  the main checkout's `.mode-a` while it was being changed (08:45 → 09:08), it failed with "to-english
  of LibraryApp.swift differs from the original" although the hashes matched the earlier snapshot:
  the `cmp` step catches an original changed after conversion.
- **W09x.4**: hidden file, symlink, and a `.swift` tracked in git elsewhere under `Examples/cli` → each
  fails with its own line.
- **W09x.5**: an Examples/cli converted without the project dictionary (`fast`, `slow` stay English):
  both scanners report the same 4 hits at the same columns ("the two scans agree on 4 code hits"),
  then "gikh lexicon --scan reports untranslated names". (Fixed on the way: `gikh lexicon --scan`
  exits non-zero when it finds names; the check took that for a crash.)
- **W09x.6**: a line with its markers removed → "bidi markers here are none; gikh fmt writes ⟨RLM⟩".
  I could not make the fmt-no-op step fail alone: every fmt difference I tried is also a verify problem,
  and a doubled space inside a line is accepted by both.
- **W09x.10**: today it fails with "gikh to-hybrid does not accept --fallback-report yet (P12 is not
  implemented)" (the right reason). `fallbacks.py` alone, on mini1's Mode C with hand-made reports and
  PROGRESS tables: good (`run` requirement + `main` attribute) PASS; row missing → "1 Latin tokens in
  Mode C have no report row (hidden English names); first: Tool:3: main"; wrong count → "PROGRESS.md
  W09-fallbacks, cli, attribute: '2/1', but this run counts 1/1"; class `requirment` → "unknown fallback
  class"; task 0002 → "has kind = 'chore', not \"fallback\""; an `untranslated` row → fails.
- **W09a.8 Q19 logic** (`transcript_names.py`, mini2): the English transcript from the Mode A binary
  (swiftc + ArgumentParser.o) and a Yiddish transcript I wrote by hand from the Mode B names (help
  columns re-padded, JSON keys in their Yiddish sort order): PASS ("1 blocks of JSON output are equal as
  JSON values … equals the English one with the 20 derived names replaced (149 words compared)");
  `HELLO`→`Hello` FAIL; `--top <top>` left English FAIL; a JSON value changed FAIL; an extra output line
  FAIL. Against the real cli (head conversion) it derives 17 replacements (`--top`→`--שפּיץ`,
  `--excerpt-length`→`--אויסצוג־לענג`, `"characterCount"`→`"אות־צאָל"`, `sentence`→`זאַץ` …) and
  touches no data word (`reports.json`, `folder`, `file://`, page text stay).
- **W09a.9 logic** (its embedded script): mini2's transcript PASS ("--help of the root command and of
  its 2 subcommands"); one subcommand's help removed → FAIL; the real cli's English transcript → "has no
  '$ texttool --help'".
- **W09x.9 coverage** (embedded script, no screen): a 14-row `screens.tsv` for swiftui's SCREENS.md
  PASS; a row missing, an extra row, an unknown verb, a `drag` with one point → each FAIL.
- **launch-with-document.sh**: its rewrite step alone (no launch): the copy of `launch-app.sh` differs in
  exactly line 94 and passes `bash -n`.
- **ui/ui.swift**: compiled with `swiftc -swift-version 6 -warnings-as-errors` (binary deleted); never run.
- **mode-a.sh**: all five apps regenerated, every hash matched; an output dir inside the tree refused
  without creating it (it used to create it first: fixed, and the same in `lib.sh` for
  GIKH_EVIDENCE_OUT).

### 3.3 The real apps (final `.mode-a`, `$SC/runs/sweep2.txt`)

```
W09.0     FAIL 1096s  W09.0 failed (7 failures; 138 type-check errors in all); first: cli: 45 type-check errors in Mode C (…)
W09a.1    FAIL    8s  8 problems in Examples/cli/CHECKLIST.md; first: … `URL` (name URL) is on none of the row's cited lines …
W09a.3    FAIL    6s  evidence/W09/cli/mode-a-sources.sha256 does not exist: the W09a.2 evidence run … is missing (§1.4)
W09b.1    FAIL    7s  121 problems in Examples/swiftui/CHECKLIST.md; first: CHECKLIST.md line 7: location 'ContentView.swift:3' is still written .swift
W09b.3    PASS   12s  (and W09c.3, W09d.3, W09e.3 PASS: to-english reproduces the final originals and 3b gives the .gikh back)
W09b.5    FAIL    7s  gikh lexicon --scan reports untranslated names in Examples/swiftui: 2 untranslated names (2 distinct) in 1 of 8 files
W09c.1    FAIL   14s  6 problems … `String` (name String) is on none of the row's cited lines … (TrendsScreen.gikh:73)
W09d.1    FAIL   10s  4 problems … `LIBRARY_IN_MEMORY` … (LibraryStore.gikh:28,34,35,37)
W09e.1    FAIL   11s  6 problems … `DocumentGroup` is on none of the row's cited lines … (CodeViewerApp.gikh:8, …)
W09e.4    FAIL    0s  … the source path Harness of target (harness, in no target) is not a directory
W09e.6    FAIL    6s  Examples/viewer/tools/make-keywords.py does not exist (E1)
W09d.11   FAIL   14s  Mode C does not compile (18 errors; W09.0 and W09d.7 say more): …BookDetailView.gikh:8:25: error: no exact matches in call to initializer
W09{a,b,c,d}.4, a.5, {a,b,c,d}.6 PASS; x.2 FAIL "mode-a-build.log does not exist"; c/d/e.5 FAIL as b.5
```

All of these fail for the right reason: P1–P13 are not merged (W09.0: 45/23/38/18/14 errors, as the
plan's baseline 134 plus D-0089's `UserDefaults` lines), the workspace's lexicon has no words for
`UserDefaults` (`user`, `defaults`), the checklists are not yet rewritten (L6), the Harness and
make-keywords.py do not exist yet, there is no full Mode A build log in evidence. W09x.7 on the real
apps used the Mode A spec as a placeholder and is meaningless. Sweep 1 (all 61 non-GUI wrappers, the
earlier snapshot) had no tree change after any run.

## 4. Choices the plan does not fix (for DECISIONS.md)

1. **Layout of the scripts**: one helper per check number, thin per-app wrappers (§1). W09x.3b lives
   in W09x.3. The wrappers find their helpers beside themselves, the data under GIKH_ROOT.
2. **W09x.11/.12 read canonical SIL**, not `-dump-ast` plus `bibliotek/manifest.yaml` (§2.2's
   wording). Every wrapper is `@_transparent`, so mandatory inlining puts the original declaration at
   the call site; no mapping table can be wrong. App names are matched by aligning A and C token by
   token. **Floors** 1000 references and 50 witness entries per app (Mode A against itself: references
   1164/1171/1569/1278/1540, entries 261/137/143/135/77 for a…e); the plan's W07.8 numbers count
   `-dump-ast` references and do not apply. `W09_PARITY_FLOOR` lowers the floor for self-tests and says
   so on a NOTE line.
3. **GUI**: W09{b,c,d,e}.8 and .9 always, W09{b,c,d,e}.2 only with `GIKH_REBUILD=1`. `gui_preflight`
   fails `NOT RUN: …` on: no session, `ioreg -n Root -d1 | grep -c CGSSessionScreenIsLocked` ≠ 0, a
   locked or asleep screen, no Screen Recording; W09x.9 also on no Accessibility. With `GIKH_GUI_LOCK`
   set (the GUI queue's lock directory, e.g. `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/gui.lock`) the
   check takes it with `mkdir`, fails `NOT RUN` if it is held, and `rmdir`s it on every exit path;
   unset, no lock is taken (a user's own run). GUI checks need the orchestrator to set it.
4. **Never a file panel in a screenshot** (the lead's rule of today): every viewer launch (x.2
   rebuild, x.8, x.9) opens `מאָדעל/״ליסטע.gikh` from a copy of `Samples/בײַשפּיל` in the check's
   temporary directory (refused if that is under `~/Documents`); `ui shot` refuses while the app shows
   any window that is not a standard window or has a sheet. The locked `launch-app.sh`'s own screenshot
   (x.2 rebuild of b–d) has no such guard; those apps show no panel at launch. Screenshots are looked
   at before they are committed (said in the scripts' headers).
5. **`mode-a.sha256` path form**: the plan says paths relative to `Sources/`; the evidence runs on main
   write `Sources/X.swift`. W09x.3 requires the two files byte-identical, so the checks read both forms
   (`sha_check` in lib.sh, check-3's parser); the committed file must then be the evidence file.
6. **build.sh rebases local package paths** (finding F1): spec paths stay relative to the spec, as the
   plan writes them (`path: ../..`).
7. **Transcript interface**: `Examples/cli/transcript.sh <executable>` and
   `Examples/cli/mode-a/run-transcript.sh <executable>` print the transcript on stdout and are run in a
   scratch directory holding a fresh copy of `Examples/cli/Samples/`. The current
   `.mode-a/cli/run-transcript.sh` builds the tool itself and writes files beside itself; the cli lane
   must adapt it. The transcript must also gain `$ <tool> --help` and `$ <tool> <sub> --help` for every
   subcommand (W09a.9).
8. **Q19 comparison**: word by word, per `$ ` block, a JSON block also equal as a JSON value (the
   Yiddish keys sort differently under `.sortedKeys`, so a sequence comparison could never pass);
   derived names by kind: properties (`--kebab`, `<kebab>`, `"name"`), enum cases (bare and quoted),
   ParsableCommand types (bare kebab: command names), short flags (first letter); never next to
   `. / : -`. A word of output equal to an enum case or command name would be replaced too: the report
   lists every replacement.
9. **screens.tsv**: `number<TAB>slug<TAB>steps[<TAB>same]`, steps separated by ` ; `; vocabulary of the
   plan plus `right-click-row` (SCREENS b row 8), `long-press` (b row 12), `click-at`, `relaunch`; rows
   run in order in one session; files `NN-<slug>.png` (two digits); a manual PNG is looked for in
   `evidence/W09/<app>/screens/` and in the evidence dir.
10. **W09x.8 crash reports**: `.ips`/`.crash` files up to depth 2 of `~/Library/Logs/DiagnosticReports`
    that name the executable and appear during the run.
11. **W09x.2**: the build log must show a Swift compile step (the `-tail.log` files on main do not
    qualify); the PNG test is W04.4b's (≥ 100×100, ≥ 8 sampled colours).
12. **W09x.1** reading of "on one of the cited lines": the line plus a following declaration when the
    cited line holds only attributes, plus the lines of a `(`/`[` left open (never braces); words in
    string text count; spans naming files, UTIs or flags are not API names; area names per app as in
    `checklist.py` (charts: Chart plus the eight marks; viewer "opening .gikh files" = document type,
    FileDocument or open; "tiled" = til(ing|ed|e)).
13. **W09x.10**: the report and the independent token list are compared by (file stem, .gikh line,
    English token), not column (Mode C columns are not .gikh columns); report format
    `file⟶line⟶column⟶class⟶task⟶english⟶yiddish`; PROGRESS.md table `| App | <13 classes> |`, cells
    `occurrences/distinct`.
14. **W09x.5** exempts platform names in availability arguments (D-0070 items 3, 5).
15. **W09.0** builds index stores with `swiftc -typecheck -index-store-path` (always
    `-parse-as-library`; fixed after a one-file app failed), one `gikh scan` of the five apps.
16. **W09x.7** also requires the product name to have no Latin letter (Q3).
17. **x.6 viewer**: `make-keywords.py --check` exit 0 means current (its interface is assumed; L6 writes it).

## 5. Findings for others

- **F1 (xcodegen 2.49.0)**: a local package's `path:` is written verbatim as the
  `XCLocalSwiftPackageReference` `relativePath`, which Xcode resolves from the generated project's
  folder, while source paths are rebased. With the project in `.build/xcode`, `path: ../..` pointed at
  `Examples/<app>` ("Package.swift doesn't exist"). The W04 fixture avoided it with `--project-root`
  and paths written relative to `.build/xcode`. build.sh rebases each local package path in the
  generated `project.pbxproj` (checked to occur exactly once).
- **F2 (gikh scan)**: W09.0's scan has 3 `+` lines; one, `{namespace: Swift.Array, english:
  "average(of:)"}`, is the charts app's **own** extension method (`Models.swift:92`, `extension Array`).
  Unless the scan leaves out the app's own extension members of framework types, W09.0 cannot pass.
  The other two (`CGPoint.y`, `DismissAction.callAsFunction()`) are real selection gaps.
- **F3 (@main)**: `@main` reaches Mode C as `main`, which is not in the keyword table; W09x.10 counts it
  as hidden English unless P12 reports it (class `attribute` by Q5).
- **F4 (P4)**: even a minimal ArgumentParser program with `@Option … var top = 2`, `@Flag … = false`,
  `@Argument var words: [String]` does not compile in Mode C, and `ParsableCommand` (not async) has no
  wrapper (`cannot find type '״צעגלידערבאַר־באַפֿעל'`): no Yiddish cli transcript can exist before P4.
- **F5 (checklists)**: real imprecisions against the final originals: cli 8, swiftui 121 (locations
  written `ContentView.swift:3` without `Sources/`, so the sed rewrite missed them), charts 6, swiftdata
  4 (`LIBRARY_IN_MEMORY` is on LibraryStore:30 not :28; `deleteAll` declared at :54 not :56; `contains`
  at LibraryFilter:43 not :42), viewer 6 (D-0089's `init()` moved `DocumentGroup` off CodeViewerApp:8).
  Logs `$SC/runs/real-W09?.1.log`.
- **F6**: the workspace's lexicon has no words for `user`, `defaults` (D-0089's `UserDefaults`); with
  them missing W09x.5 fails for b–e.

## 6. What could not be exercised, and why

- No GUI check was run against an app (rules); W09{b..e}.8/.9 and the GIKH_REBUILD path of x.2 were
  never run past `require_converted` (I ran W09b.8 and W09e.9 once against the workspace, where they
  stop at `NOT CONVERTED` before touching the screen). `gui_preflight`, `gui_lock`, the UI helper,
  `launch-with-document.sh` (beyond its rewrite) and the crash-report diff are unexercised.
- W09a.7/.8/.9 pass runs on a cli with a transcript: impossible before P4 (F4); their logic was tested
  in pieces (§3.2). W09x.10 past `--fallback-report`: P12. W09x.11/.12 on the real apps: Mode C does
  not compile. W09e.6's make-keywords step, W09e.4's Harness: L6 not done. W09x.2 on real evidence: no
  full Mode A build log exists.
- W09x.7's "the build's Mode C equals to-hybrid" and "a wrapper module is imported" could not be
  broken on purpose without editing the plugin.

## 7. What a wrong implementation could still pass

- W09x.11/.12 compare only what SIL shows: a difference that inlining hides (two wrappers forwarding to
  the same original with different defaults) or a witness via a closure is invisible; default-argument
  generators are left out on both sides.
- W09x.1 accepts a name anywhere on an extended cited line, including inside string text.
- The Q19 cross-check would accept a Yiddish transcript whose difference is exactly an enum case name or
  command name appearing as data.
- W09x.10's hidden-English check trusts the tool's keyword table for the English it skips.

## 8. Disk

Deleted: `$SC/root` (the tree copy with its `.build`, 996 MB, and every `Examples/*/.build`
DerivedData, ~850 MB each, deleted after each run), the regenerated Mode A copies, the mini2 binary,
every `.sil` file, the predecessor's `exp/`, `hy-*`, `ty-*.out`, `lsx`, and the workspace's 8 KB
`.build`. No `gikh-w09.*` temporary directory is left. Afterwards: workspace 12 MB, scratch 6.2 MB
(sources of the minis, logs, evidence of the runs). Free space 30 GB.

## 9. Hashes

`evidence/W09/checks-before-lock.sha256`: every new file under `scripts/checks/W09*` and
`scripts/examples/` (not this report), `shasum -a 256`, paths relative to the root.

VERDICT: DONE
