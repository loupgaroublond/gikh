# Examples/ skeletons for the five example apps (examples-l6)

Workspace `.worktrees/examples` (head 55123647). Nothing was committed or edited outside the new files
listed in `evidence/W09/examples-skeleton.sha256` (SHA-256 of every file added; `Examples/**` plus
`evidence/W09/examples-skeleton-tools/checklist_lines.py`, `evidence/W09/examples-skeleton-mode-a.diff`).
No existing file under Tests/, scripts/, Spikes/ or lexicon/ was touched. No GUI, no app launched. No `.gikh` file
was written by hand; no `Examples/<app>/Sources` or `mode-a.sha256` exists in the workspace (the W09 checks say
NOT CONVERTED there, as designed).

## 1. Files added, per app

All five: `project.yml` (Mode B), `mode-a/project.yml`, `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`; cli has no SCREENS.md.
- cli: `Samples/{fox.txt,swift.txt,page.html}`, `transcript.sh` (Yiddish), `mode-a/run-transcript.sh`,
  `mode-a/expected-transcript.txt`. **Not produced: `expected-transcript.txt` (Yiddish)**: the trial Mode C of the cli
  does not compile (11 known errors), so there is no Yiddish run to take it from.
- swiftui, charts, swiftdata, viewer: `SCREENS.md`, `screens.tsv`. charts, swiftdata, viewer: `לעקסיקאן.yaml` (the
  cli and swiftui have none). Viewer: `Resources/Keywords.txt`, `Support/Info.plist`, `tools/make-keywords.py`
  (`--check`, `--stdout`), `tools/make-samples.py`, `Samples/בײַשפּיל/…` (4 files, fmt form, `gikh verify` clean).
  `Harness/main.gikh` only as a trial in scratch.

## 2. Conventions chosen (no decision settles them; please record)

