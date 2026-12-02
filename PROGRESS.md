# Gikh — progress map

Working branch: **`attempt-003`** (a jj bookmark, off `main` at `18fae58`; this is a colocated jj
repository and work is jj-native, see D-0007). Orchestrator: claude-fable-5-2.
Last updated: 2026-11-30T04:50Z.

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
| **W09a** Example: CLI tool | 100% Yiddish, transpiler-produced, built and running | converted (D-0117, D-0118), no name left English; the Yiddish build passes (W09a.7); open: W09a.10, .11, the English evidence (.2, .3), GUI checks ◀ WE ARE HERE (all five) |
| **W09b** Example: SwiftUI app | 100% Yiddish, transpiler-produced, built and running | converted (D-0117, D-0118), no name left English; the Yiddish build fails (W09b.7: the compiler fails on `PlateStudioView`); .10, .11, .12 open |
| **W09c** Example: Charts app | 100% Yiddish, transpiler-produced, built and running | converted (D-0117, D-0118), no name left English; the Yiddish build fails (W09c.7); .10, .11, .12 open |
| **W09d** Example: SwiftData app | 100% Yiddish, transpiler-produced, built and running | converted (D-0117, D-0118), no name left English; the Yiddish build fails at link (task 0146); .10 (task 0148), .11 (task 0147) open |
| **W09e** Example: Gikh code viewer | 100% Yiddish, transpiler-produced, built and running | converted (D-0117, D-0118), no name left English; the Yiddish build fails (W09e.7: `Support/Info.plist` not found); .5 (task 0150), .10, .11, .12 open |
| **W10** Code viewer features | Everything the design doc asks of the viewer, with evidence | not started |
| **W11** First fallback-reduction pass | Fewer English names in Mode C | not started |
| **W12** Final audit | Everything verified from scratch; report for the user | not started |

## Last waypoint reached: W03 — Mode B lexer and parsing

W01, W02 and W03 were tagged and pushed on 2026-11-28 at about 20:41Z (D-0027;
`evidence/W03/ls-remote-after-tags.txt`). An independent reviewer reproduced the full run at
`abd5e30` (29 of 29) and agreed on every W01 and W02 criterion, W01.1 under your module-name
ruling (`evidence/W01/tag-review.md`). Its findings: `Spikes/` is not locked (task 0032, now due
before `w04-done`); no scripted check yet covers the module-name mechanism you chose (task 0017,
W04); the build system's "no rule to process file" warning (task 0018, W04).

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
`scripts/checks/` list them today: 166 (W00 to W08: 89; W09: 64; W10: 6, W11: 3, W12: 4, not
scripted yet). A waypoint's checks count as passed from its tag on; W09's by the last run of
each check on the head. It is a count of checks, not of effort: the checks still open in W09
are the hard ones, and the total moves when checks are added. A row is added at every waypoint
tag, at every merge that changes the count, and at least once a day.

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

## English fallbacks left in the example apps

Occurrences/distinct English names in each app's Mode C, by class, as check W09x.10 counts them
(task of each class: `bibliotek/manifest.yaml`, `fallbackTasks`). The check fails when a row here
differs from what it computes.

<!-- W09-fallbacks:begin -->
| App | requirement | override | enum-case-pattern | variadic | untranslated | unsupported | macro | macro-argument | selector | implicit-name | builtin-label | tuple-label | attribute | key-path |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cli | 14/3 | 0/0 | 0/0 | 16/2 | 0/0 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 2/2 |
| swiftui | 24/6 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 15/3 | 0/0 | 0/0 | 0/0 | 2/1 | 1/1 | 1/1 | 1/1 |
| charts | 18/3 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 13/3 | 0/0 | 0/0 | 0/0 | 5/1 | 0/0 | 0/0 | 0/0 |
| swiftdata | 10/2 | 0/0 | 0/0 | 3/3 | 0/0 | 0/0 | 40/11 | 15/7 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 8/3 |
| viewer | 17/9 | 0/0 | 1/1 | 0/0 | 0/0 | 0/0 | 4/3 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 3/2 |
<!-- W09-fallbacks:end -->

## How far there is to go

Observed pace under the unattended loop (from 20:30Z on 2026-11-28): a design takes an agent
about 40 minutes; a batch of tests, 10 to 20 minutes; an implementation against locked tests, 10
to 15 minutes for small work; a review, 10 to 30 minutes. With the designs of W05 and W07 and
the English originals of all five example apps prepared ahead, the remaining critical path is
roughly:

