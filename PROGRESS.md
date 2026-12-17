# Gikh — progress map

Working branch: **`attempt-003`** (a jj bookmark, off `main` at `18fae58`; this is a colocated jj
repository and work is jj-native, see D-0007). Orchestrator: claude-fable-5-2.
Last updated: 2026-12-06T20:50Z. **Resumed on 2026-12-14 at the user's word (D-0151), two agent lanes at a time.**

What to build: [`gikh-design_5.md`](gikh-design_5.md). How: [`gikh-handover.md`](gikh-handover.md).
Decisions: [`DECISIONS.md`](DECISIONS.md). Tasks: [`tasks/`](tasks/). Evidence: [`evidence/`](evidence/).
Run every check: `scripts/check.sh`.

## Waypoint ladder

| Waypoint | Goal | Status |
|---|---|---|
| **W00** Scaffolding | Infrastructure every later waypoint relies on | **done** — tag `w00-done` (`6fdb74b`), pushed |
| **W01** Toolchain risk spike | Prove every build path and naming assumption | **done** — tag `w01-done` (`abd5e30`), pushed |
| **W02** Orthography and lexicon core | Orthography and lexicon rules, implemented and proven | **done** — tag `w02-done` (`abd5e30`), pushed |
| **W03** Mode B lexer and parsing | Mode B text → parse tree with every name's role known | **done** — tag `w03-done` (`d07dceb`), pushed |
| **W04** B→C, build plugin, `gikh compile` | Real Mode B compiles; errors point back at it | **done: tagged `w04-done` at `f018fdd`** (full check with the GUI check, 55 of 55, `evidence/W04/check.log`; the hello app's screenshot `evidence/W04/hello-app.png`); independently reviewed |
| **W05** `gikh fmt`, bidi annotator, `gikh verify` | One official form; byte-exact round trips | **done: tagged `w05-done` at `6e4243a`** (full check with the GUI check, 62 of 62, `evidence/W05/check.log`); independently reviewed |
| **W06** A↔B | Import English Swift; render Yiddish for English readers | **done: tagged `w06-done` at `6ba4e1f`** (full check with the GUI check, 71 of 71, `evidence/W06/check.log`); independently reviewed twice |
| **W07** ביבליאטעק generator and modules | The framework layer, generated, renames only | **done: tagged `w07-done` at `486d64c`** (2026-12-02; every non-GUI check through W08 (`evidence/W08/check-non-gui-486d64c.log`) and the GUI checks W01.6, W01.8, W04.4b (`evidence/W08/check-gui-486d64c.log`) pass at that commit); independently reviewed three times |
| **W08** Tooling | The rest of the command-line tools | **done: tagged `w08-done` at `486d64c`** (2026-12-02; every non-GUI check through W08 (`evidence/W08/check-non-gui-486d64c.log`) and the GUI checks W01.6, W01.8, W04.4b (`evidence/W08/check-gui-486d64c.log`) pass at that commit). Follow-ups that did not block the tag: task 0130 (F3, F5), the review of tasks 0138 to 0141 |
| **W09a** Example: CLI tool | 100% Yiddish, transpiler-produced, built and running | converted, builds and runs in Yiddish, no name left English; every check passes (.8 since D-0169, .11 on its known-differences list of 13 lines, D-0168) |
| **W09b** Example: SwiftUI app | 100% Yiddish, transpiler-produced, built and running | converted, builds in Yiddish. Open: .8, .9 (screen). .11 passes on its list (3 lines), .12 passes (D-0168) |
| **W09c** Example: Charts app | 100% Yiddish, transpiler-produced, built and running | converted, builds in Yiddish. Open: .8, .9 (screen). .11 passes on its list (4 lines; the key-path line under the guarded kind KEYPATH-AS-FUNCTION, D-0171) |
| **W09d** Example: SwiftData app | 100% Yiddish, transpiler-produced, built and running | converted, builds in Yiddish. Open: .8, .9 (screen). .11 passes on its list (1 line, D-0168) |
| **W09e** Example: Gikh code viewer | 100% Yiddish, transpiler-produced, built and running | converted, builds in Yiddish. Open: .8, .9 (screen). .11 passes on its list (8 lines, D-0168) |
| **WR** Release (the user, 2026-12-14; D-0149) | Packaged and installable: a fresh session installs Gikh and builds the five apps from a spec | merged, works locally: Homebrew formula, trimmed release repository, per-module products; the acceptance run of 2026-12-15 built the five programs; WR.1 to WR.7. Open: screenshots, publishing (waits for the user: a license) |
| **W10** Code viewer features | Everything the design doc asks of the viewer, with evidence | tests first done and locked (`docs/w10-test-plan.md`, D-0170); the viewer already has all five features in code; 0 of 6 checks pass: every one needs the screen, W10.3 also needs the harness to build in Yiddish (task 0222) and one colour changed (task 0223) |
| **W11** First fallback-reduction pass | Fewer English names in Mode C, one class at a time | tests first done and locked (`docs/w11-plan.md`, D-0172). Baseline: 214 English names (cli 33, swiftui 44, charts 36, swiftdata 76, viewer 25). The cut: Yiddish declarations of five macros take it to about 155 (task 0227); the other classes close as wontfix with reproducers (0228, 0229). 12 of the 17 fallback tasks are closed wontfix on reproducers and behaviour proofs (D-0173, D-0175). 0 of 3 checks pass |
| **W12** Final audit | Everything verified from scratch; report for the user | not started |

## Last waypoint reached: W08 — Tooling

`w07-done` and `w08-done` were tagged at `486d64c` on 2026-12-02 and pushed (D-0119): every
non-GUI check through W08 and the GUI checks W01.6, W01.8 and W04.4b pass at that commit
(`evidence/W08/check-non-gui-486d64c.log`, `evidence/W08/check-gui-486d64c.log`). W09 is in work:
35 of its 64 checks pass at the head; the two W09 checks shared by all apps (W09.0, W09.13) pass.
The sections on W00 to W03 below are kept as written when those waypoints were reached.

## W00 — Scaffolding (reached first)

`scripts/check.sh` passes in full: 10 lines, 0 failures (`evidence/W00/check-full-pass.log`).
Tag `w00-done` and branch `attempt-003` are on the remote at `6fdb74b`
(`evidence/W00/ls-remote-after-tag.txt`). Tasks: 7 done, 0 open.

| Check | What it proves | Result |
|---|---|---|
| LOCK | Every file under `Tests/` and `scripts/` matches `Tests/tests.lock` | PASS |
| LOCK-PINNED | The same, judged by the newest waypoint tag's copy of the verifier | PASS |
| W00.1 | `swift build` (with tests), warnings as errors | PASS |
| W00.2 | `check.sh` prints PASS/FAIL per check, fails on any FAIL | PASS |
| W00.3 | Lock verifier rejects edited, unlocked, missing, symlinked files | PASS |
| W00.4 | Task files are valid | PASS |
| W00.5 | This ladder and the decision-log template exist | PASS |
| W00.6 | Branch pushed, `w00-done` tagged | PASS |
| W00.7 | `swift test` runs exactly the expected tests (added by D-0010) | PASS |
| LOCK-AFTER | The lock still holds after every check ran | PASS |

**What happened in W00.** The scaffolding was built in one pass. An independent reviewer then
attacked the test lock and the check runner over six rounds (`evidence/W00/review*.md`),
refusing sign-off twice. Each round's holes were fixed (D-0010, D-0011, D-0012): `scripts/` is
locked like the tests, each check is a standalone script, the runner verifies the lock itself
(before, after, and with the last tag's verifier), and a check that changes the working tree
fails. The lock-change process (decision entry → reviewer sign-off → `Lock-Change:` trailer) was
used for real twice. Risks that remain are listed in D-0011 and D-0012 for you to judge.

## W01 — Toolchain risk spike: reached

`scripts/check.sh` passes in full at `abd5e30`: 29 lines, 0 failures, with the screen unlocked
(`evidence/W02/check-full-pass.log`). Screenshots: `evidence/W01/xcode-hello.png`,
`evidence/W01/xcode-yiddish.png`. You ruled on module names (D-0022). Tags `w01-done` and
`w02-done` go on `abd5e30` once the last review is in (D-0023).

| Check | What it proves | Result |
|---|---|---|
| W01.1 _(stop)_ | Target with Hebrew letters, leading ״, internal ־ builds; another target imports it by name | PASS for the target name; the compiled module is `_פרוב_מאדול`. Settled by your ruling: B→C writes the mangled name (D-0022) |
| W01.2 _(stop)_ | A Yiddish-named module re-exports Foundation | PASS |
| W01.3 _(stop)_ | Type `״דאטן` and local `דאטן` coexist; declared names with ״ and ־ compile (W01.3b) | PASS |
| W01.4 _(stop)_ | A `.gikh`-only package builds through the plugin; nothing generated outside `.build/` | PASS |
| W01.5 | `gikh compile hello.gikh` produces a working executable | PASS |
| W01.6 _(stop)_ | xcodegen SwiftUI app from one `.gikh` builds, launches, screenshot | PASS, screenshot saved |
| W01.7 _(stop)_ | A deliberate error is reported at `<file>.gikh:N` by `swift build` and `xcodebuild` | PASS (`main.gikh:7`, `error.gikh:16`) |
| W01.8 _(stop)_ | Xcode app with Yiddish product and target names builds and launches | PASS as `״העלא־אפ.app`, screenshot saved |

Tasks (W01): 7 done.

**What the spike found** (full reports: `evidence/W01/spike-report.md`, `checks-report.md`):

- Every build path works: SwiftPM plugin, `gikh compile`, and Xcode through the same plugin via
  xcodegen. Generated Swift stays under `.build/`. Errors point at the `.gikh` line in both
  `swift build` and `xcodebuild`.
- Yiddish type, function and variable names with ״ and ־ compile and run, and `״דאטן` (type)
  and `דאטן` (variable) coexist as the design says.
- **Module names are the exception:** SwiftPM turns ״ and ־ into `_` (D-0014).
- Xcode accepts a Yiddish target and product name; only the bundle identifier must be ASCII.
- Plugin builds print a build-system warning about `.gikh` files that warnings-as-errors does
  not catch (task 0018).

## W02 — Orthography and lexicon core: reached

| Check | What it proves | Result |
|---|---|---|
| W02.0 | Lexicon files load; every validation rule rejects what it should | PASS (25 tests) |
| W02.1 | Every allowed pointed letter normalizes to the stored form; idempotent | PASS (13) |
| W02.2 | A name with a format character is rejected, with its position | PASS (7) |
| W02.3 | Final forms at the end of every word, including before a maqaf | PASS (5) |
| W02.4 | English → Yiddish → English identical for the fixture names | PASS (12) |
| W02.5 | Known spelling variants rewritten; unknown words untouched | PASS (6) |
| W02.6 | Colliding Yiddish form or signature in one namespace fails loading | PASS (14) |
| W02.7 | Canonical wins over suggested; the conflict is reported | PASS (14) |
| W02.8 | The lexicon check reports exactly the missing words | PASS (15) |
| W02.9 | The real `lexicon/` loads cleanly | PASS |

How it was done: a designer wrote the format, API skeleton and test plan (D-0017); a second
agent wrote 111 tests from the plan and they were locked; a third implemented against them and
could not touch them. The implementer found one test that contradicted itself (a row count of
33 for a 34-row table) and left it failing; it was fixed through the lock-change process with an
independent sign-off (D-0018). An independent reviewer then agreed on W02.1–W02.8, probed the
implementation with its own inputs and found it honest (`evidence/W02/review.md`). Its other
findings are tasks 0026–0032 (D-0020).

Tasks (W02): 6 done; translation drafting continues. Follow-ups: 0026–0030 done (D-0026); 0031 waits for you; 0032 done (D-0028).

## W03 — Mode B lexer and parsing: reached

Design accepted (D-0021): `docs/mode-b-lexer.md`, `docs/w03-test-plan.md`, API skeleton. 81
test functions and 66 fixtures were locked first (`evidence/W03/tests-report.md`); the
implementation then passed all of them without any lock change. `scripts/check.sh` passes in
full on the committed tree: 37 lines, 0 failures, GUI checks included
(`evidence/W03/check.log`). The compiled keyword table now has all 115 keywords (32 canonical,
83 suggested; `nonsending` joined the list by D-0029); the last 14 were drafted on 2026-11-28 (task 0039, `QUESTIONS.md` C3).

An independent reviewer agreed on W03.1–W03.6 after about 80 probes of its own
(`evidence/W03/review.md`). It found one real defect by probing, a `$` inside an identifier
splitting the name (task 0041), and asked for the implementer's readings to be recorded, which
is now D-0025. Follow-up tasks: 0038–0043.

## Percent done

**Measure:** exit checks that pass, out of all exit checks of W00 to W12 as the handover and
`scripts/checks/` list them today: 167 (W00 to W08: 89; W09: 65; W10: 6, W11: 3, W12: 4, not
scripted yet). A waypoint's checks count as passed from its tag on; W09's by the last run of
each check on the head. It is a count of checks, not of effort: the checks still open in W09
are the hard ones, and the total moves when checks are added. A row is added at every waypoint
tag, at every merge that changes the count, and at least once a day.

**Since 2026-12-16T17:45Z (D-0177) the total also counts open tasks no check covers**, so that
work found in review moves the figure: a large task counts 3 units, a small one 1, a task
that only lacks a review, a ruling or a log line 1, all deferrals together 2. A unit is earned
when its task is closed with evidence (or, for a deferral, when the reason is recorded in
`DECISIONS.md`). A task filed later adds its units to the total, and the row says so. Rows
before that time use checks alone; both figures are given in status reports.

| When (UTC) | Passed | Of | Percent | What changed |
|---|---|---|---|---|
| 2026-11-28T03:19Z | 7 | 166 | 4 % | W00 tagged |
| 2026-11-28T05:05Z | 33 | 166 | 20 % | W01, W02 tagged |
| 2026-11-28T06:18Z | 42 | 166 | 25 % | W03 tagged |
| 2026-11-29T02:20Z | 65 | 166 | 39 % | W04, W05 tagged |
| 2026-11-29T18:29Z | 74 | 166 | 45 % | W06 tagged |
| 2026-12-01T09:49Z | 89 | 166 | 54 % | W07, W08 tagged (W09's own checks not counted in the rows up to here) |
| 2026-12-02T16:26Z | 121 | 166 | 73 % | W09: 32 of 64 pass (all five apps build in Yiddish). Open in W09: .2 and .3 of every app (10; question I8), .10 (5; task 0148), .11 (5), .8 and .9 of the GUI apps and W09a.8 (9; screen locked, task 0154), W09b.12, W09e.5 (task 0150), W09.13 (task 0156, in work) |
| 2026-12-02T17:13Z | 122 | 166 | 73 % | W09.13 passes (task 0156 merged, D-0135). Open in W09: 31 |
| 2026-12-02T17:42Z | 124 | 166 | 75 % | W09a.10 and W09e.10 pass (the fallbacks table; lock change D-0136). Open in W09: 29 |
| 2026-12-06T20:50Z | 124 | 166 | 75 % | No change. All agent work stopped on 2026-12-02T19:05Z (usage limit, until 2026-12-08 17:00 Pacific); paused by the user on 2026-12-06. W09b.8 and W09c.8 passed in a run of 2026-12-02 whose evidence is not committed, so they are not counted |
| 2026-12-15T07:40Z | 127 | 166 | 77 % | W09b.10, W09c.10 and W09d.10 pass (the reviewed lock change D-0140 on the fallbacks check). Open in W09: 26 |
| 2026-12-15T10:30Z | 116 | 166 | 70 % | Full run on the merged spelling pass: 112 passed. Lost: W00.3 (the orchestrator's mixed commit ab368348), W07.1, W07.9, W08.1, W08.4, W09a.10 to W09e.10 and one more W09 line (the SDK moved to 27.3, D-0154). Kept as before: three GUI checks not run (screen locked), W00.7 (red by design) |
| 2026-12-15T12:05Z | 125 | 166 | 75 % | W07.1, W07.9, W08.1, W08.4 and W09a.10 to W09e.10 pass again in the main checkout at 74ea4427 (SDK 27.3 golden inputs, D-0155; fresh app builds). W09a.7 failed once (xcodebuild killed on its first call after the Xcode update, `evidence/spurious/`), passed on rerun. Still lost: W00.3 (commit ab368348) and one W09 line not yet traced |
| 2026-12-16T06:40Z | 126 | 166 | 76 % | W00.3 passes again (the mixed commit split). The release work, part 2 of the spelling pass and the fix of task 0204 are merged (D-0164, D-0165); none of them is one of the 166 checks |
| 2026-12-16T09:10Z | 137 | 166 | 83 % | W09a.2 to W09e.2 and W09a.3 to W09e.3 pass on fresh evidence of the English originals (lock change D-0166; the four screenshots looked at by the orchestrator); W09e.5 passes (task 0150). Open in W09: 18 |
| 2026-12-16T10:05Z | 138 | 166 | 83 % | W09a.9 passes (the cli's expected transcript and transcript script in the new spelling). The suite has no failing test (D-0167). Open in W09: 17 |
| 2026-12-16T10:35Z | 137 | 166 | 83 % | Correction: W08.1 fails since task 0150 reworded a comment of the viewer's original without the matching golden of W08.1 (found by the review of task 0154, `evidence/W09/0154-review.md`). The fix goes with the lock change of task 0154 |
| 2026-12-16T11:25Z | 143 | 167 | 86 % | W09a.11, W09b.11, W09d.11, W09e.11 pass on reviewed known-differences lists, W09b.12 passes, the new self-test W09.14 passes (lock change D-0168; the total grows by one). Open in W09: 10 (a.8; the eight screen checks; c.11 on one key-path line). W08.1 open until the lock change of task 0154 |
| 2026-12-16T12:10Z | 145 | 167 | 87 % | W09a.8 passes (the cli's help line breaks alike in both builds) and W08.1 passes again (lock change D-0169, two checksum lines). Open in W09: 9 (the eight screen checks; c.11 on one key-path line) |
| 2026-12-16T14:40Z | 146 | 167 | 87 % | W09c.11 passes (D-0171). Every W09 check that needs no screen passes. Open in W09: the eight screen checks. W10: tests first locked, 0 of 6 |
| 2026-12-16T17:45Z | 146 | 237 | 62 % | **The measure changes (D-0177, on the user's word): the total now includes the work the triage of open tasks found and no check counts.** 70 units are added for the 69 tasks still open (`evidence/W12/open-tasks-triage.md`): 13 large at 3 units (39), 24 small at 1 (24), 3 that lack a review or a PASS line (3), 2 that wait for the user (2), the 19 deferrals as one decision (2); the 4 screen tasks and the 4 superseded ones add nothing (the W10 checks and task 0183 already count them). No check moved: by checks alone it is still 146 of 167, 87 % |
| 2026-12-16T18:35Z | 148 | 237 | 62 % | First screen run of the W09 checks (the user unlocked the screen for two hours): W09c.8 and W09e.8 pass. Fail: W09b.9 (4 of 14 screens: rows 3 and 4 change nothing, row 14's button title is not found, row 11 is manual), W09c.9 (3 of 15: `screens.tsv` still has the spelling of before D-0153 in row 6, row 8 clicks a toggle as a button, row 9 changes nothing), **W09d.8 (the Yiddish swiftdata app aborts at launch inside `ModelContainer`'s store loading: task 0178, known since 2026-12-02, now shown in the app itself)**, W09d.9 (follows from d.8), W09e.9 (row 4, task 0224). W09b.8 was stopped while it waited on a package lock held by the orchestrator's own W00.7 run; rerun pending. By checks alone: 148 of 167, 89 % |
| 2026-12-16T18:50Z | 149 | 237 | 63 % | W09b.8 passes on its rerun (the Yiddish swiftui app launches and stays up). By checks alone: 149 of 167, 89 % |
| 2026-12-16T19:50Z | 151 | 237 | 64 % | First screen run of W10 (task 0224): W10.2 and W10.5 pass with the locked scripts as they are; five screenshots in `evidence/W10/screens/`, each looked at by the lane and four by the orchestrator (only the viewer's own window). W10.4 passes only with a proposed tuning of three locked files (folder rows are headings to the Accessibility API; arrow keys do not expand a folder), not yet reviewed, so not counted. W10.3 fails on the two known defects of task 0223; W10.1 part (b) needs the user. By checks alone: 151 of 167, 90 % |
| 2026-12-16T20:00Z | 151 | 238 | 63 % | **Found at the screen, the total grows by one: the viewer aborts when a second file is selected in the sidebar** (task 0233, small until the cause is known; W09e.9 gets four of five screenshots and then the app is gone; a crash report both times). Row 4 of the viewer's steps works since task 0224. By checks alone: 151 of 167, 90 % |
| 2026-12-16T20:25Z | 151 | 239 | 63 % | The step files of the screenshot checks corrected (`evidence/W09/screens-report.md`): W09b.9 now lacks only row 11 (the manual pinch, the user's), W09c.9 lacks rows 4 and 9 (chart selection follows the pointer; a hover step is needed: task 0234, one unit added). W09d.9 waits for task 0178, W09e.9 for task 0233. No check moved. By checks alone: 151 of 167, 90 % |
| 2026-12-16T20:45Z | 151 | 239 | 63 % | Both crashes diagnosed (D-0179). The swiftdata app: Core Data takes no entity or attribute name that is not ASCII, so Mode C must give a `@Model` class and its stored properties ASCII names (task 0214, already counted as large; question L1). The viewer: the ORIGINAL aborts at a third pane in a 900 pt window; one line, in the edit of task 0223. No unit added or earned |
| 2026-12-16T22:20Z | 153 | 239 | 64 % | W10.4 and W09c.9 pass on the clean tree after the reviewed lock change D-0181 (headings, the triangle click, the `hover` step). By checks: 153 of 167, 92 % |
| 2026-12-16T23:00Z | 152 | 239 | 64 % | W00.7 (the whole test run) fails at the tip and is taken out of the count: the 63 tests-first T0183 tests are red by design until the twin lands, and the count files are 174 short (the review of task 0227 measured both). Task 0227 is reviewed (approve with changes), not merged yet. By checks: 152 of 167, 91 % |
| 2026-12-16T23:25Z | 155 | 239 | 65 % | Task 0227 merged with its reviewed lock change (D-0182): three units earned (large task done). English names in Mode C 214 -> 155. The screen checks are owed again on the merged tree. By checks: 152 of 167, 91 % |
| 2026-12-17T02:15Z | 155 | 239 | 65 % | Task 0214's model part merged with its reviewed lock change (D-0184): the swiftdata app's model layer opens a store, in memory and on disk, without the screen. No unit is taken until W09d.8 and W09d.9 pass at the screen. By checks: 152 of 167, 91 % |
| 2026-12-17T03:40Z | 155 | 221 | 70 % | The user ruled six large open tasks out of the first release (D-0187): 18 units leave the total; nothing earned. By checks: 152 of 167, 91 % |
| 2026-12-17T04:20Z | 158 | 221 | 71 % | The twin merged on its review (D-0189): three units earned (large task done). The seven screen checks pass again on the merged tree. W00.7 is to be run with the eight new count files. By checks: 152 of 167, 91 % |
| 2026-12-17T04:35Z | 160 | 221 | 72 % | At the screen: W09d.8 passes (the swiftdata app launches; task 0178 done) and W09e.9 passes (the viewer's screenshots, row 5 with three added panes; task 0233 done): two checks earned, the tasks are covered by them. The seven earlier screen checks pass again on the merged tree. W09d.9 at its first run: 9 of 13 rows. By checks: 154 of 167, 92 % |
| 2026-12-17T04:50Z | 161 | 221 | 73 % | W10.3 passes at the screen (the highlighter's cases and the colour distances, after the one edit of the viewer's original); W09e.2 passes again on the rebuilt original. By checks: 155 of 167, 93 % |
| 2026-12-17T05:35Z | 162 | 221 | 73 % | W00.7 passes again (the whole test run, 1507 tests, with the eight count files and the twin). W09d.9: 12 of 13 rows after the steps were tuned; row 4 is a defect of the example itself (a tag row cannot be selected, English and Yiddish alike), a lane is on it. By checks: 156 of 167, 93 % |
| 2026-12-17T06:25Z | 161 | 221 | 73 % | The tag-row edit of the swiftdata example merged on its review (D-0190). W09d.8 leaves the count until it passes again on the edited app (D-0190 item 4). By checks: 155 of 167, 93 % |
| 2026-12-17T06:45Z | 163 | 221 | 74 % | At the screen after the tag-row edit: W09d.8 passes again and W09d.9 passes twice in a row (all 13 rows); W09d.2 passes on the rebuilt original. The row 4 screenshot of the passing run is not kept (the check removes its directory): backlog. By checks: 157 of 167, 94 % |
| 2026-12-17T07:30Z | 163 | 221 | 74 % | The release candidate (D-0194): the second acceptance run collected, WR.1 to WR.7 pass, W00.7 passes; none of the release checks is one of the 167. By checks: 157 of 167, 94 % |

## English fallbacks left in the example apps

Occurrences/distinct English names in each app's Mode C, by class, as check W09x.10 counts them
(task of each class: `bibliotek/manifest.yaml`, `fallbackTasks`). The check fails when a row here
differs from what it computes.

<!-- W09-fallbacks:begin -->
| App | requirement | override | enum-case-pattern | variadic | untranslated | unsupported | macro | macro-argument | selector | implicit-name | builtin-label | tuple-label | attribute | key-path | model-name |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cli | 14/3 | 0/0 | 0/0 | 16/2 | 0/0 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 2/2 | 0/0 |
| swiftui | 24/6 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 2/1 | 1/1 | 1/1 | 1/1 | 0/0 |
| charts | 18/3 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 5/1 | 0/0 | 0/0 | 0/0 | 0/0 |
| swiftdata | 10/2 | 0/0 | 0/0 | 3/3 | 0/0 | 0/0 | 10/6 | 15/7 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 8/3 | 140/16 |
| viewer | 17/9 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 3/2 | 0/0 |
<!-- W09-fallbacks:end -->

## How far there is to go

The guess written here on 2026-11-28 (14 to 24 hours for everything) was wrong: W00 to W08 took
four days and W09 has taken five more so far, two thirds of it spent on meaning-preserving
corners that only the converted apps showed (overload ranking, own initializers on library
types, key paths, resolution parity). No new figure is given with confidence. What is left:

| Stretch | What it needs |
|---|---|
| W09, 29 checks | The user's answer to I8 (10 checks); an unlocked screen (9); one review of a lock change (3, task 0148); the known-differences list and the subscript fix (5, tasks 0184, 0158, 0172); tasks 0150 and 0172 (2). Also before `w09-done`: the English-labelled twin (task 0183) and the review of task 0156 (task 0177) |
| W10, 6 checks | The viewer's features; not started, checks not scripted |
| W11, 3 checks | The first fallback-reduction pass; not started |
| W12, 4 checks | The final audit from scratch; not started |

At one agent lane at a time this is days, not hours.

## Running right now

**Resumed on 2026-12-14** (D-0151). The 15-minute loop runs again.

| Lane | Task | Workspace | Started |
|---|---|---|---|
| (nothing) | the release candidate is ready (D-0194); waits for the user's go at the weekend | | 2026-12-16 |
| (orchestrator) | waits for the screen: W09d.2 rebuilt, W09d.8, W09d.9 twice, after the tag-row edit (D-0190) | main checkout | 2026-12-16 |
| (orchestrator) | the eight W09 screen checks, one after another, by a runner that waits for an unlocked screen (15 minutes at most per check) | main checkout | 2026-12-16 |
| (held) | **One lane at a time since 2026-12-16T18:00Z, on the user's word (a second only for a task that needs it; the weekly token allotment).** Next in line, not started: the implementer of task 0183 (tests locked: 73, 63 red) | `.worktrees/t0183b` | |

Two lanes at the user's word (D-0151 item 4). After the spelling lane: part 2 (tasks 0189, 0188), then the list below. Pushed head: `857a7fa` or
later; the main working copy is clean. When work resumes it is one agent lane at a time
(D-0110, D-0134), with the orchestrator's own shell runs beside it.

**What stopped it.** The last lane (tests-0183b) was cut off by the usage limit on
2026-12-02T19:05Z; the limit lasts until 2026-12-08 17:00 Pacific. The user then stopped all
background agents.

**On disk but not yet taken into the branch:**

| What | Where | State |
|---|---|---|
| Held tests and prototype for the English-labelled twin (task 0183, D-0139) | workspace `.worktrees/t0183`; report `evidence/W08/0183-twin-report.md` there | The report ends `VERDICT: DONE`, but its section 10 says the follow-up of D-0139 was not started by the first author and section 11 is the successor's. Not read or verified by the orchestrator |
| GUI run of 2026-12-02 | scratch, outside the repository | W09b.8 and W09c.8 passed. W09b.9 stopped (the app was not frontmost), W09c.9 and all of W09d and W09e did not run (the screen locked). Screenshots are looked at before any is committed |
| Proposed lock change for the fallbacks table (task 0148) | `evidence/W09/0148-proposed-lock-change/`, trial `evidence/W09/0148-trial.log` | Written by the orchestrator, so it needs an independent review. D-0140 is reserved for it |
| English originals' final evidence | scratch, outside the repository | Waits for question I8 |

**First things on resume, in order:**

1. Record the user's decision of 2026-12-06 on resolution parity in `DECISIONS.md` (the check
   passes on no unexplained difference; a reviewed known-differences list), then task 0184.
   Task 0185 (backlog) brings the lists to empty.
2. Read and verify the twin's tests (task 0183), lock them, implement, independent review.
3. One reviewer lane: the lock change of task 0148, then task 0177 (the review of task 0156,
   which was merged before a review).
4. The GUI checks W09a.8 and .8/.9 of the four GUI apps, whenever the screen is unlocked.
5. Then tasks 0158, 0172, 0150, 0154, 0157 and the rest of the open list, and W10 to W12.

**Red at the head on purpose** (tests locked before their fixes): 21 tests of the suites
`T0157_*` and `T0158_*` (D-0132). Everything else passes: 1115 tests in all; 1226 locked files.

**Tasks (counted 2026-12-16, 231 files):** 65 open, 4 in review, 145 done, 17 closed as wontfix. A triage of the 96 that were not closed is in `evidence/W12/open-tasks-triage.md`; 27 of the 30 it classed as already done were verified against the tree and closed (`evidence/W12/closeout-report.md`; 0119 and 0123 lack an independent review, 0201 lacks a PASS line for four checks). Of the 69 left: 24 small, 13 large, 19 candidates to defer with a recorded reason, 4 wait for the screen, 2 for the user, 4 are superseded by task 0183 or the known-differences lists and close with them, 3 as just named. W12.2 allows an open task only when it is deferred with a reason in `DECISIONS.md`.

**Standing rules for GUI work:** the screen must be unlocked; a lock is never worked around; no
`caffeinate`; no screenshot showing a file panel, the desktop or another app goes into the
repository (it is public).

**Interruptions so far**, none of which lost work:

- 2026-11-28, about 06:14Z to 20:26Z: a reviewer went idle without a report and the orchestrator
  did not notice. The handover's "Running unattended" section is the fix.
- 2026-11-28 and 2026-11-29: the Mac slept twice (21:37Z to 22:11Z; about 06:50Z to 17:20Z).
  The run only moves while the Mac is awake.
- 2026-11-28 22:34Z to 2026-11-29 01:04Z, 2026-11-29 02:39Z to 06:15Z, 2026-11-29 about 21:10Z
  to 21:28Z, 2026-11-30 about 07:10Z to 16:25Z, 2026-12-01 14:28Z to about 01:00Z: usage
  limits. Agents in flight were cut off and resumed.
- 2026-11-30, about 05:44Z: the disk filled up with ten agents building; fourteen lanes at once
  had driven the load average to about 390. Since then lanes are throttled (D-0091, D-0094).
- 2026-12-02, 08:00Z and 13:45Z: two more cut-offs (D-0128, D-0134).
- 2026-12-02T19:05Z to now: the usage limit until 2026-12-08, then the pause.
- One breach of the GUI hold (2026-11-28): the W04 designer launched an app, having been briefed
  before the hold. Every brief since carries the rule.

The story of each waypoint (what was merged where, what each review found) is in `DECISIONS.md`,
`evidence/W0N/` and the history of this file.

## Decisions

All entries of [`DECISIONS.md`](DECISIONS.md) are classified since 2026-12-06 (its section
"How entries are classified"): what each addresses, whether it is about the output or only about
carrying out the work, and whether the user has reviewed it.

<!-- decisions-table:begin -->
| Addresses | output | execution | mixed | All |
|---|---|---|---|---|
| process | (0/**0**) | (2/**21**) | (1/**6**) | (3/**27**) |
| checks | (2/**28**) | (4/**22**) | (1/**8**) | (7/**58**) |
| design | (14/**65**) | (0/**0**) | (1/**2**) | (15/**67**) |
| code | (0/**33**) | (0/**0**) | (0/**4**) | (0/**37**) |
| examples | (0/**5**) | (0/**0**) | (0/**0**) | (0/**5**) |
| *All* | *(16/**131**)* | *(6/**43**)* | *(3/**20**)* | *(25/**194**)* |

Each cell is (reviewed by the user / entries). Counted through D-0194 by `tools/decisions_table.py`.
In effect: 152 fully, 33 partly, 9 not.
<!-- decisions-table:end -->

The latest:

- [D-0167](DECISIONS.md) tasks 0157 and 0158 merged (six locked files changed, reviewed): **no test is red any more**; the resolution-parity differences fall to 13, 3, 11, 1 and 8 lines
- [D-0166](DECISIONS.md) reviewed lock change: the evidence check of the English originals can renew its evidence; the ten checks W09x.2 and W09x.3 pass, and W09e.5
- [D-0165](DECISIONS.md) part 2 of the spelling pass and the fix of task 0204 merged and locked (five locked files changed, reviewed); the label-restoring rule kept for now
- [D-0164](DECISIONS.md) **a stopping rule for reviews** (one round; only findings that touch the apps or an ordinary program block); the release work merged; `fmt` and last letters stay as they are
- [D-0163](DECISIONS.md) the acceptance run of the release phase happened and built the five programs; what it showed; the third round on task 0204
- [D-0162](DECISIONS.md) the user: the build enforces no spelling style; the weather word stays; the release phase starts now; commit `ab368348` split and the branch force-pushed once
- [D-0161](DECISIONS.md) the label-restoring rule of 0204 stands back in a file importing an unknown module and under the facts opt-out (a silent case the review built)
- [D-0160](DECISIONS.md) part 2 after its second review: the build and `fmt` agree, one `fmt` call is one program, a project dictionary with two names on one word is an error
- [D-0159](DECISIONS.md) the repair of 0204 is in Yiddish to compiler for member forms; the facts opt-out unchanged; when `fmt` counts two names; held tests are corrected by their author
- [D-0158](DECISIONS.md) part 2 of the spelling pass after review: the build refuses a non-final last letter, `fmt` never joins two names, compound-entry collisions
- [D-0157](DECISIONS.md) the fixes of tasks 0193, 0194, 0197 merged after review; one loud regression accepted (task 0204)
- [D-0156](DECISIONS.md) part 2 of the spelling pass: a one-letter name keeps its letter; the choices its held tests pin
- [D-0155](DECISIONS.md) lock change: the W08.1 golden inputs regenerated for SDK 27.3; the SDK change turned out to be a reordering only
- [D-0154](DECISIONS.md) the macOS SDK moved to 27.3 under the build; ten checks fail on it; regeneration is task 0201
- [D-0153](DECISIONS.md) lock change: the spelling pass, part 1 (ligatures, YIVO pointing), reviewed and merged
- [D-0140](DECISIONS.md) reviewed lock change: the fallbacks check counts a keyword-table word that stands as an argument label; W09x.10 passes on all five apps
- [D-0152](DECISIONS.md) the spelling pass: `condition` is NOT yet צושטאַנד (it is already the word of `state`; your call); three smaller points
- [D-0151](DECISIONS.md) **the build resumes** at your word; resolution parity passes on a reviewed list of known differences; צושטאַנד as the weather sense of `condition` (tentative)
- [D-0150](DECISIONS.md) **your rulings on the release:** Swift package and Homebrew both; version differences only warn; generated Xcode projects; only the tool is published
- [D-0149](DECISIONS.md) **your instruction:** a release phase after W09 (a fresh session installs Gikh and builds the five apps from a spec)
- [D-0148](DECISIONS.md) **your rulings of 2026-12-14** on C2, C3, D1 to D12 and H3 (the command line stays English in ASCII)
- [D-0147](DECISIONS.md) **your rulings of 2026-12-14:** regex literals stay in the extended form (option 4 is backlog); no umbrella product, each app names the modules it imports
- [D-0146](DECISIONS.md) **your rulings of 2026-12-14:** `fmt` removes invisible characters in names (E1); the English evidence may be public (I8); the design document may be edited
- [D-0145](DECISIONS.md) **your ruling:** the keyword `guard` is היתר, the Hebrew word (carried out with task 0186)
- [D-0144](DECISIONS.md) **your rulings of 2026-12-09** on A4 to A8, B2 to B13 and C1 (tasks 0189, 0190)
- [D-0143](DECISIONS.md) **your ruling:** the name ביבליאָטעק goes away wherever it can; English `bibliotek` where a name is needed (noted only; task 0188)
- [D-0142](DECISIONS.md) **your ruling:** official spellings carry full YIVO pointing, as the Yiddish – QWERTY keyboard types it (task 0187)
- [D-0141](DECISIONS.md) **your ruling:** double vav, double yud and vav-yud are written as the ligatures װ ײ ױ (task 0186)
- [D-0139](DECISIONS.md) the own-initializer corner is settled by an English-labelled twin (D-0133 and D-0137 withdrawn)
- [D-0138](DECISIONS.md) task 0175 held; the twin is evaluated first
- [D-0136](DECISIONS.md) lock change: the fallbacks check knows the class `key-path`
- [D-0135](DECISIONS.md) task 0156 merged: key-path components of library members stay English
- [D-0134](DECISIONS.md) one lane at a time from 2026-12-02T16:20Z
- [D-0132](DECISIONS.md) tasks 0157 and 0158: the wrapper forms; tests locked
- [D-0124](DECISIONS.md) lock change: the resolution and witness helpers leave out four kinds of artefact
- [D-0119](DECISIONS.md) `w07-done` and `w08-done` tagged at `486d64c`

Decided by the user and not yet written as an entry: resolution parity passes on no unexplained
difference (2026-12-06; tasks 0184, 0185). D-0140 is reserved for the lock change of task 0148.

## Waiting for the user

Ten W09 checks wait for question I8; nothing else is blocked by a question. **Every open question is explained in [`QUESTIONS.md`](QUESTIONS.md)**; word and translation reviews are apart, in [`LEXICON-REVIEW.md`](LEXICON-REVIEW.md),
with examples, options, the default in use and the cost of changing it later. That file now opens with what needs your response, what is worth a look and what can wait; answered questions are at its end. In short:

| | Question | Default in use |
|---|---|---|
| A1–A3 | Ligatures; pointing; the library's name | **answered** (D-0141, D-0142, D-0143); to be carried out: tasks 0186, 0187, 0188 |
| A4–A8, B2–B13 | Final forms, compounds, `foundation`, invisible characters, the string escape, what a keyword is, reserved words, the smaller B defaults | **answered 2026-12-09** (D-0144); to be carried out: task 0189 |
| B1 | Regex literals: extended form only, or flip their slashes too? | **answered 2026-12-14: extended form only; flipping is backlog (D-0147, task 0191)** |
| D1–D12 | The wrapper library: wrap everything or a selection; what renames cannot translate; module names; macros; senses per symbol | see `QUESTIONS.md` section D |
| E1–E8 | The official form: stray markers, what builds check, numbers, comment lines, isolates, regexes, blank lines, **a keyword typed without its points** | see `QUESTIONS.md` section E |
| F1–F5 | The tools: what `lexicon --add` adds, grouping in `scan`, `--suggest`, underscored protocols, `to-hybrid` | see `QUESTIONS.md` section F |
| G1–G6 | English↔Yiddish: file names, choosing a sense, `#if DEBUG`, ambiguity, **visible text in the apps**, regexes | see `QUESTIONS.md` section G |
| H1–H6 | The example apps' visible text: 252 translated strings to review; English that remains at run time; typing pointed flag names | see `QUESTIONS.md` section H |
| C1 | Review the 66 keyword suggestions | in use as placeholders; more options for `default` and `init` are owed to you (task 0190) |
| C2 | Accepted risks in the test lock | see D-0011, D-0012 |
| C3 | Review the 18 words for the compound keywords (`will` → פֿאַרן first) | in use as placeholders |
| C4 | Review 221 common API words | in use as placeholders |
| C5 | Review 612 words for the example apps (type names, acronyms, direction words first) | in use as placeholders |
| C6 | Review the wrapper modules' names (what every `import` line says) | in use as placeholders |
| C7–C13 | Review the later word batches: 46 and 7 for the library, 18 for the viewer and ArgumentParser, 5 for overload families, `Defaults`, 3 attribute words, `damping` | in use as placeholders |
| H7 | Framework calls with no Yiddish form (a title given as a `String`) | the original stays English |
| I1–I3 | Screenshots of interactive states; Yiddish `.gikh` file names; Yiddish product names | see `QUESTIONS.md` section I |
| I5 | Charts: should time run right to left? | the system's behaviour is kept |
| I6 | A screenshot with your `~/Documents` folder names is in the pushed history | **answered 2026-12-14: not approved, nothing sensitive; history left as it is** (no rewrite without your explicit order) |
| I7 | May an agent open the viewer's Open panel to learn how a file panel looks to the screenshot helper? | no; the helper does without it |
| I8 | May the English originals' final evidence go into the public repository? | **answered 2026-12-14: yes (D-0146); committed.** The ten checks still fail: the evidence is of the originals as they were on 2026-12-01, and the originals have changed since (their source hashes differ). The evidence is redone after the spelling pass, which changes the originals again; the GUI part needs the screen |
| I9 | A generated "anchor" file in each app's build for two SwiftUI calls | yes |
| I10 | `wrappedValue` stays English in Mode B when written out | yes |
| I11 | How sound must Gikh be on an own initializer on `ModelContainer`, `Schema`, `ModelConfiguration`? | the twin (D-0139), with five documented limits |
| | The `/schedule` command typed without an action on 2026-12-01 | nothing scheduled |

Answered: module names (D-0022); jj workspaces for parallel agents (D-0024); the apps lay out right to left (I4, D-0079); resolution parity may pass on a reviewed list of known differences (2026-12-06).

**GUI checks need an unlocked screen.** Nine W09 checks wait for it (W09a.8 also for task 0154).

For information:

- Local `main` is one commit (`18fae58`, the v5 design docs) ahead of `origin/main`. Only
  `attempt-003` and the waypoint tags are pushed; `main` is not.
