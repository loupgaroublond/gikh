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

## 10. Fixes after the pre-lock review

Review: `evidence/W09/checks-prelock-review.md` (main checkout), verdict LOCK AFTER FIXES. Every
fix below is in the workspace; each self-test ran the **old** script (a copy of the reviewed files,
`$SC/old/`) and the **new** one on the same broken input, against a scratch tree rebuilt from the
workspace (`swift build`, 45 s). No GUI check ran against an app; no app was launched; the GUI-side
fixes were tested only as far as that allows (said per item). Logs: `$SC/runs/selftest-*.txt`.

**M1 (W09.0 / tcpf.sh ignores failed jobs and unlocated errors).** tcpf.sh now records every
frontend job's exit status; the new `tcpf_errors.py` counts located errors as before, plus errors
with no location (`<unknown>:0: error:`, `error: fatal …`), a job killed by a signal, and any job that
exits non-zero without an error line. Self-test on the reviewer's three outputs (unit, since a crash
cannot be produced on demand):
```
OLD tcpf.sh parser on the same output:
  -> 0 errors (tcpf.sh would print '<app>: 0 distinct errors' and exit 0)
NEW tcpf_errors.py:
  A.swift: error: the frontend job was killed by signal 11
  B.swift: error: unable to load standard library for target arm64-apple-macosx27.0 (no location)
  C.swift: error: fatal error encountered while reading from module 'App'; please submit a bug report (no location)
```
End to end, old and new tcpf.sh agree on real inputs: mini swiftui 0 errors, swiftdata (final
`.mode-a`) the same 18 error lines.

**M2 (Q19 comparison flattens line breaks).** `transcript_names.py` compares block by block and line
by line: the same number of lines, each equal after runs of spaces inside it are collapsed and
trailing spaces dropped; the JSON-value exemption is kept. The reviewer's two inputs (two lines
joined; a line split at a double space) plus the earlier ones:
```
good       old exit 0  the Yiddish transcript equals the English one with the 20 derived names replaced (149 words compared)
good       new exit 0  the Yiddish transcript equals the English one line by line with the 20 derived names replaced (51 lines compared)
joined     old exit 0  the Yiddish transcript equals the English one with the 20 derived names replaced (149 words compared)
joined     new exit 1  the Yiddish transcript differs from the English one in 2 places that are not derived names; first: block '$ ״געצײַג --help': 14 lines in English (derived names replaced), 13 in Yiddish
split      old exit 0  the Yiddish transcript equals the English one with the 20 derived names replaced (149 words compared)
split      new exit 1  the Yiddish transcript differs from the English one in 2 places that are not derived names; first: block '$ ״געצײַג ״צאָל --help': 12 lines in English (derived names replaced), 13 in Yiddish
behaviour  old exit 1  the Yiddish transcript differs from the English one in 1 places that are not derived names; first: English 'HELLO', Yiddish 'Hello'
behaviour  new exit 1  the Yiddish transcript differs from the English one in 1 places that are not derived names; first: block '$ ״געצײַג ״ווײַזן אויבערשט Hello', line 2: English 'HELLO' | Yiddish 'Hello'
english    old exit 1  the Yiddish transcript differs from the English one in 1 places that are not derived names; first: English '[--שפּיץ <שפּיץ>]', Yiddish '[--top <top>]'
english    new exit 1  the Yiddish transcript differs from the English one in 1 places that are not derived names; first: block '$ ״געצײַג ״צאָל --help', line 2: English 'USAGE: ״געצײַג ״צאָל <ווערטער> ... [--שפּי
json       old exit 1  the Yiddish transcript differs from the English one in 2 places that are not derived names; first: English '(nothing)', Yiddish '"וואָרט" : "a",'
json       new exit 1  the Yiddish transcript differs from the English one in 1 places that are not derived names; first: block '$ ״געצײַג ״צאָל a b a c -ש 1 --דזשסאָן', line 4: English ' "צאָל" : 2,' | Yiddish ' 
extra      old exit 1  the Yiddish transcript differs from the English one in 1 places that are not derived names; first: English '(nothing)', Yiddish 'c: 1'
extra      new exit 1  the Yiddish transcript differs from the English one in 2 places that are not derived names; first: block '$ ״געצײַג ״צאָל a b a c --שפּיץ 2': 4 lines in English (derived names replaced), 5 i
```

**M3 (W09x.11 merges framework names).** `sil_parity.py` maps only names the app declares in Mode A
(after var/let/func/case/struct/enum/class/actor/typealias/protocol/associatedtype/macro/init/
subscript, every name of `case a, b`, and the labels and parameter names of every parameter list);
a class holding two English names fails unless both are app-declared (then listed). Self-test: a
homonym, Mode C calling `קלײנגעשריבן()` (lowercased) where Mode A calls `uppercased()`:
```
== old
exit 0
alignment: 3 word pairs, 2 name classes; 1 lines whose token shapes differ between A and C
  note: one class holds several English names (a difference between them cannot be seen): lowercased uppercased קלײנגעשריבן
resolution: 3 references on 3 lines of Mode A compared (Mode C: 3); default-argument references left out: A 0, C 0
Mode C resolves every reference as Mode A does
== new
exit 1
alignment: 4 declared names of the app, 0 word pairs, 0 name classes; 1 lines whose token shapes differ between A and C
H:5: differs
    Mode A only: Swift.Character.uppercased() -> Swift.String
    Mode C only: Swift.Character.lowercased() -> Swift.String
resolution: 3 references on 3 lines of Mode A compared (Mode C: 3); default-argument references left out: A 0, C 0
1 source lines resolve to other declarations in Mode C than in Mode A; first: H:5 resolves differently (Mode A: Swift.Character.uppercased() -> Swift.String; Mode C: Swift.Character.lowercased() -> Swift.String)
```
The minis still behave as before (self-test mode, exit 3 = would pass): mini1 W09a.11 passes, W09a.12
fails on both silent defects; mini swiftui W09b.11 fails at Greeting:14, W09b.12 passes.