| Stretch | Rough guess |
|---|---|
| W04: tests and checks, implementation, review, tag | 2 to 3 hours |
| W05 and W07 (designed ahead), then W06 and W08 | 5 to 8 hours |
| W09: converting five apps, fixing what conversion finds | 4 to 8 hours |
| W10, W11, W12 | 3 to 5 hours |

**About 14 to 24 hours of wall-clock time; confidence: low.** The largest unknowns are how much
of the real framework surface W07 can wrap by renames alone, and how many transpiler and lexicon
fixes the example apps force in W09. The GUI checks that were queued behind the user's hold are running since 2026-11-30T04:50Z.

## Running right now

**If the machine went down:** nothing is lost that is on disk. Pushed head is `e2bd56a` or later;
the main working copy holds, uncommitted on purpose, only the reviewer's two unfinished report
files (`evidence/W07/0106-review.md`, `evidence/W08/0121-review.md`). Each lane's workspace and
report file say where it stood.

The build runs unattended under a 15-minute `/loop` (rules: `gikh-handover.md`, "Running
unattended"). Up to four agent lanes work at a time until 2026-12-02T16:20Z (D-0121, the user's word), then one again (D-0110); my own shell runs go beside them. As of
2026-12-02T07:15Z:

| Agent (model) | Task | Works in | Report file | Overdue after |
|---|---|---|---|---|
| tests-0183b | task 0183, D-0139: the held tests for the English-labelled twin, the prototype finished (two more call forms, the `#error`), red and green runs, the apps, mutations. Successor of tests-0183 (context limit) | `.worktrees/t0183` | `evidence/W08/0183-twin-report.md` §11 | 2026-12-02T21:00Z |
| (waits for the screen; locked again since about 06:20Z) | done while it was open: the tags (D-0119); cli W09a.7 and W09a.9 pass, W09a.8 has one wrapped help line (task 0154). The four GUI apps' W09x.8 and W09x.9 need a Yiddish build first (tasks 0146, 0151, 0155). The English evidence waits for QUESTIONS I8 and tasks 0150, 0154 | — | — | when an app builds and the screen is open |
| (queued, one at a time) | swiftdata is converted (D-0117); its failing non-GUI checks are next for the lane: W09d.7 (link error: the opaque result types of the wrappers of `tag(_:includeOptional:)` and `task(name:priority:file:line:_:)`), W09d.11 (58 lines resolve differently), W09d.10 (one report row, and the fallback table in this file). W09d.2 and W09d.3 wait for the English evidence (screen, QUESTIONS I8). Then convert the other apps for good, one at a time, in the plan's order (swiftdata, viewer, swiftui, charts, cli), each with its non-GUI W09 checks; the independent review of tasks 0138 to 0141 (D-0115); task 0131 (rule H2); tasks 0142, 0143, 0144, 0135, 0136, 0137, 0122 | — | — | as the lane frees up |

Done since the last table: the three lock changes D-0112, D-0113 and D-0114 are reviewed and
applied; every non-GUI check passes at `5a676ba` (87 of 87, W07.8, W08.1 and W09.0 among them:
`evidence/W09/check-non-gui-5a676ba.log`); 992 tests pass (my run at `8cb0992`); 1090 locked
files. The usage limit stopped all agent work from 2026-12-01 14:28Z to about 01:00Z. Waiting for
the user: QUESTIONS.md I7, I8, C13.

**W09 is planned (`docs/w09-test-plan.md`, D-0073).** Measured at the head by the design agent: the five apps go to Yiddish and back byte for byte (42 of 42 files); their Mode C has 134 per-file compile errors, 65 once the prepared words and the four types are in; the plan maps each of the 65 to a work item (P1 to P15). No app is converted for good until check W09.0 shows 0 errors. Lanes L1 and L2 are running, L5 has delivered; L6 (the `Examples/` skeletons) starts when disk allows; L0 (launching the English originals) follows the W05 rerun.

**Red at the head on purpose (tests locked before their fixes):** the positive cases of the 15 `T0104_` tests (task 0104), checks W04.11, W07.10 and W07.5; 5 of the 7 `W07_10_` tests (task 0106). Everything else passes: at `045b1bb` 697 tests run and the only failing suites are those two groups (`evidence/W06/0091-build-and-tests-045b1bb.log`); W06.9 passes.

**Machine load and usage (2026-11-30).** With fourteen lanes building, the load average reached about 390 on 10 cores and runs took two to eight times longer, though they passed. The usage limit then stopped every agent from about 07:10Z to 16:25Z. Since the restart nine lanes run; I keep it near that number. Lock changes applied: D-0076 (every check sets `NO_COLOR=1`). Waiting for its partner: the H2 change to `W07.8.sh` (review 17 says apply, in the same merge as the task 0106 generator fix).

**Eighteen more words are prepared, not merged** (the viewer's harness, ArgumentParser; translator-c, on top of the pair the regeneration lane is merging): `$CLAUDE_JOB_DIR/tmp/translate-c/lexicon/{suggested,candidates}.yaml` (SHA-256 `05b799bc…`, `a18a2881…`; canonical identical). They merge after the regeneration lane lands, with the library work of plan items P3 and P4. With them the cli and swiftui apps leave no name English; charts, swiftdata and viewer leave only `set`/`Set`, whose sense the manifest picks. Questions for the user: QUESTIONS.md C9.

**The disk filled up on 2026-11-30 at about 05:44Z** (494 MB free) with ten agents building. I deleted the build output of retired agents' workspaces and scratch (reports, goldens and prepared files kept), told every agent, and started a disk guard. Runs that were in flight then (the W05 GUI check run among them) are suspect until looked at.

**The library is regenerated (merged at `fe33a75`, 2026-11-30).** The translator's 53 words are in the suggested and candidates tiers (canonical untouched), the four types and `CGPoint.y` are selected (854 symbols; 830 wrapped, 24 unwrapped), no word is missing, and W07.5 passes again in the lane's own run (73 of 75 non-GUI checks there; the two failures were its older base). The five apps' Mode C compile errors fell from 134 to 65; with task 0104 the `print` and case-pattern ones go too. My own check run at the merged head is in `.worktrees/verify`. `w07-done` follows it; `w08-done` follows the task 0116 fix and the lock of the W08 checks (D-0077 item 4).

**W07 is implemented, checked and reviewed three times; it is tagged after W06.** The ביבליאָטעק generator (`gikh bridge`),
the generated library, the manifest, dictionaries 2 and 5, the interface diff. Its 67 tests,
seven checks and two fixtures were locked before the merge; `W07.2.sh` was corrected by its
author after its first real run; three `Package.resolved` files changed by a reviewed lock
change (D-0055); the implementer's 18 choices are D-0056. 527 tests and every non-GUI check pass
at `afad4a2` (74 of 74 and the lock lines; `evidence/W07/check-non-gui-afad4a2.log`). From the
real SDK 845 symbols are selected and 782 wrapped; the five apps go to Yiddish and back byte for
byte with no English name left. Not yet true: none of the five compiles fully as Mode C against
the library (22 errors, mostly missing words: W09's work list), and `gikh compile` does not link
the library (task 0104). The same check run closes tasks 0088, 0086, 0101 and 0102.
The reviewer (`evidence/W07/review.md`) found nothing bent and the library structurally renames
only, but: with the library imported, ordinary SwiftUI calls (`Text("a")`, `Spacer()`) are
ambiguous; six Foundation wrappers are generated twice; one wrapper lost its setter; three types
the viewer app uses have no wrapper and no fallback; and the Mode C of the five apps has 158
compile errors, not 22 (26 from these defects, the rest missing words and W09's fallbacks). No
check ever called a wrapper. Must-fix: task 0105 (D-0057), tests first. Smaller points: task 0106. The tests are written and
locked (24 test functions, check W07.8 with a client that calls wrappers; 551 tests in all, 12 fail
at the head until the fix lands). Writing them found a fifth defect: 16 static wrappers on
classes crash the compiler when called (D-0058). The lock change the fix forces is reviewed and applied (D-0059: two expected wrapper files, one
test, and check W07.8, whose sweep would have gone blind). The fix is merged at `cb1c748`: 551 tests and every non-GUI check pass at `9cffb0a` (75 of 75 and
the lock lines; `evidence/W07/check-non-gui-9cffb0a.log`), check W07.8 among them. The five
apps' Mode C now has 152 compile errors measured file by file, none caused by a wrapper
(implementer's count; the reviewer checks it). New and open: an original that is itself
disfavored is not wrapped, so SwiftUI calls that pass a title as a `String` variable have no
Yiddish form yet (D-0060, question H7, task 0107). The second review (`evidence/W07/review-2.md`) confirms the first review's findings fixed, the
exit checks W07.1–W07.7 met, the English sources of the five apps resolving to the same 36,507
declarations with and without the library, and the 152 errors; it still disagrees on one point:
the wrapper modules are built in Swift 6 mode and so refuse a closure the frameworks accept (G1).
It also shows that only 22 of the 84 disfavored originals need to stay unwrapped. Task 0108,
D-0061 (replaces D-0057 item 1), tests first, with another reviewed lock change. Done so far:
the tests are written and locked (8 functions; 559 in all); a prototype showed the rule holds
(English resolves identically, Yiddish ranks like English, the apps' errors fall from 152 to
134); the lock change is reviewed, corrected before it was applied, and applied (D-0062, six
files). The fix is merged at `08925bb`: 559 tests and every non-GUI check pass there (75 of 75 and
the lock lines; `evidence/W07/check-non-gui-08925bb.log`). Check W07.8 with the apps' English
sources: the attribute is on exactly 63 reachable wrappers and 62 wrappers of disfavored
originals; a closure that is not Sendable is accepted by the Yiddish call as by the English; 14
ranking calls resolve as their English twins; 33,257 references of the sample and the five apps
resolve identically with and without the library. **The third review agrees**
(`evidence/W07/review-3.md`): W07 counts as done apart from its follow-up tasks and the GUI
checks; `w07-done` will go on `08925bb` or later. Twelve English/Yiddish pairs of calls give the
same diagnostics in Swift 6, Swift 5 and Swift 5 with strict concurrency; correct code is no
slower to type-check with the library. Follow-ups: a Yiddish call can silently take a sibling
overload when the one English would choose is not wrapped (task 0110, D-0065; the apps do not
reach it); the 22 overloads left unwrapped must be listed (task 0107); smaller points (task
0106, whose two check corrections are under review as D-0063); `gikh compile` and the library
(task 0104).
Still owed in task 0105: check W07.5's
comparison with the examples gives 11 false alarms on the apps' own types (a locked script; its
author and a reviewed lock change).

**Task 0085 is closed.** `gikh fmt` leaves a variant of a keyword's word as written and warns;
`verify` reports it (D-0045). 369 tests and all 58 non-GUI checks pass at `334e6ae`
(`evidence/W05/check-non-gui-334e6ae.log`). Two older locked expectations that D-0045 made wrong
were changed by reviewed lock changes (D-0048, D-0050). Left open: the `#` keywords (task 0088,
D-0049).

**W06 is implemented, checked and reviewed; it is tagged after W05.** Merged at `2935b58`, with
the review's fixes at `e245fbd`: A→B and B→A, the compiler index reader, the project dictionary
writer, the compiled lexicon, `gikh to-yiddish`, `to-english`, `to-hybrid`. 425 tests pass; every
check except the three GUI ones passes at `6ba4e1f` (65 of 65 and the lock lines;
`evidence/W06/check-non-gui-6ba4e1f.log`), the commit `w06-done` will go on. All 42 files of the
five example apps go to Yiddish and back byte for byte and the Mode C parses; 10 names stay
English, all the two-sense word `set` (W07's `senses:`). The independent reviewer agrees on
W06.1–W06.5 and found nothing bent (`evidence/W06/review.md`); its must-fix (A↔B did not know
D-0045: task 0089, D-0051, D-0053) and should-fix (operators: task 0090) were fixed tests first
and verified in its second review (`evidence/W06/review-2.md`). Follow-ups, not blocking: tasks
0101 (a locked test for D-0053), 0102 (a project lexicon whose words merge after respelling),
0091 (small points), 0088 (`#` keywords).

**W04 is done and tagged (`w04-done`, 2026-11-30).** Merged at `e232bbe`:
B→C, the source map, fallbacks, diagnostics, the build plugin and `gikh compile`. 275 tests pass;
every check except the three GUI ones passes on the merged tree (`evidence/W04/check-non-gui.log`).
An independent reviewer ran the checks and 17 probes of its own, proved the plugin really compiles
the `.gikh` file, found nothing bent, and agrees on W04.1–W04.6 (`evidence/W04/review.md`). Its
two should-fix findings (tasks 0072 and 0073) are fixed, tests first (D-0039; checks W04.7, W04.8). What remains is the launch and screenshot of
W04.4 (check W04.4b), which needs the screen: `w04-done` is tagged after that, on `f018fdd`,
where every other check passes (49 of 49 plus the lock lines; `evidence/W04/check-non-gui-f018fdd.log`).

**W05 is implemented, checked and reviewed; it is tagged after W04.** Merged at `a753727`:
`gikh fmt` and the bidi annotator, `gikh verify`, C→B, the compiled spelling table, the
build-form check. 333 tests pass; every check except the three GUI ones passes at `6e4243a`
(`evidence/W05/check-non-gui.log`), the commit `w05-done` will go on. An independent reviewer
agrees on W05.1–W05.6 (`evidence/W05/review.md`): in nine tampering experiments every tampered
fixture or code path turned a test or script red, so nothing is stripped or normalized before
any comparison; and all 116 rows of the real keyword table round-trip byte for byte. Its two
should-fix findings: `fmt` could turn a name into a keyword by fixing its spelling (D-0045,
task 0085), and the `private(set)` fix must also cover C→B (task 0075, fixed: D-0046).

**Next, in order:**

1. W07: the implementation is running against the held tests; then lock its tests and checks,
   merge, check run, independent review. Then W08 the same way; task 0016 before W09.
2. Follow-ups of the W06 review alongside: tasks 0101, 0102, 0088, 0086, 0091.
3. W09: convert the five example apps (their English originals are built), then W10 to W12.

**Prepared and waiting** (D-0034: tests join the branch only when their waypoint is next; their
hashes are recorded on delivery):

- W08: four check scripts with a goldens helper in `.worktrees/w08-checks` (`evidence/W08/checks-report.md`),
  locked after their first real run. (The 95 W08 tests are on the branch and locked: D-0064.)
- Suggestions for the 46 words ביבליאָטעק is missing (`evidence/translations/w07-missing-words-report.md`;
  the edited `suggested.yaml` and `candidates.yaml` are in `$CLAUDE_JOB_DIR/tmp/translate-w07/lexicon/`,
  SHA-256 `7065d36f…` and `302100f1…`; `canonical.yaml` there is identical to the real one). To merge
  when the W08 implementation has been delivered: copy the two files, regenerate the compiled
  lexicon and spelling tables and the library (`gikh bridge --generate`), rerun the checks, and
  regenerate W08's real-app goldens. Merging earlier would change the library under W08's feet.
- Designs accepted for every waypoint through W08: W04 (D-0030), W05 (D-0035), W06 (D-0041),
  W07 (D-0033), W08 (D-0040).
- The English originals of all five example apps, prepared for conversion: their visible text
  and comments are Yiddish drafts (`evidence/W09/string-translations-report.md`), each rebuilt
  with zero warnings; every word they use has a suggested Yiddish word.

**GUI checks are allowed again** (the user, 2026-11-30T04:50Z: "you can run gui tests now"; the hold of
2026-11-28T20:37Z is lifted). The screen was unlocked when tested. The queue of task 0056 is
running: the full `check.sh --log` at the W04, W05 and W06 tag commits, then the tags; then the
English originals of the GUI examples and the W05.7 screenshots; `w07-done` after the three
types check W07.5 was missing are in the selection. Still: never work around a locked screen,
and no `caffeinate`.

**Interruptions so far**, none of which lost work:

- 2026-11-28, about 06:14Z to 20:26Z: a reviewer went idle without a report and the orchestrator
  did not notice. The handover's "Running unattended" section is the fix.
- 2026-11-28, 21:37Z to 22:11Z: the Mac slept (lid closed, on battery). Everything froze and
  resumed on wake. The run only moves while the Mac is awake.
- 2026-11-29, about 06:50Z to 17:20Z: the Mac slept on battery, waking for seconds at a time;
  agents and the loop advanced only in those bursts, and two agents' turns were cut off
  mid-reply and resumed. It went back on mains power at about 17:20Z.
- 2026-11-29, about 21:10Z to 21:28Z: a usage limit; nothing was in flight.
- 2026-11-29 19:10Z to 2026-11-30 03:10Z: slow pace at the user's request, to spare the usage
  limit (hourly loop, one lane at a time). Normal pace since.
- 2026-11-28 22:34Z to 2026-11-29 01:04Z, and 2026-11-29 02:39Z to 06:15Z: usage limits. Each
  time the agents in flight were cut off mid-task and were resumed from where they stopped.
- One breach of the GUI hold: the W04 designer launched a SwiftUI app while verifying its
  fixtures, having been briefed before the hold; the orchestrator had relayed the hold only to
  the one agent it knew was running GUI checks. Every brief since carries the rule.

## Recent decisions

- [D-0007](DECISIONS.md) jj-native workflow in the main checkout (the user's instruction)
- [D-0008](DECISIONS.md) Swift Testing for tests
- [D-0009](DECISIONS.md) task validator rules beyond the handover's minimum
- [D-0010](DECISIONS.md) lock and check runner hardened after the first W00 review
- [D-0011](DECISIONS.md) checks become standalone scripts; second-review fixes
- [D-0012](DECISIONS.md) runner guards against checks that tamper; pins the verifier
- [D-0013](DECISIONS.md) W01 agents share the main checkout on disjoint paths
- [D-0014](DECISIONS.md) **Yiddish module names are mangled by SwiftPM — question for you**
- [D-0015](DECISIONS.md) smaller choices made in the W01 spike
- [D-0016](DECISIONS.md) W02 preparation starts while W01 waits for an unlocked screen
- [D-0017](DECISIONS.md) W02 design: lexicon format, orthography rules, GikhCore API
- [D-0018](DECISIONS.md) lock change: a self-contradictory count in a W02.1 test
- [D-0019](DECISIONS.md) choices made while implementing W02
- [D-0020](DECISIONS.md) W02 review follow-ups; **W01.1 is not "met as written"**
- [D-0021](DECISIONS.md) W03 design: Mode B lexer, keyword table, parsing roles
- [D-0022](DECISIONS.md) **module names: B→C writes the mangled name (your ruling)**
- [D-0023](DECISIONS.md) W01 and W02 are tagged at the commit where W02 was completed
- [D-0024](DECISIONS.md) parallel agents work in jj workspaces (your instruction)
- [D-0025](DECISIONS.md) choices made while implementing W03; review follow-ups
- [D-0046](DECISIONS.md) the detail of a declaration modifier is a keyword use: `private(set)` compiles from Yiddish
- [D-0045](DECISIONS.md) `gikh fmt` does not turn a word into a keyword by fixing its spelling (**tentative**: a question about the language)
- [D-0044](DECISIONS.md) amendment to the W07 design: a sense per wrapped symbol; two more modules; `Array.filter` can be wrapped; how W07's rewrites survive the round trip (**tentative**)
- [D-0043](DECISIONS.md) choices made while implementing W05 (C→B restores `#selector`-style keywords)
- [D-0042](DECISIONS.md) lock change: the six spike files written by `gikh fmt` (reviewed)
- [D-0041](DECISIONS.md) W06 design: English to Yiddish and back; **all 42 files of the five real apps round-trip byte for byte in the prototype** (part **tentative**)
- [D-0040](DECISIONS.md) W08 design: `scan` and `audit` read the compiler's index store; lexicon files edited by appends (part **tentative**)
- [D-0039](DECISIONS.md) two fixes from the W04 review: where swiftc runs; which names a diagnostic rewrites (part **tentative**)
- [D-0038](DECISIONS.md) choices made while implementing W04 (one worth your eye: where the plugin looks for `gikh-fallbacks.yaml`)
- [D-0037](DECISIONS.md) the lock verifier's pin moves to the commit of its last reviewed change (tag `w03-lock-done`)
- [D-0036](DECISIONS.md) lock change: two W04 app fixtures and two W01 spike fixtures (reviewed)
- [D-0035](DECISIONS.md) W05 design: the official form, `fmt`, `verify`, C→B, build form (part **tentative**)
- [D-0034](DECISIONS.md) tests prepared ahead join the branch only when their waypoint is next
- [D-0033](DECISIONS.md) W07 design: a selection list; what renames can and cannot do; macros through dictionary 5 (**tentative**)
- [D-0032](DECISIONS.md) W04's check scripts are locked after their first real run, before the merge
- [D-0031](DECISIONS.md) the `.gikh` build warning: removed for Xcode targets, stays for SwiftPM packages (**tentative**)
- [D-0030](DECISIONS.md) W04 design: B→C line for line, source map, fallbacks, build paths (part **tentative**)
- [D-0028](DECISIONS.md) lock change: `Spikes/` is locked; shallow or grafted repositories fail (refused once, then signed off)
- [D-0029](DECISIONS.md) lock change: `nonsending` is the 115th keyword spelling (reviewed)
- [D-0027](DECISIONS.md) W01, W02, W03 tagged; where `w03-done` points; tag checks
- [D-0026](DECISIONS.md) **tentative** answers to four W02 review findings; real-lexicon check
- Earlier: D-0002 `check.sh` layout, D-0003 test lock, D-0004 task template, D-0005 waypoint
  tags, D-0006 W00.1 builds tests. D-0001 (git worktree) is superseded by D-0007.

## Waiting for the user

Nothing blocks the work. **Every open question is explained in [`QUESTIONS.md`](QUESTIONS.md)**,
with examples, options, the default in use and the cost of changing it later. In short:

| | Question | Default in use |
|---|---|---|
| A1 | װ / ײ ligatures, or two letters? | as each entry was written; the other form is a variant |
| A2 | How much pointing in the canonical keywords? | exactly as your list spells them |
| A3 | ביבליאָטעק or ביבליאטעק? An English name for the library? | pointed; no English name |
| A4 | Words ending in a p- or f-sound vs "always a final form" | pointed last letters are left alone |
| A5 | Acronyms: final form after ״? | yes (רמב״ם) |
| A6 | One English word as a Yiddish compound | one word, no maqaf |
| A7 | יסוד as the Yiddish of the English word `foundation` | yes |
| A8 | Forbid U+061C, U+00AD, U+FEFF in names too? | yes |
| B1 | Bare regex literals vs flipped key-path slashes | Mode B regexes only as `#/…/#` |
| B2 | A literal `/(` inside string text | must be written with an escape |
| B3 | Which spellings are "all Swift keywords"; where attributes go | 114 keywords; attributes via dictionary 5 |
| B4 | Compound keywords built from words, or their own words? | built from words |
| B5 | A name sharing a reserved keyword's Yiddish word | allowed; needs backticks |
| B6 | Suggested words in the compiled keyword table | canonical first, then suggested |
| B7 | Code that refers to a fallback member (`x.גוף`) | not renamed yet; only the declaration is |
| B8 | What the column in `file.gikh:N:M` counts | Unicode scalars, markers included |
| B9 | A project file `gikh-fallbacks.yaml` | allowed |
| B10 | Markers typed inside string text | kept in Mode C |
| B11 | `gikh compile` and modules before W07 | flags after `--` |
| B12 | `@main` and other attributes | wait for dictionary 5 (W07) |
| B13 | A placeholder Swift file in SwiftPM packages to silence one build warning | no placeholder; the warning stays there |
| D1–D12 | The wrapper library: wrap everything or a selection; what renames cannot translate; module names; macros; senses per symbol | see `QUESTIONS.md` section D |
| E1–E8 | The official form: stray markers, what builds check, numbers, comment lines, isolates, regexes, blank lines, **a keyword typed without its points** | see `QUESTIONS.md` section E |
| F1–F5 | The tools: what `lexicon --add` adds, grouping in `scan`, `--suggest`, underscored protocols, `to-hybrid` | see `QUESTIONS.md` section F |
| G1–G6 | English↔Yiddish: file names, choosing a sense, `#if DEBUG`, ambiguity, **visible text in the apps**, regexes | see `QUESTIONS.md` section G |
| H1–H6 | The example apps' visible text: 252 translated strings to review; English that remains at run time; typing pointed flag names | see `QUESTIONS.md` section H |
| C1 | Review the 66 keyword suggestions | in use as placeholders |
| C2 | Accepted risks in the test lock | see D-0011, D-0012 |
| C3 | Review the 18 words for the compound keywords (`will` → פֿאַרן first) | in use as placeholders |
| C4 | Review 221 common API words | in use as placeholders |
| C5 | Review 612 words for the example apps (type names, acronyms, direction words first) | in use as placeholders |
| C6 | Review the wrapper modules' names (what every `import` line says) | in use as placeholders |

Answered: module names (D-0022); jj workspaces for parallel agents (D-0024).

**GUI checks need an unlocked screen.** W01.6 and W01.8 (and later W04, W09, W10) take window
screenshots. They passed while the screen was unlocked on 2026-11-28; a full `check.sh` run with
the screen locked fails those two lines with a message that says so.

For information:

- Local `main` is one commit (`18fae58`, the v5 design docs) ahead of `origin/main`. Only
  `attempt-003` and the waypoint tags are pushed; `main` is not.
- Your uncommitted `.explainer/index.html` is in its own jj change `xsylytow` on top of `main`.