- Mode B target = project name = PRODUCT_NAME, taken from the app's own struct name in the trial conversion minus
  `־אַפּ`: cli `טעקסט־געצײַג` (a command typed in a shell: no leading ״; it is also the Yiddish name the trial gives
  the struct), swiftui `״רעצעפּט־בוך`, charts `״וועטער־דיאַגראַמען`, swiftdata `״ביכערײַ`, viewer `״גיך־קוקער`
  (`גיך` is the project's name). Viewer's display name (INFOPLIST_KEY_CFBundleDisplayName) is the same.
- Bundle identifiers, ASCII: `org.gikh.example.yi.<cli|swiftui|charts|swiftdata|viewer>`, different from the Mode A
  ones (`org.gikh.example.<English target>`), so a Mode A and a Mode B build never share preferences or a store.
  The viewer keeps `CFBundleDocumentTypes`, `org.gikh.source` and its UTI declaration unchanged (W10.1).
- Mode B `project.yml`: root package `gikh: path: ../..`, product `ביבליאָטעק`, `buildToolPlugins: GikhPlugin`,
  `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"`, `developmentLanguage: yi`, same SDK settings as the originals; no
  ArgumentParser package for the cli. The viewer's `Resources` is a `buildPhase: resources` source; `Samples/`,
  `Harness/`, `tools/` are in no target.
- `mode-a/project.yml` = the `.mode-a/<app>/project.yml`, unchanged but for the viewer's header comment. Its paths
  work as they are because `build.sh <app> mode-a` copies it to `.build/mode-a/` beside the regenerated `Sources/`
  and the copied `Resources/ Support/ Samples/` (verified: `xcodegen generate` of all five from such a layout).
  The cli's Mode A keeps `PRODUCT_NAME: texttool`; both transcripts print the tool under its Yiddish name.
- Transcript scripts: `<script> <executable>`, run in a scratch directory holding `Samples/`; they build nothing,
  write only there, use relative `Samples/…` paths, print the directory as `<run>`, and start with `--help` of the
  root command and of the six subcommands (W09a.9 needs them) before the old fifteen steps. The Yiddish script's
  flag and value names come from the trial conversion: `--שפּיץ`, `--אויסדרוק`, `--איגנאָרירן־פֿאַל`, `--שרײַבן`,
  `--אויסצוג־לענג`, `--דאַטע`, values `זאַץ`/`טיטל`; `--דזשסאָן` (a string) is unchanged.
- screens.tsv: step texts are the app's own Yiddish string data (stable across modes) or, for the charts' picker
  segments, the case names of the trial conversion (`ליניע שטח פּונקטן`, `אָנגעהויפֿט גרופּירט`). **The
  coordinates of every `click-at`, `drag` and `long-press` are guesses** (no GUI was allowed), as are `type`
  targets that need a focused field; the GUI run tunes them. Rows after a sheet row begin with `relaunch`, because
  a sheet left open stops every non-sheet row. Flags: swiftui 5, 6; swiftdata 8, 9, 10, 12 (D-0095). swiftui 11 is
  `manual` (pinch, Q17). Hover-only selections (charts 4, 9, 12) are `click-at`: unverified.
- viewer SCREENS.md was rewritten as five numbered rows (it had `W10.1a`-style rows, which screens_rows.py cannot
  read, and said the app was never launched); charts SCREENS.md got a number column.
- viewer `Keywords.txt` is regenerated from the current lexicon: 115 words (the `.mode-a` copy had 114; it lacks
  `אומשיקנדיק`, now a suggested keyword). `make-keywords.py` prints its one note to stderr so `--stdout` is clean.

## 3. Proposed changes to `.mode-a` (the writer applies them; exact diff in `evidence/W09/examples-skeleton-mode-a.diff`)

1. `cli/Sources/TextTool.swift:6`: `commandName: "texttool"` becomes `commandName: "טעקסט־געצײַג"` (Q3).
2. `cli/run-transcript.sh`: replaced by `Examples/cli/mode-a/run-transcript.sh` (takes the executable, builds nothing,
   writes no `.build/build.log`; the old one wrote `.build/build.log` before `.build` existed and built the tool).
   `cli/expected-transcript.txt` becomes `Examples/cli/mode-a/expected-transcript.txt`: 232 lines, produced by a
   real run of the English build with change 1 (xcodebuild in scratch, BUILD SUCCEEDED). Its fifteen old blocks equal
   the old file's blocks apart from the tool name and the path form (checked block by block).
3. `viewer/Harness/main.swift` lines 35, 36, 44: every `/(` inside string text becomes `\u{2F}(` (E2; four places).
   This is the same string value, and A→B stops warning about it.
After 1 and 3 the cli and viewer must be re-converted (the text of `TextTool.gikh` and `main.gikh` changes; no line count
changes, so CHECKLIST numbers stay). `mode-a.sha256` and the W09a.2 evidence are then taken from the changed originals.

## 4. Regenerating the CHECKLIST line numbers (F5, task 0130)

The numbers now hold for the current originals (they are the same in Modes A, B and C). After the final conversion run
`W09x.1`; if a name is reported stale (an original changed), propose fixes with

    GIKH_MODE_A_DIR=<dir from scripts/examples/mode-a.sh or .mode-a> python3 -I evidence/W09/examples-skeleton-tools/checklist_lines.py <app> [--write]

then read the diff and rerun the check. It is a proposal tool only: it moves a location to the nearest line that
holds the missing name (by the checker's own token rules), and reports names found nowhere. I fixed the real 37 stale
entries partly with it and the rest by hand; for four charts rows the backticked `String/Double/Date/Int/ChartProxy`
were not on the cited lines at all (inferred types, a closure parameter named `proxy`), so I dropped the backticks
(prose, not API names) and said "(inferred)". The project.yml lines of the viewer row now cite `Examples/viewer/project.yml`
(49, 55), the Mode B file, which is what checklist.py reads; the Mode A yml has its own lines.

## 5. Results in a scratch copy of the tree (the trial conversion of the modified originals, one built `gikh`)

Trial: `gikh to-yiddish … --project … --module …` then `gikh fmt` of every app and of the harness; stand-in
`mode-a.sha256` and `evidence/W09/<app>/mode-a-sources.sha256` made from the modified originals (scratch only).

| check | cli | swiftui | charts | swiftdata | viewer |
|---|---|---|---|---|---|
| x.1 checklist | PASS | PASS | PASS | PASS | PASS |
| x.3 and 3b | PASS | PASS | PASS | PASS | PASS (Harness included) |
| x.4 only .gikh | PASS | PASS | PASS | PASS | PASS |
| x.5 English scan | PASS | FAIL | FAIL | FAIL | FAIL |
| x.6 verify, fmt, make-keywords | PASS | PASS | PASS | PASS | PASS |

- x.5 failures are not the skeleton: `RecipeBookApp.gikh:8` (and charts, swiftdata, viewer likewise) holds
  `״באַניצער־Defaults` and `set`: the lexicon lacks the word for `Defaults` and `set` has two senses (checks-report F6;
  D-0089's `UserDefaults.standard.set(_:forKey:)`). A user word plus a sense choice fixes all four.
- x.3 before the viewer diff 3: `Harness/main.swift` differed (E2), as expected.
- W09.0: 27 type errors (cli 11, swiftui 4, charts 7, swiftdata 2, viewer 3), `--missing-words` nothing, scan diff 2 `+`
  lines (`Array.average(of:)`, `DismissAction.callAsFunction()`, F2). The 22 known ones plus the D-0089 `UserDefaults`
  ones (F6). None is caused by the skeleton.
- Not run: x.2 (needs the GUI-queue evidence), x.7 (the build fails on the known errors; I did check that
  `xcodegen generate` accepts every Mode B spec, that the five Mode A specs generate from the `.build/mode-a` layout,
  and that generating the viewer's project leaves `Support/Info.plist` byte-identical, which W09e.7's tree-unchanged
  rule needs), x.8–x.12, W09x.9's screens (the tsv/SCREENS.md row coverage was verified with `screens_rows.py` for all four).
- A wrong check: none found. A `child setpgid` message from bash 5 appeared once in a check run; harmless.

## 6. What the final conversion still has to do

1. The writer of `.mode-a` applies the three changes of §3 (if the user agrees to Q3 and E2); regenerate nothing else.
2. For each app, in the main checkout with the finished tool: `gikh to-yiddish .mode-a/<app>/Sources -o Examples/<app>/Sources --project Examples/<app> --module <TextTool|RecipeBook|WeatherCharts|Library|GikhViewer>` then `gikh fmt Examples/<app>`; for the viewer also `gikh to-yiddish .mode-a/viewer/Harness -o Examples/viewer/Harness --project Examples/viewer --module GikhViewer` then `gikh fmt Examples/viewer/Harness` (W09x.3 runs the dictionary through a copy; the `--project` dictionary may gain entries here: commit them).
3. `Examples/<app>/mode-a.sha256`: `(cd .mode-a/<app>/Sources && shasum -a 256 *.swift)`; viewer appends `shasum -a 256 Harness/main.swift` run from `.mode-a/viewer`. Same bytes go into `evidence/W09/<app>/mode-a-sources.sha256` by the W09x.2 evidence run.
4. Rerun the trial-dependent texts against the real conversion: cli names in `transcript.sh` (compare with `Examples/cli/Sources/Commands.gikh`), the charts picker case names in `screens.tsv`, the viewer sample names; run W09x.1 and, if needed, `checklist_lines.py`.
5. Viewer: `python3 -I Examples/viewer/tools/make-keywords.py` after any lexicon change (W09e.6 `--check`), and `GIKH=<gikh> python3 -I Examples/viewer/tools/make-samples.py` only if the samples' wording changes.
6. cli: with a compiling Yiddish build, `cd <scratch with Samples/> && bash Examples/cli/transcript.sh <exe> > Examples/cli/expected-transcript.txt`, then W09a.8 (transcript_names.py proves it differs from the English one only by derived names).
7. GUI queue: evidence for W09x.2, tune the guessed coordinates of `screens.tsv`, look at every screenshot.
8. Words first: `Defaults` and the sense of `set` (F6), the harness's 13 words (E3).

## 7. Cleanup

Deleted: workspace `.build` (the built `gikh`), scratch `tree/.build`, the cli build (`clibuild`), all xcodegen output. Left in scratch: source copies only (`tree`, `trial`, `modea`, run logs in `runs/`). `du -sh`: workspace 23M, scratch 24M. `python3 -I scripts/testlock.py verify`: 1022 locked files verified.

VERDICT: DONE