**M4 (W09x.7 passes an incremental build that compiled nothing).** build.sh now saves the target's
`-showBuildSettings -json` *before* building (`.build/build-settings-<kind>.json`). check-7 deletes
that target's `PROJECT_TEMP_DIR` and product first (each path asserted to lie under
`Examples/<app>/.build/DerivedData`; packages kept), and "no Swift compile line" is a failure, not a
NOTE. Self-test: mini swiftui with a script phase that prints `warning: …` only when it runs (output
file in DERIVED_FILE_DIR), run twice unchanged by each script:
```
--- M4 again, each script on its own sequence
old  m4-first                   exit 1   73s  the xcodebuild output has 1 'warning:' lines other than the allowed Xcode note; first: warning: a tool warning printed only when this phase runs
        compile lines in the build log: 93
old  m4-unchanged               exit 0   30s  W09b.7: xcodebuild with warnings as errors built ״ערשטער־אַפּ.app from Examples/swiftui's .gikh files, with no stray warning
        compile lines in the build log: 3
new  m4-first                   exit 1  666s  the xcodebuild output has 1 'warning:' lines other than the allowed Xcode note; first: warning: a tool warning printed only when this phase runs
        compile lines in the build log: 93
new  m4-unchanged               exit 1   23s  the xcodebuild output has 1 'warning:' lines other than the allowed Xcode note; first: warning: a tool warning printed only when this phase runs
        compile lines in the build log: 3
--- good spec, new: fresh, then unchanged
new  good-fresh                 exit 0   63s  W09b.7: xcodebuild with warnings as errors built ״ערשטער־אַפּ.app from Examples/swiftui's .gikh files, with no stray warning
        compile lines in the build log: 93
new  good-again                 exit 0   26s  W09b.7: xcodebuild with warnings as errors built ״ערשטער־אַפּ.app from Examples/swiftui's .gikh files, with no stray warning
        compile lines in the build log: 3
```

**M5 (x.2 rebuild screenshots through launch-app.sh).** check-2's GIKH_REBUILD path for b–e no longer
passes a PNG anywhere: it launches with lib.sh's `start_app` (moved there from check-9, with
`pids_of_exe`, `stop_app`, `app_under_test`) and takes the screenshot with the guarded `ui shot`;
exit 2 from the helper is NOT RUN. `launch-with-document.sh` no longer accepts a PNG argument at all,
is called by no check, and needs and takes GIKH_GUI_LOCK. Not run (GUI); verified by reading and
`bash -n`.

**M6 (`ui shot` checks one window and captures another).** `ui.swift` now has one `checkedWindow()`:
at least one Accessibility window; every one a standard window with no sheet; every on-screen
layer-0 window of the pid of 50×50 or more has the frame of one of them; it returns that CG window,
and `shot` captures exactly it by id, then checks again and deletes the PNG if anything changed.
Every refusal prints `NOT RUN: …` and exits 2. Compiled with `-swift-version 6 -warnings-as-errors`.
Run only against a shell's pid (no app, nothing on screen):
```
NOT RUN: the app (pid 65563) has no window the Accessibility API can see; no event was sent and no screenshot taken by this step
exit 2
NOT RUN: the app under test (pid 65563) is not the frontmost application with the frontmost window; no event was sent and no screenshot taken by this step
exit 2
```

**M7 (events may reach another app).** Before every event: the app is the frontmost application
(activation waited for up to 2 s) and the frontmost layer-0 window is the app's; before every mouse
event the point lies inside the checked window and the topmost on-screen window at that point is the
app's; keyboard events go to the pid (`postToPid`); a drag checks all its points before the first
event. Any failure: NOT RUN, nothing sent; check-9 stops the whole run on exit 2 and reports NOT RUN.
The second line above (`ui key` on a shell pid) is this refusal; nothing else could be run without
the screen.

**M8 (no lock taken when GIKH_GUI_LOCK is unset).** Decided as the lead says: `gui_required` fails
`NOT RUN: <id> is a GUI check; set GIKH_GUI_LOCK …` and it is the first thing W09{b..e}.8 and .9 do,
and W09{b..e}.2 with GIKH_REBUILD=1. The lock directory holds `owner` (check id, pid, time; N8).
```
--- M8: gui_lock with GIKH_GUI_LOCK unset (the function alone, in a subshell; no screen)
old: gui_lock returned: the check would go on to the screen
new: NOT RUN: W09b.8 is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it
--- M8: the new GUI wrappers with GIKH_GUI_LOCK unset (they stop before any build or screen)
W09b.8 exit 1: NOT RUN: W09b.8 is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it
W09e.8 exit 1: NOT RUN: W09e.8 is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it
W09b.9 exit 1: Examples/swiftui/SCREENS.md does not exist (§1.2)
W09e.9 exit 1: Examples/viewer/SCREENS.md does not exist (§1.2)
W09b.2 GIKH_REBUILD=1 exit 1: evidence/W09/swiftui/mode-a-build.log does not exist (a full xcodebuild log of the original; the -tail.log files are not enough)
--- M8: lock held by someone else (gui_lock alone)
NOT RUN: W09b.8 is a GUI check and the GUI lock /Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/lock-test is held by another step (someone pid 1)
owner
W09b.8 pid 87088 since 2026-11-30T22:32:17Z
ls: /Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/lock-test: No such file or directory
W09b.9 exit 1: NOT RUN: W09b.9 is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it
W09e.9 exit 1: NOT RUN: W09e.9 is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it
W09b.2 GIKH_REBUILD=1 exit 1: NOT RUN: W09b.2 is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it
W09b.2 default exit 1: evidence/W09/swiftui/mode-a-build.log does not exist (a full xcodebuild log of the original; the -tail.log files are not enough)
```
(The old wrappers were not run: they would have gone on to build and launch.)

**S1 (keyword-equal member names hidden).** `fallbacks.py` never exempts a token right after `.`,
except `self`, `Type`, `Protocol`, `init`. **S2:** fallbacks.py fails on a Mode C with no file, and
check-10 requires a Mode C file for every `.gikh`. The reviewer's inputs:
```
== old, Mode C with .open and .none, empty report
exit 1
hidden English (a Latin token without a report row): X:1: Int
hidden English (a Latin token without a report row): X:1: Int
hidden English (a Latin token without a report row): X:1: Opener
hidden English (a Latin token without a report row): X:3: Int
hidden English (a Latin token without a report row): X:3: Optional
PROBLEM: 5 Latin tokens in Mode C have no report row (hidden English names); first: X:1: Int
W09x.10: 1 problems; first: 5 Latin tokens in Mode C have no report row (hidden English names); first: X:1: Int
W09x.10: 1 problems; first: 5 Latin tokens in Mode C have no report row (hidden English names); first: X:1: Int
== old, empty Mode C
exit 0
cli: every fallback is reported with its class and task, nothing is hidden, and PROGRESS.md records no fallback
== new, Mode C with .open and .none, empty report
exit 1
hidden English (a Latin token without a report row): X:1: Int
hidden English (a Latin token without a report row): X:1: Int
hidden English (a Latin token without a report row): X:1: Opener
hidden English (a Latin token without a report row): X:2: open
hidden English (a Latin token without a report row): X:3: Int
hidden English (a Latin token without a report row): X:3: Optional
hidden English (a Latin token without a report row): X:3: none
PROBLEM: 7 Latin tokens in Mode C have no report row (hidden English names); first: X:1: Int
W09x.10: 1 problems; first: 7 Latin tokens in Mode C have no report row (hidden English names); first: X:1: Int
W09x.10: 1 problems; first: 7 Latin tokens in Mode C have no report row (hidden English names); first: X:1: Int
== new, empty Mode C
exit 1
W09x.10: 1 problems; first: the Mode C directory empty holds no .swift file
```

**S3 (W09_PARITY_FLOOR).** Honoured only with `W09_SELF_TEST=1`; such a run prints its result, then
`NOTE: SELF-TEST …` and exits 3. Alone it fails:
```
--- M3 regression on the minis (self-test mode; exit 3 = would pass, never a pass)
new  W09a.11  mini1                  exit 3  NOTE: SELF-TEST run with a lowered floor (W09_PARITY_FLOOR=5): the result above is for the self-test only and is not a pass
new  W09a.12  mini1                  exit 1  W09a.12: 2 requirements are witnessed differently in Mode C; first: Speed: ExpressibleByArgument: protocol witness for ArgumentParser.ExpressibleByArgument.init(argument: Swift.String) -> A? is witnessed by app Tool:16 App.Speed.i
new  W09b.11  mini                   exit 1  W09b.11: 1 source lines resolve to other declarations in Mode C than in Mode A; first: Greeting:14 resolves differently (Mode A: (extension):SwiftUI.View.overlay<A where A1: SwiftUI.ShapeStyle>(_: A1, ignoresSafeAreaEdges: SwiftUI
new  W09b.12  mini                   exit 3  NOTE: SELF-TEST run with a lowered floor (W09_PARITY_FLOOR=5): the result above is for the self-test only and is not a pass
--- S3
old  W09b.12  floor-only             exit 0  W09b.12: every protocol requirement of Examples/swiftui is witnessed in Mode C by the declaration that witnesses it in Mode A
new  W09b.12  floor-only             exit 1  W09_PARITY_FLOOR is set without W09_SELF_TEST=1; the floor is lowered only for the scripts' own self-tests
new  W09a.11  default-floor          exit 1  W09a.11: only 17 references were compared, fewer than the floor 1000 (did the SIL carry locations?)
```

**S4 (lock held during xcodebuild).** check-2, check-8 and check-9 now do `gui_required` and a
session check (no lock) first, build, and only then `gui_preflight` (session again, then the lock)
and the UI helper. Verified by reading.

**S5 (viewer up with only the open panel).** check-8 no longer uses launch-app.sh: it launches with
`start_app`, waits 10 s, requires `ui window` (refuses on any dialog or panel), and for the viewer
`ui has-window <pid> ״ליסטע` (a standard window titled with the sample). W09{b..e}.8 therefore need
Accessibility too (wrapper line 3 says so). Not run (GUI).

**S6 (warnings-as-errors read from the spec's base only).** check-7 reads
SWIFT_TREAT_WARNINGS_AS_ERRORS for the built target from the saved `-showBuildSettings` output.
Self-test (mini swiftui): the setting only under `settings.configs.Debug`: old FAIL "does not set …",
new PASS. A target `configs: Debug: NO` over a base YES: both fail (the compile lines lack
`-warnings-as-errors`). Log `$SC/runs/selftest-M4-S6.txt`.

**S7 (mode-a.sh deletes `$OUT/<app>` anywhere).** It replaces an existing `$OUT/<app>` only when that
holds the marker `.made-by-mode-a.sh` it writes:
```
old exit 0: Mode A of 1 app(s) regenerated into /Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/fakehome (use GIKH_MODE_A_DIR=/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/fakehome)
  precious.txt: cat: /Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/fakehome/cli/precious.txt: No such file or directory
new exit 1: /Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/fakehome/cli exists and was not written by mode-a.sh (no .made-by-mode-a.sh in it); not replacing it
  precious.txt: keep
new, second run over its own output: Mode A of 1 app(s) regenerated into /Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/fakehome (use GIKH_MODE_A_DIR=/Users/yankee/.claude/jobs/7b2fa5e1/tmp/checks-w09/fakehome)
```

**S8 (Harness round trip), decided: covered by W09e.3.** For the viewer, check-3 requires
`Harness/` with `.gikh` files, regenerates it, compares it with `Harness/…` lines of `mode-a.sha256`
(and with `${GIKH_MODE_A_DIR}/viewer/Harness` when present), and runs 3b over it; `sha_check` and
mode-a.sh read the `Harness/` lines too. So the evidence run's `mode-a-sources.sha256` for the viewer
must list `Harness/main.swift` (tell the GUI queue). A mini viewer (Sources/Viewer + Harness/main):
```
new  W09e.3   good           exit 0  W09e.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings) and to-yiddish gives the committed .gikh back
old  W09e.3   good-old-form  exit 0  W09e.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings) and to-yiddish gives the committed .gikh back
1
old  W09e.3   harness-edit   exit 0  W09e.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings) and to-yiddish gives the committed .gikh back
new  W09e.3   harness-edit   exit 1  1 of 2 regenerated files differ from mode-a.sha256 (first: Harness/main.swift)
new  W09e.3   no-harness-line exit 1  the regenerated Mode A has other files than mode-a.sha256 lists
new  W09e.3   no-harness     exit 1  Examples/viewer/Harness/ holds no .gikh file (E3, Q15: the highlighter harness is converted and round-trips too)
```

**Choice 17 (make-keywords.py), the stricter reading.** check-6 requires `--check` to exit 0 *and*
`make-keywords.py --stdout` (prints the file it would write, writes nothing) to equal
`Resources/Keywords.txt` byte for byte, so the check does not rest on the script's own verdict. That
is the interface L6 implements. Choices 3, 4, 8 changed as the review says (M8/S4, M5/M6, M2).

**Notes.** N1: `(^|[^0-9])0 ambiguous places`. N6: build.sh prints the xcodegen and Xcode versions
at the top of every build log (`build.sh: Version: 2.49.0, Xcode 27.2 …`). N8: lock owner file.
N9: §4 lists 17 choices. N7 for lane L6: paths in `Examples/<app>/mode-a/project.yml` are relative
to the app's root, because build.sh copies it beside `Sources/`, `Resources/`, `Support/`, `Samples/`.
N2 (a number token swallowing letters), N3, N4, N5 (crash reports now looked for 3 s after the app
stops) otherwise unchanged.

**Regression after all fixes** (mini cli, non-build):
```
W09a.1  good             exit 0  W09a.1: Examples/cli/CHECKLIST.md covers every area, and every location holds the names it cites
W09a.1  stale-line       exit 1  1 problems in Examples/cli/CHECKLIST.md; first: CHECKLIST.md line 6: `CommandConfiguration` (name CommandConfiguration) is on none of the row's cited lines in the regener
W09a.3  good             exit 0  W09a.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings) and to-yiddish gives the committed .gikh back
W09a.3  hand-edit        exit 1  3b: Examples/cli/Sources/Tool.gikh is not what the transpiler writes (a hand edit, or a lexicon or library change since conversion: convert again, §1.4)
W09a.4  good             exit 0  W09a.4: Examples/cli's source directories hold only .gikh files
W09a.4  swift-in-src     exit 1  Examples/cli: 1 problems in the source directories; first: not a .gikh file: Sources/Tool.swift
W09a.5  good             exit 0  W09a.5: no Latin letter in the code or comments of Examples/cli's 1 .gikh files; gikh lexicon --scan agrees
W09a.6  good             exit 0  W09a.6: gikh verify passes on all 1 .gikh files of Examples/cli and fmt is a no-op
```
The tree was unchanged (`git status --porcelain` empty) after every run, and no `__pycache__` was
written.

**Files changed or added in this round:** `scripts/examples/{lib.sh, build.sh, mode-a.sh, tcpf.sh,
tcpf_errors.py (new), transcript_names.py, sil_parity.py, fallbacks.py, check-2.sh, check-3.sh,
check-6.sh, check-7.sh, check-8.sh, check-9.sh, check-10.sh, parity.sh, launch-with-document.sh,
ui/ui.swift}`, line 2/3 of `scripts/checks/W09{b,c,d,e}.{2,8,9}.sh`; this report;
`evidence/W09/checks-before-lock.sha256` rewritten: **89 files** to lock (61 wrappers, 28 helpers),
all `OK` against `shasum -a 256 -c`.

**Disk:** the scratch tree (`$SC/root`, ~1 GB with its `.build` and the DerivedData of the M4/S6
builds) deleted; scratch now 6.7 MB; workspace has no `.build`; no `gikh-w09.*` temporary directory
left. The main line moved to e2bd56a7; none of these files exists there, so no rebase was needed.

## 11. R1 (the re-review) and on-screen verification

### R1: sheets on marked rows (decision D-0095, tentative)

- `screens.tsv`'s fourth column is now a comma list of flags, `same` and `sheet`. A new helper,
  `screens_rows.py` (taken out of check-9 so it can be tested alone), validates it. Off screen:
  rows flagged `sheet` and `same,sheet` are accepted, an unknown flag (`sheets`) is refused
  (`$SC/runs/selftest-R1-rows.txt`).
- check-9's step loop moved, unchanged apart from the flags, into `lib.sh` as `run_screens`, so the
  same code could be run on screen against the English originals. On a `sheet` row every call to the
  UI helper gets `--sheet`.
- `ui --sheet …`: exactly one sheet, touching its window, is allowed, and only if it is positively the
  app's own. Every element of its accessibility subtree must:
  - belong to the app's own process (a remote view refuses);
  - have one of the roles that all six sheets of the English originals use (read on screen;
    listed in `ui.swift`);
  - carry no identifier naming a panel, browser or sidebar.

  A browser, outline, table, list or split view, an unreadable element, an empty subtree, or more
  than 4000 elements refuses: when the helper cannot tell, it refuses. Without `--sheet`, any sheet
  refuses as before.
- **Capture.** Seen on screen: `screencapture -l <window>` captures the window together with its
  attached sheet (the window group), and nothing else; the image covers the union of the two frames.
  `shot` checks that, then checks the state again and deletes the PNG if anything changed. My first
  version also captured the sheet by its own id and drew it over the window. On screen that drew the
  window twice, so I removed it.

### On-screen verification

Setup: the English originals built from copies of `.mode-a/<app>` in scratch (one xcodebuild at a
time; RecipeBook, Library, GikhViewer). Every GUI step:
- ran only while `ioreg -n Root -d1 | grep -c CGSSessionScreenIsLocked` printed 0 (checked before each
  step);
- held `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/gui.lock`, taken by the workspace's own `gui_lock`
  (owner file written), released on exit and between steps;
- was driven by the workspace's own `lib.sh` (`gui_preflight`, `ui_helper`, `app_under_test`,
  `start_app`, `stop_app`, `run_screens`) and the workspace's `ui.swift`, through small scratch
  harnesses.

Every app was stopped by `stop_app`, and I confirmed none was left running. I looked at every
screenshot: each shows only the app's own window (with its sheet on sheet rows). None shows a panel,
the desktop or another app. All were kept in scratch only and are now deleted; none is under the
repository. Logs: `$SC/runs/onscreen/`.

**What the screen showed wrong, and was fixed:**

1. **M7's point check refused every click.** The topmost on-screen window at every point is the
   Dock's full-screen, click-through layer-20 window (pid of Dock). The CG window order therefore
   cannot tell who gets a click. The point check now asks the Accessibility hit test
   (`AXUIElementCopyElementAtPosition`): the element under the point must belong to the app.
2. **`click-row` did nothing.** An AXPress on a list row's text reported success and selected
   nothing (row 2's screenshot equalled row 1's in bytes as well as by eye). `click-row` is now a
   mouse click at the element's centre, under the M7 checks.
3. **Labels:** title matching now uses NFC on both sides.
4. **A sheet may reach below its window.** The swiftui editor sheet is 625 pt tall on a 572 pt window.
   The sheet must now touch its window, no longer lie inside it.
5. **Sheet capture:** see R1 above.
6. **swiftdata was launched without `--in-memory`.** SCREENS.md and the plan require it.
   `start_app` now passes `--args --in-memory` for swiftdata.

**Per item:**

- **M6 (ui shot captures the checked window only).**
  - Ran: `ui shot` on RecipeBook and Library, ten screens, and on the viewer with a document.
  - Happened: every PNG is exactly the app's window, by its id. With a sheet, the PNG is the window
    with its sheet (900×677 on a 900×572 window).
  - Without `--sheet`, an open sheet refused: `NOT RUN: the app shows a sheet, and this row of
    screens.tsv is not marked sheet`. The run stopped there, and the app was stopped.
- **M7 (events reach only the app).**
  - Ran: `click-at -50,10`, `click-at 5000,5000`, `drag 100,100 1200,100` (end point outside) and
    `long-press -1,-1`. Each gave `NOT RUN: the point … is outside the app's window` (exit 2), and no
    event was sent: the drag checked all its points before its first event. `click-at 450,300` was
    sent.
  - Activation from a background process worked every time on macOS 27. Keys sent with `postToPid`
    reached the app: `cmd+N` opened the sheet, `escape` closed it, and Yiddish `type` filled the name
    field.
  - Untested: a refusal because another app is frontmost. Activation never failed, and I did not
    bring another app forward on purpose.
- **M5 (x.2 rebuild path).**
  - Ran: a real `W09d.2` with `GIKH_REBUILD=1` on a scratch root holding swiftdata converted from the
    final `.mode-a` (scratch evidence for the default part).
  - Happened: build.sh mode-a, then `start_app`, 10 s up, and the guarded `ui shot`. PASS. The
    screenshot shows only Library's window.
- **Lock order (S4) in that real run.** A 2-second sampler logged:
  - xcodebuild running 19:29:37–19:29:53 with the lock **free**;
  - the lock **held** by `W09d.2 pid 37158` from 19:29:55 to 19:30:08 (launch and screenshot);
  - the lock free afterwards.
- **check-9 step loop on sheet rows.** `run_screens` ran with my scratch `screens.tsv` rows. Screens
  below are SCREENS.md row numbers; rows 7 and 8 of the swiftui run are test rows of my own.
  - swiftui: rows 1, 2, 5 (edit sheet, `sheet`), 6 (new-recipe sheet with a typed name, `sheet`) and 7
    (saved, `sheet`) all gave correct PNGs. Row 8 is unflagged; it opened a sheet with cmd+N, and its
    screenshot was refused with NOT RUN.
  - swiftdata: rows 1, 8 (new book), 9 (edit book), 10 (the delete **confirmation dialog**, also an
    AXSheet) and 12 (summary), all `sheet`, all correct.
  - The final versions of the helper were rerun on both apps.
- **S5 (the viewer shows its document).**
  - Ran: the viewer launched with `מאָדעל/״ליסטע.gikh` from a copy outside `~/Documents`.
  - Happened: `ui window` passed; `ui has-window ״ליסטע` found the title (`״ליסטע.gikh`, wrapped in
    bidi marks); `has-window ״זאַך` failed as it should; the screenshot shows only the viewer window.
  - **Not run:** the negative case, a launch without a document that shows the open panel.
- **R1 file-panel test: not run, permission refused.** My harness was to open the viewer's own Open
  command (cmd+O), read only roles, subroles and identifiers of the panel, test that `ui window` and
  `ui --sheet shot` refuse, cancel, and repeat with a no-document launch. The command was denied by
  Claude Code's permission classifier ("Sensitive Information Leakage"). As instructed I did not work
  around it; that test and the S5 negative remain for a run the user approves.
  - Until then the helper does not rely on a panel signature. It allows a sheet only on positive
    evidence: the app's own process and the allow-listed roles. Anything else refuses, so an untested
    panel shape still refuses.

**Real run of M5/M6: the English originals' final evidence set (lane L0).** The set is in
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/l0-final/<app>/`, outside the tree, for the orchestrator to
look at and copy into `evidence/W09/<app>/`.

How it was made:
- Each app was built from a copy of the final `.mode-a/<app>` (never in `.mode-a`, D-0086), one
  build at a time, with a fresh DerivedData, and the DerivedData was deleted before the next build.
- Every `mode-a-build.log` is the full xcodebuild output. Each passes check-2's own
  `check_build_log`: BUILD SUCCEEDED, a Swift compile step, no `.swift` diagnostic, no warning but
  the allowed note.
- `mode-a-sources.sha256` is `shasum -a 256 Sources/*.swift`, run in the app's folder: paths relative
  to the app, the form `sha_check` and check-3 read. The viewer's file also lists
  `Harness/main.swift` (S8).
  - For swiftui, charts and swiftdata the file is byte-identical to main's
    `evidence/W09/<app>/mode-a-sources.sha256`.
  - For the viewer, its Sources lines are identical to main's; the Harness line is new.
  - cli has no hash file on main; I made a new one.
- The screenshots were taken exactly as check-2 does with GIKH_REBUILD=1: `gui_preflight` (the lock),
  `ui_helper`, `app_under_test`, `start_app`, 10 s, then the guarded `ui shot`. The viewer was launched
  with `מאָדעל/״ליסטע.gikh` from a copy in the temporary directory and checked with `has-window ״ליסטע`.
  swiftdata was launched with `--in-memory`. Each PNG passes check-2's `check_png`. I looked at each
  one, and none had to be deleted.

| App | Files | What `mode-a-main.png` shows |
|---|---|---|
| cli | mode-a-build.log, mode-a-transcript.txt, mode-a-sources.sha256 (7 lines) | no screenshot. The transcript comes from `run-transcript.sh` in the copy and is byte-identical to `expected-transcript.txt` ("Transcript matches.") |
| swiftui | build log, launch log, main PNG 900×572, sources (8) | RecipeBook's window only: the title רעצעפּטן־בוך, the sidebar on the right with two recipes and the Tools section, the placeholder in the detail |
| charts | build log, launch log, main PNG 900×652, sources (8) | WeatherCharts' window only: the Trends screen, a line chart of four cities, the sidebar on the right with five screens and the cities with check boxes |
| swiftdata | build log, launch log, main PNG 1100×700, sources (10) | Library's window only: the sidebar with collections and tags, five books in the list, "no book selected" in the detail |
| viewer | build log, launch log, main PNG 900×472, sources (9 + Harness) | GikhViewer's window only, with the sample ״ליסטע.gikh open: highlighted Yiddish code, and the file tree (״זאַך.gikh, ״ליסטע.gikh) on the right. No panel |

Notes for the orchestrator:
- The build and launch logs contain absolute scratch paths (`/Users/yankee/.claude/jobs/…`), as the
  earlier evidence logs do.
- `.mode-a/cli/run-transcript.sh` fails in a fresh copy: it writes `.build/build.log` before anything
  creates `.build`. I created the folder first. It also still builds the tool itself, while check-2's
  GIKH_REBUILD path expects `run-transcript.sh <executable>` printing to standard output (report §4,
  choice 7). Both are for the cli lane.

### English originals' evidence set

Per app: the build result, the `warning:` lines in the full build log, and what the screenshot shows.
Every log has 0 diagnostics on `.swift` files.

| App | Build | `warning:` lines | Screenshot |
|---|---|---|---|
| cli | BUILD SUCCEEDED | 0 | none (cli); the transcript equals `expected-transcript.txt` |
| swiftui | BUILD SUCCEEDED | 1, the allowed `appintentsmetadataprocessor` "Metadata extraction skipped" note | RecipeBook's window only, nothing selected |
| charts | BUILD SUCCEEDED | 1, the allowed note | WeatherCharts' window only, the Trends line chart |
| swiftdata | BUILD SUCCEEDED | 1, the allowed note | Library's window only, the in-memory store, nothing selected |
| viewer | BUILD SUCCEEDED | 1, the allowed note | the viewer's window only, the sample ״ליסטע.gikh open, no panel |

The four PNGs stay in `l0-final/` for the orchestrator; every other PNG made in this work is deleted.
The builds are deleted.

**Remaining untested on screen:** the R1 panel test and the S5 no-document case (permission refusal);
an M7 refusal because another app is frontmost; W09{b..e}.8/.9 on Yiddish builds, which cannot be built
until P1–P13 land; the viewer's step loop (no viewer `screens.tsv` rows were run).

**Files changed in this round:** `scripts/examples/{ui/ui.swift, lib.sh, check-9.sh}` and the new
`scripts/examples/screens_rows.py`. `evidence/W09/checks-before-lock.sha256` is rewritten: **90 files**
(61 wrappers, 29 helpers), all `OK`.

**Disk:** I deleted the scratch root and every DerivedData of the three English builds, and every PNG
in scratch. Scratch is now 7.7 MB; the workspace has no build output; no app is running; the lock is
released.

## 12. Files to lock (SHA-256)

```
334de278da68119e8e5ffbb1c3bcc14688a5b3ce605a1aab263e5b175fd42b4d  scripts/checks/W09.0.sh
7ffd2c2be08a25eaf38ab8a01da7aeec8082d0187f14dbfbc38ae7d91bb20536  scripts/checks/W09a.1.sh
3cb3e87adbec93eab4f1a9819408eec71516af0872bf071392d389a5c84833c1  scripts/checks/W09a.10.sh
a3e99b37c74a4206b87cb6317897db97486890a1627d99e33beee1944d7efb7c  scripts/checks/W09a.11.sh
46e07b4c1236117e3ba6cf4af6379c84f237a88653a1868d457827ad492e876f  scripts/checks/W09a.12.sh
7ba92bba6c22590d2302fe7310dd89a753819149350efae4392d1f3ed367ae1a  scripts/checks/W09a.2.sh
028588a8dda74e6ad12bd915033a2a7a4995e563affc01d523a0751f0c2ba3b4  scripts/checks/W09a.3.sh
ea873648ab340ffe505924e059263372195e162736b9fb14a5f10e8ea727f275  scripts/checks/W09a.4.sh
3e3f444603da54571e5ce8dfa225d52185a22fc489f787f816f758c5e4ef2b33  scripts/checks/W09a.5.sh
f1fd0c553696217feca97dadf2b5ad387d960c520acb9ab3cd397d919733067b  scripts/checks/W09a.6.sh
1cdc54328ef107106922099aa16b3ea25aaa1b24edd598aad2d81c94dea020eb  scripts/checks/W09a.7.sh
560caf04eeb7afcce0e39b80351ff37ba95469d9785f24f22d38d10d04c948c4  scripts/checks/W09a.8.sh
dcf24a7ca5a7489525bd30c1e1d79a4e89c7b6ef49629316c216afa2e0163744  scripts/checks/W09a.9.sh
c272a53de65cc575f85f5824d3c1b264412a490e94d30e3f4020f4dbb116215e  scripts/checks/W09b.1.sh
b04cc0f613ecda152149cdbdfd6eaead3472e44a744a7546d07ffd6e92693170  scripts/checks/W09b.10.sh
e6d06c386aec1377efe95f532afdc7e0563e408297aa333f34c4094e1e794b9d  scripts/checks/W09b.11.sh
1b85d73ef156a62f5f1b683541f2c65772b1c6f0211577dc4ca5ea06a7cf214f  scripts/checks/W09b.12.sh
4bbf560abf49f8d85f2ad8c81281f19bfb6e463a248c41ca7007d4c2f39eb896  scripts/checks/W09b.2.sh
d52aa176cc770ab9d60e5fde225fc7146d941715fcfaa48d43100aae850e9cfd  scripts/checks/W09b.3.sh
abe38b2857fa17b1dae4d8f51f6256224bc6e8a2c748314b876acf4947c99d37  scripts/checks/W09b.4.sh
c98d67a0d83320b71db90766b98a8664c659a4edbebfa10deba4752d553d90a2  scripts/checks/W09b.5.sh
4d21868ae8f1ae205453b0fe210f92d08fe994b594a0cda8382111686a9841a3  scripts/checks/W09b.6.sh
d74cbb268a766661ee953a74fc842e92a449d1433a6be48037264f5791110321  scripts/checks/W09b.7.sh
d3097ffd91b7a03730165b8b320b4024f94b94e3d1a861edbf6d4fc65bc792aa  scripts/checks/W09b.8.sh
cbcc94d3312bdf09463d42dbbce735b73123b627c68e2abde0c6a17a4f908a8a  scripts/checks/W09b.9.sh
17e5e916e460d0ffb6f046d9691f5f916ea2295ba12cac54756c52c10d41e3a5  scripts/checks/W09c.1.sh
4f5fdaeda17e813cf413283ffd5bda65f84d9a2d0affbe09e138f9d2f4856f28  scripts/checks/W09c.10.sh
fb95951e00cf176d5cacafe076a445777a582453d051cb58633990145c6d7d2d  scripts/checks/W09c.11.sh
f285cefbe1a2dd8372c4a4fcbfea293558595c2a3943477c723f00bdeec1bd32  scripts/checks/W09c.12.sh
f96f35324cc6d7de2a45a07bb3010e3d67199fccec183e590e831f6658cf7926  scripts/checks/W09c.2.sh
099ba881a71cabfbe9c2da1b097ab91157ed8802c6026ae23f1a18f077c0fb65  scripts/checks/W09c.3.sh
0998d34d61c6ff3a6eb2a2d11a23c79ab18b4fab529338d956ed01ea621496ba  scripts/checks/W09c.4.sh
c77c95aedc4f35f73f284eeb89147383e17483e51d14e772352b06b67961dc89  scripts/checks/W09c.5.sh
97e57e934580613a604bce09d22db720aeb32c5ea60941b4d971a4104998b9d8  scripts/checks/W09c.6.sh
5e5d269d92a02efe7d15485bef0a62fe5416aa66a4e26acd9f93b5ba8bcce8ad  scripts/checks/W09c.7.sh
e89a9ebd222fc1c8139c3b51f5557cb7632e483e1a333cc10e599fe49b86b84c  scripts/checks/W09c.8.sh
45925670ea3f0663f0a68b1249e447b4b7f4901eaea56ae70c359a53a1ee7ee5  scripts/checks/W09c.9.sh
18bfca23c0f69c4c8769ea4e58fc72bf1653dfb7e6bcb60d7bc0851f2dba28fb  scripts/checks/W09d.1.sh
d2f33b5b2c6b3d337ab59da08998e15a008ca560af3cc3c6f8c99d4c0571e060  scripts/checks/W09d.10.sh
658671badbecaa9eba3762d31eb9627764d6076ab0836cc4df4a96342a3657b3  scripts/checks/W09d.11.sh
7b811125c1569ca187a414502e087b0c21c4cfe86b1fc732e97d5f77fbc74ed0  scripts/checks/W09d.12.sh
2bd96b80fb2f92f13025b30e86ed1819221400dd2ab4bb72144fcbb6a7e761dd  scripts/checks/W09d.2.sh
13a4a84d1b9f7c6254e991b28b10851022746996e084b3c6e99168873699d69b  scripts/checks/W09d.3.sh
38283b248a06d24a2c0af7b233ba6f9a993a60f8d9cb67784b115e30922dd93d  scripts/checks/W09d.4.sh
d9eaef316484e386d6636533c4799047352623c83c45f540bb996669f5a54cd3  scripts/checks/W09d.5.sh
1c7c141f711ca76a9675a1915f5f74f2bc5d17f2041e6503d8da0c1698649b8d  scripts/checks/W09d.6.sh
f1ceaf504ccd3a12b1de1ffe48e72746756942625acd026c78c45656ed3dcfd0  scripts/checks/W09d.7.sh
5f6cadcda575d541f1d14adb29a0150b3c0988fd6918c1c3bac3e549433a0124  scripts/checks/W09d.8.sh
20a310c12e2e18e01cd0f5f6ad649c857d1025bbb9a9d548550d3717d024700c  scripts/checks/W09d.9.sh
f1abf2bff88a2352e71300a6acbee7b6882125db3770881d1f34e5d863ac6634  scripts/checks/W09e.1.sh
80e9b702a69d93525a3588155d04bfa4be5d9cf1ef138fb7bf3ae6bf6babe8e9  scripts/checks/W09e.10.sh
cd6181fc9250936f6677c28afce082136a9862738b30ed86eb7d8a184d91dc21  scripts/checks/W09e.11.sh
594bd412d79678d5dacb1581f20eebb2311995592d817222ab7d29b9a96d531c  scripts/checks/W09e.12.sh
a1ff2bec7eed712137cf25059516e93bdf873213c5b79e70d537b4e640457fca  scripts/checks/W09e.2.sh
d6e560a3da8c80e2213dfba2be7de22cc2447c8550888a8325295ee1da10604a  scripts/checks/W09e.3.sh
d6eed07174aa72fe2053d0b076cc4cf84b642d1d73f1c7d5976e3af5f410d405  scripts/checks/W09e.4.sh
dfa7614fa92ab45d1791aff55fd5144a95378be56359da861103a93299db8db0  scripts/checks/W09e.5.sh
54ae2ccebe5a6fb7ee1f313e76beafc28d2828def8e41f4c17a8c33cd483845d  scripts/checks/W09e.6.sh
e0d13f50729f8a0a95656e7525bf8b4b7752770012885fa8e00fa2429ee48999  scripts/checks/W09e.7.sh
6c0d3bf53308f543f50511b34059a2a122c7e06de3c0a226c8b57204d3614c9f  scripts/checks/W09e.8.sh
8d43f3dbf312b167a9d1195aa044c4158f115ae39a69973bb7ff3a8266eb2edf  scripts/checks/W09e.9.sh
fe8d8a78194968689d2efcfaa4c2cae7613ec50e3d0068705b76989c9793281c  scripts/examples/build.sh
a25241e6b7e0f9f41473bea75f5f93327592d4b226946f74b25ab8c07aea432f  scripts/examples/check-1.sh
bfac59c9bfdbeac191d4ade2ee9da2c7653ee3cbe2dc368c5aff3470b9a07c0d  scripts/examples/check-10.sh
060f9d0ce5f6a45e7d9ff7d1a63914c2782231a7cff32bb13822cdd4b211aed8  scripts/examples/check-11.sh
6ef61f9e53ea36ec1822a81601656355cb2bf3da00f97abdfbe3ab133ea00f63  scripts/examples/check-12.sh
caf2ca6b8ea7bcde5e5cf2441b69b512caabffecc46cd513861a3687bfedc72a  scripts/examples/check-2.sh
48c6b2ec716d9b4267ee5918d53f4c3b62703a716d67733d61bfac21e2f2adf6  scripts/examples/check-3.sh
8016f384fdac7b64d7918b299c372f6af69acd72319e462e3d4864604a7c7277  scripts/examples/check-4.sh
d9a3bd3c0255abfd37be50869d872f93630932c656241464d857e69d5cfa17f3  scripts/examples/check-5.sh
04b3cf28ee1e1d760af0e7b4270afd6e7a7345ecc2c7f6127148e5b91ef6ad8a  scripts/examples/check-6.sh
3c9c1a79b8e0d2afe227a0838f9104b26e6086346f63021c570bd0e596084f7d  scripts/examples/check-7.sh
86134819a47bb39d20c568ee5f4fd7d9dcc48ba03d259d79ec6b5578676dd0d7  scripts/examples/check-8.sh
1e8c4e1ed4d7178cffedd1cfce6431b222f491dc90625754f1bb8d1a4de5f27f  scripts/examples/check-9.sh
e3af8d61697853d33f94effbbfc30315b1b90ebad4840fd8e8f7f0cc52d2f996  scripts/examples/checklist.py
aea8e18a498101635534f67e5bb96977efe6615de6ef3f3acb78cdb225c0d11c  scripts/examples/classify.py
df41eb176cf4b27c1f2f739de1d25385954760a3fb7bd4266a95dd9bfde5c238  scripts/examples/fallbacks.py
d710f4de486bd05441c68ac7df7d23b00d81a8f11094112e29940b2dbecd2a65  scripts/examples/latin_scan.py
2a004bb3cb24415bfa3042c9f239cc82416e8c2728483eb0d1a6cef80542f76f  scripts/examples/launch-with-document.sh
e90b36f769a9701ae5fbeb92fce4612337e0a0987f19f1ba8fe20ebe43cbf084  scripts/examples/lib.sh
00a98003a1de6634b8c955296d64efe96e409e66e0a69955fffdbd99d6aac390  scripts/examples/mode-a.sh
63ea9035536a5bc9bf1b05a3595c903af5d116dc23d87b37d21bc5de85c01ac9  scripts/examples/parity.sh
a935e58ac4540705aac070902f220a2bb6078b656637739d1f0f872e18a21f5d  scripts/examples/screens_rows.py
bc91f2e358a29a67b8bff7276bbac11195d52f90fcfda6ab5d6a123fe32649c0  scripts/examples/sil_parity.py
070d173db8f345c71042ad09678b8b8e40b06f04c08a195f09e6074819222a33  scripts/examples/swifttok.py
78809a2905296e8b86ab2431e1f8119520a89ab951f2dd3288288e49159364b2  scripts/examples/tcpf_errors.py
f622b219672b5f97d7ae540706147c7a4e1db6652d0a92136eb3bd4da50c575b  scripts/examples/tcpf.sh
dc62db1356a32341ba1293d66a9d3712524240eb49bde9bcab57d4bfbf88453e  scripts/examples/transcript_names.py
e42b8e412fe3df9c654e9aa96c709685f417ed5b9e7181d090482e46445e98ca  scripts/examples/ui/ui.swift
06b39b8510fbcb41cbcb889497ff62e49df06d546418a670ab05e7318c4262c2  scripts/examples/w09-0.sh
```

VERDICT: DONE — except the open-panel test, refused by the permission system and left to the user
