# W09 check scripts: pre-lock review

Reviewer: reviewer-w09-checks (claude-opus-5-5), independent of the authors (checks-w09, checks-w09b).
Reviewed: the 61 wrappers `scripts/checks/W09*.sh` and the 27 helpers under `scripts/examples/` of the
jj workspace `.worktrees/w09-checks`, against `docs/w09-test-plan.md` §2–§4, D-0073, D-0076, D-0079,
D-0086, D-0089, D-0091, the handover's "Running unattended", and the author's
`evidence/W09/checks-report.md`.

Method: a scratch jj workspace `review-w09-checks` at `w09-checks@` (the 88 files match
`evidence/W09/checks-before-lock.sha256`, all `OK`); `swift build -Xswiftc -warnings-as-errors` there
(92 s); the author's `cli-mini1` copied in as `Examples/cli`, plus an `evidence/W09/cli/mode-a-sources.sha256`
in that workspace only. Non-GUI wrappers run as `NO_COLOR=1 GIKH_ROOT=<review ws> GIKH_MODE_A_DIR=/nonexistent
bash scripts/checks/<id>.sh`. No GUI check run, no app launched, no xcodebuild. The author's workspace and
the main checkout were not touched (except this file).

## Summary

The scripts are careful, well commented and mostly right. Every wrapper exports `NO_COLOR=1`; every
helper sources `lib.sh`, which exports it too. Temporary directories are removed on every exit path,
and the GUI lock is released on every exit path I could trigger. No hard-coded paths. Python uses only
the standard library.

Eight problems must be fixed before the lock:
- two checks can pass without having checked anything (M1 W09.0, M4 W09x.7);
- two comparisons are too loose for what they exist to catch (M2 Q19, M3 W09x.11);
- four GUI-safety problems (M5–M8). These are what the repository's history says matters most: a
  screenshot of a file panel, and events or keystrokes reaching the user's other windows.

## Findings

### Must fix before the lock

**M1. W09.0 (and tcpf.sh) counts 0 errors when a frontend crashes or fails without a `file:line:col`
diagnostic.** `scripts/examples/tcpf.sh:43-46` runs each `-primary-file` job and ignores its exit
status. `:47-62` counts only lines matching `^(.*?):(\d+):(\d+): error:`. `:64-68` exits 0 when that
count is 0. So a frontend killed by a signal (only `Stack dump:`), or an error with no location
(`<unknown>:0: error: unable to load standard library …`, `error: fatal error encountered while reading
from module …`), counts as 0 errors. `w09-0.sh:51` catches only "status ≠ 0 and n = 0", and here tcpf's
status is 0. I checked the parser: of those three lines, none matches. This is the D-0076 lesson again: a
failed build with no parsable error line must fail.
*Fix:* record each job's exit status. Any non-zero job is a failure ("frontend job for <file> exited <n>"),
whatever the log says. Also count `error:` lines that have no location.

**M2. The Q19 cross-check (W09a.8) ignores line structure.** `transcript_names.py:197-209` compares
`" ".join(block).split()`, which drops every line break and every run of spaces. I tested it with the
author's mini2 fixtures and `yi-good.txt` changed in two ways of my own:
- two output lines joined into one (`OPTIONS:` and `-h, --help …`): PASS;
- one line split in two at a double space: PASS.

Both are differences that are not derived names. They are also the likely symptom of the P6 defect class:
variadic `print` with a `separator:` or `terminator:` handled wrongly. Once the Yiddish expected transcript
is captured from such a run, nothing else catches it. Collapsing the help padding needs only whitespace
inside a line.
*Fix:* compare line by line within each block. The two blocks must have the same number of lines. Inside a
line, collapse runs of spaces before comparing. Keep the JSON-value exemption as it is.

**M3. W09x.11's name alignment can merge two English names and hide a wrong sense.**
`sil_parity.py:93-99` unions every differing word pair at aligned positions. That covers framework names
too, not just the app's own. A Yiddish word that stands for English A on one line and English B on another
puts A and B in one class. This is the homonym case of R14/G4. `normalize()` then maps both to one
representative, so on line L "Mode A reaches A, Mode C reaches B" compares equal. The script only prints
"note: one class holds several English names" (`:103-106`) and passes. That is exactly the wrong-sense
capture W09x.11 exists for (plan §2.2, R2). The union is not needed for framework names at all: every
wrapper is inlined, so Mode C's SIL already names the English declaration.
*Fix:* union only the names Mode A declares in the app: after
`var/let/func/case/struct/enum/class/actor/typealias/init`, plus parameter names and argument labels of
those declarations (the way `transcript_names.py:58-91` finds declarations). Fail when a class holds two
ASCII names, unless both are app-declared and the report lists them.

**M4. W09x.7 can pass on an incremental build that compiled nothing.** At `check-7.sh:42-46`, a log with
no compile line gets only a NOTE. An up-to-date `xcodebuild` does not print again the warnings of tasks it
skips. With `SWIFT_TREAT_WARNINGS_AS_ERRORS` Swift warnings fail the build anyway, but warnings from other
tools (`ld: warning:`, the build plugin, a script phase) do not. So a run that failed only on such a warning
passes when run again unchanged. W09x.7 is the definition of "builds with warnings as errors", and it shares
`.build/DerivedData` with x.8, x.9 and x.10 by design.
*Fix:* before `build.sh`, check-7 deletes the app target's own intermediates and product:
`$EX/.build/DerivedData/Build/Intermediates.noindex/<project name>.build` and the product under
`Build/Products`. It keeps `SourcePackages` and the package intermediates. Then "no compile line" becomes a
failure, not a NOTE.

**M5. The x.2 rebuild path takes screenshots with no panel guard.** At `check-2.sh:128-133` the PNG
argument goes to `launch-with-document.sh` (viewer) or the locked `launch-app.sh` (b–d). Both capture the
largest layer-0 window of the pid (`launch-app.sh:118-136, 183`) and do not test for a panel. If the viewer
cannot open the sample (R1 risk 4, a refused UTI; risk 8), `DocumentGroup` shows the open panel. That panel
is the app's own window (the app is not sandboxed), so it gets captured. This is the 2026-11-30 incident.
Report §4 choice 4 admits that this path has no guard.
*Fix:* never pass a PNG to `launch-app.sh` or `launch-with-document.sh` from a W09 check. For b–e, x.2
`GIKH_REBUILD=1` launches the way check-9's `start_app` does and screenshots with the guarded `ui shot`.
Move `pids_of_exe`, `start_app` and `stop_app` from check-9 into lib.sh so both checks use one copy.

**M6. The `ui shot` guard can pass without having checked anything, and it checks a different window from
the one it captures.** `ui.swift:134-143` loops over `kAXWindowsAttribute ?? []`. When the AX tree is not
ready or cannot be read, that list is empty and the guard passes. Then `:144` captures `windowInfo()`, the
largest CG window of the pid, which is never matched to an AX window.
*Fix:*
- require at least one AX window;
- require the CG window being captured to have the frame (AXPosition plus AXSize) of an AX window whose
  subrole is `AXStandardWindow` and which has no sheet;
- refuse if the pid owns more than one layer-0 window of 50×50 or more, unless each of them is such a
  standard window.

**M7. UI events can reach another app.** `ui key`, `ui type`, `ui click-at`, `ui drag` and `ui long-press`
post to `.cghidEventTap` (`ui.swift:103, 196, 207`). Those events go to the frontmost app and the topmost
window under the point. `activate()` (`:63-66`) is best effort only: since macOS 14, activation from a
background process is cooperative and may not happen. If the app is not frontmost, a `type <text>` followed
by `key return` lands in whatever is frontmost, for example the terminal of an agent. Points are never
checked against the window's bounds either (`windowPoint`, `:115-120`).
*Fix:*
- after `activate()`, wait up to about 2 s for
  `NSWorkspace.shared.frontmostApplication?.processIdentifier == pid`, and die otherwise;
- for mouse steps, require the point to lie inside the window's bounds and the topmost on-screen window at
  that point to belong to the pid;
- keyboard events could also use `postToPid(pid)`.

**M8. GUI checks run without the queue's lock when `GIKH_GUI_LOCK` is unset.** `lib.sh:157` returns
quietly. Nothing else stops a full `scripts/check.sh` run from launching apps: it runs every check
(`check.sh:161`). With the W09 checks that means W09{b..e}.8 and .9, eight new GUI checks, and any of them
runs whenever the screen happens to be unlocked and the process has Screen Recording. The user's hold
(handover, "GUI checks") and the GUI queue are bypassed. Agents may run two full check runs at once (D-0091).
*Answer to the brief's question:* no, the default is not right. A GUI check should refuse to run without
the lock.
*Fix:* `gui_lock` fails with `NOT RUN: <id> is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock)` when
the variable is unset. A user's own run sets it to any directory.

### Should fix

**S1. W09x.10's hidden-English cross-check skips English API names that equal a keyword.**
`fallbacks.py:68-69, 95` exempts any token equal to an English entry of the keyword table, wherever it
stands. The table has 22 such words that are also API names: `open none left right get set copy type Type
Protocol package optional required final dynamic lazy weak any some each consume assignment prefix`. I made
a Mode C with `פֿעפֿענער.open(ז)` and `Optional<Int>.none` and an empty report: the script found `Optional`
and `Int` as hidden, but not `open` and not `none`.
*Fix:* a token right after `.` (member access) is never exempt, except `self`, `Type`, `Protocol` and
`init`.

**S2. W09x.10 passes on an empty Mode C.** I ran `fallbacks.py` with an empty Mode C directory, an empty
report and a PROGRESS table of `0/0` cells: exit 0, "no fallback". check-10 compares with the build only
when a DerivedData exists (`check-10.sh:32-64`).
*Fix:* after `check-10.sh:29`, require one `.swift` in `$WORK/c` for every `.gikh` under `Sources/`.

**S3. An environment variable lowers the parity floors and still exits 0** (`parity.sh:37-40`). In a
locked check, an agent's `W09_PARITY_FLOOR=1` turns W09x.11/.12 green on an empty comparison.
*Fix:* when the variable is set, print the result line and then `exit 3`. Self-tests can still read the
result, and check.sh counts the run as a failure.

**S4. The GUI lock is held during xcodebuild.** `gui_preflight`, which takes the lock, comes before
`build.sh` at `check-2.sh:105`, `check-8.sh:59` and `check-9.sh:147`. A Mode B build takes minutes
(236 s in the author's sweep), and the GUI queue is blocked all that time.
*Fix:* build first, then call `gui_preflight`. An early check of the session without the lock can stay.

**S5. W09e.8 passes when the viewer shows only the open panel.** check-8 checks only that the app stays up
and that no crash report appears. A document that fails to open leaves the app running with a panel.
*Fix:* after the launch, use AX to require a standard window whose title contains `״ליסטע`. That needs
Accessibility (as x.9 does). Otherwise record that only W09e.9 proves the document opened.

**S6. W09x.7 reads `SWIFT_TREAT_WARNINGS_AS_ERRORS` only from `settings.base`, and the last target wins**
(`check-7.sh:28-35`). A spec that sets it under `configs:` fails falsely. A second target with `NO` can
override the app's `YES`.
*Fix:* read the setting for the app target that build.sh builds, from the `-showBuildSettings -json`
output that build.sh already produces (`build.sh:93`).

**S7. `mode-a.sh` deletes `$OUT/<app>` wherever `$OUT` points** (`mode-a.sh:42`). It is outside any
temporary directory. Called with `~` as `$OUT`, it deletes `~/cli`.
*Fix:* refuse an existing `$OUT/<app>` unless it holds a marker file that mode-a.sh wrote.

**S8. No check covers the viewer's `Harness/main.gikh` round trip** (E2, E3). W09e.3 and `mode-a.sha256`
cover `Sources/` only; W09e.1 and mode-a.sh run `to-english` on Harness/ but compare it with nothing.
*Fix (needs a decision):* either W09e.3 also covers `Harness/` (a hash line for `Harness/main.swift` and
3b over that folder), or a recorded decision says W10.3's locked test covers it.

### Notes

- **N1.** `check-3.sh:26`: `grep -q '0 ambiguous places'` also matches `10 ambiguous places`. It is masked
  today, because every ambiguous place also writes `…: warning:` on stderr (`TranspileCommands.swift:433-436`),
  and line 27 fails on that. Anchor it anyway: `(^|[^0-9])0 ambiguous places`.
- **N2.** `swifttok.py:251-268`: a number token takes in any ASCII letters. I appended
  `לאָז ס = 0b1foo` to Tool.gikh, and **W09a.5 passed**: both scanners skip it. It is not valid Swift, so
  W09a.7 catches it. The independent scanner still has a blind spot there.
- **N3.** `is_latin_letter` uses the Unicode name, not the script property. It misses U+00AA, U+00BA and
  Latin modifier letters (U+1D43 …). Not a real risk for these apps.
- **N4.** `checklist.py:72-75` assumes one table per CHECKLIST.md. All five have one today.
- **N5.** `check-8.sh:68-86`: a crash report written a few seconds after the app quits is missed.
- **N6.** xcodegen 2.49.0 from Homebrew is not pinned anywhere. The F1 rebase asserts exactly one
  `relativePath` (`build.sh:76`), so a change in xcodegen fails loudly. That is good.
- **N7.** `build.sh:40-44` copies `mode-a/project.yml` to `.build/mode-a/` beside `Sources`, `Resources`,
  `Support` and `Samples`. So the paths in `Examples/<app>/mode-a/project.yml` must be written relative to
  the app's root, not to `mode-a/`. Lane L6 needs to be told; today it is only implied.
- **N8.** If a check is killed with SIGKILL, its GUI lock stays. Writing the pid and the time into the lock
  directory would let the orchestrator see whose lock it is.
- **N9.** The report says "16 choices"; §4 lists 17.

## 1. Each check against plan §2

| Check | Plan requires | Script asserts | Gap |
|---|---|---|---|
| W09.0 | to-yiddish, to-hybrid and the per-file type check give 0 errors for all five apps; `bridge --missing-words` empty; `scan --format diff` has no `+` line; the work list printed | All of it (`w09-0.sh`); the diff format is `+  …` (`ScanCore.swift:310`), so `^+ ` matches, and the header `+++` does not | **M1** (crash or unlocated error counts 0). F2 blocks a pass |
| x.1 | CHECKLIST row per area, each with a location; `<Stem>.gikh:N` that exists; `.swift` refused; backticked names on the cited Mode A lines | All of it, plus `project.yml:N`. Bare `:N` continues the previous file | Names inside strings count (choice 12); areas are matched by regex on the first cell |
| x.2 | full build log, 0 `.swift` diagnostics, allow-listed warnings; a: transcript; b–e: launch log and PNG ≥ 100×100; hashes equal; `GIKH_REBUILD` rebuild | All of it, plus a compile line required and ≥ 8 colours | **M5**, **S4** on the rebuild path |
| x.3 | to-english exit 0, `0 ambiguous`, no stderr warning; file set and SHA; `cmp` when the originals are present; evidence hash; 3b byte for byte, dictionary unchanged | All of it, with the tool built from the tree (`build_gikh`) | N1 (masked). **S8**: Harness not covered |
| x.4 | only `.gikh`, no hidden file or symlink, count ≥ hashes; `git ls-files` has no `.swift`; nothing outside `.build` | All of it. `git ls-files` works in a jj workspace too: it has a `.git` file, and the index lists working-copy files | A source path that is a file, not a directory, is reported as a problem (good) |
| x.5 | independent scanner over the source directories, plan's exemptions, `file:line:col` output, `lexicon --scan` agrees, two negative controls | All of it, plus the D-0070 availability exemption | N2, N3. The agreement step compares positions too (good) |
| x.6 | `verify` exit 0, "no problems", covers every `.gikh`; fmt of a copy is a no-op; viewer `make-keywords.py --check` | All of it, including the file count (verify skips `.build` and hidden directories: `FormatCommands.swift:58`) | none |
| x.7 | build succeeds, `-warnings-as-errors`, no stray warning, product exists, generated `.swift` = to-hybrid after line 1, a wrapper import, tree unchanged | All of it, plus a Yiddish product name | **M4**, **S6**. Only `found[0]` of several generated copies is compared (stale DerivedData) |
| x.8 | a: transcript byte for byte plus Q19; b–e: up after 10 s, no new crash report | All of it | **M2**, **S5**, N5 |
| x.9 | a: transcript with every `--help`; b–e: `screens.tsv` = SCREENS.md, PNG per row ≥ 100×100 and differing, manual rows | All of it | **M6**, **M7**. "Differs from the previous" passes on a blinking caret (the plan accepts that) |
| x.10 | `--fallback-report`, Mode C = build's, class and task (`kind = "fallback"`), counts, `untranslated` 0, nothing hidden, PROGRESS table | All of it | **S1**, **S2** |
| x.11 | per-line multisets of referenced declarations equal, wrappers mapped to originals, app names mapped | SIL (choice 2), floor 1000 | **M3**, **S3** |
| x.12 | witness tables: an app witness in A must be the same app declaration in C, not a default | SIL, every entry compared (not only app witnesses), floor 50 | **S3** |

## 2. One wrong state each check still passes

- **W09.0:** a frontend that crashes on one file. *Matters* (M1).
- **x.1:** a row whose API name appears only in a string on the cited line. Minor: a reviewer reads the rows.
- **x.2:** a committed `mode-a-main.png` that shows an open panel. It passes, because the screenshot
  test checks size and colours only. *Matters* for the public repository; the handover's "look before
  committing" covers it, and M5 prevents it on the rebuild path.
- **x.3:** Harness changed by hand (S8). Otherwise I found none: 3b runs on the tool built from the tree.
- **x.4:** a `.swift` file under a resources-phase folder that is not tracked yet. It is not compiled.
  Does not matter.
- **x.5:** `0b1foo` (N2). It is caught by x.7.
- **x.6:** a sample that is formatted but means something else. Does not matter.
- **x.7:** a rerun after a run that failed only on a linker warning. *Matters* (M4).
- **x.8:** a `print` separator lost in the Yiddish build (M2). The viewer up with only the open panel (S5).
  Both *matter*.
- **x.9:** a row whose step did nothing, while a caret blinks. The plan accepts it; the PNGs are looked at.
- **x.10:** a hidden `.none` or `.open` (S1). *Matters*, moderately.
- **x.11:** a homonym capture (M3). *Matters*: it is the check's purpose.
- **x.12:** a requirement witnessed through a closure, or two different overloads that print the same
  normalized name. Unlikely in these apps.

**Broken inputs of my own** (not the author's). Each one is a copy of `cli-mini1` with one change, run
through the real wrapper. The runner script is `$CLAUDE_JOB_DIR/tmp/reviewer-w09-checks/case.sh`.

```
W09a.1   outside-line          exit 1  4 problems …; first: CHECKLIST.md line 5: Tool.gikh:99-99 is outside the file (24 lines)
W09a.1   folder-prefix         exit 1  2 problems …; first: … location 'Sources/Tool.gikh:8' must be '<Stem>.gikh:N' without a folder
W09a.3   extra-gikh            exit 1  the regenerated Mode A has other files than mode-a.sha256 lists
W09a.3   appended-comment      exit 1  1 of 1 regenerated files differ from mode-a.sha256 (first: Tool.swift)
W09a.4   swift-outside-src     exit 1  Examples/ holds .swift or .xcodeproj outside .build/ (W04.6's rule): ./cli/Docs/old.swift
W09a.4   txt-in-sources        exit 1  Examples/cli: 1 problems in the source directories; first: not a .gikh file: Sources/README.txt
W09a.5   accented-name (café)  exit 1  gikh lexicon --scan reports untranslated names in Examples/cli: 1 untranslated names (1 distinct) in 1 of 1 files
W09a.5   mark-then-word        exit 1  … finds Latin letters: … (first: Sources/Tool.gikh:24:12: Helpers (comment))
W09a.5   number-glued (0b1foo) exit 0  W09a.5: no Latin letter …   ← N2
W09a.6   notfmt-outside-src    exit 1  gikh verify Examples/cli failed (exit 1): 1 problems in 1 of 2 files
```

The good state passes W09a.1, .3, .4, .5 and .6 (exit 0). Other runs:
- **Q19 helper** (author's mini2, my own changes): good, PASS; joined lines, **PASS** (M2); split line,
  **PASS** (M2).
- **`fallbacks.py`:** empty Mode C, **PASS** (S2); `.open`/`.none` hidden, not reported (S1); `Optional`
  and `Int` hidden, FAIL with the right reason.
- **tcpf's error parser:** of `<unknown>:0: error:`, `error: fatal …` and `Stack dump:`, none is
  counted (M1).
- **The GUI lock, without the screen** (`gui_lock` alone): `fail`, `exit 0`, SIGTERM and a normal end
  each remove the lock. A lock held by another step gives `NOT RUN` and is left in place. Good.
- **`__pycache__`:** none was written in the tree after any run.

## 3. Safety

- **`rm -rf` and deletes:**
  - `lib.sh:39` removes `$WORK`, from mktemp, guarded with `:?`;
  - `build.sh:35, 42` work only under `Examples/<app>/.build/mode-a`;
  - `launch-with-document.sh:25` removes its own mktemp directory;
  - `parity.sh:45` deletes only under `$WORK`;
  - `mode-a.sh:42` deletes `$OUT/<app>` at a path the caller chose (S7).
- **Writing into the tree:** only the root `.build` (`swift build`, as in W07) and `Examples/<app>/.build`
  (allowed by §1.2).
  - `GIKH_EVIDENCE_OUT` and mode-a.sh's output directory are refused before anything is created when they
    are inside the tree.
  - The Python helpers set `dont_write_bytecode`.
- **Screenshots:**
  - `ui shot` uses `screencapture -l<id> -o`, which captures only that window; but see M6.
  - `launch-app.sh`'s own screenshot, used on the x.2 rebuild path, has no guard (M5).
  - check-8 takes no screenshot.
- **The sample document:** `viewer_document` copies `Samples/בײַשפּיל` into `$WORK` (under `$TMPDIR`,
  `/var/folders/…`) and refuses when that is under `~/Documents`. `launch-with-document.sh` changes exactly
  one line of a temporary copy of the locked launcher, and fails if that line is not there exactly once.
- **`gui_preflight`:** checks the ioreg lock flag, CGSession (locked, asleep) and Screen Recording, and fails
  with `NOT RUN`. It never works around a lock and runs no `caffeinate`.
- **GUI lock:** released on every exit path except SIGKILL (N8). Without `GIKH_GUI_LOCK` no lock is taken,
  which is wrong (M8).
- **Events:** they can reach other apps (M7).
- **NO_COLOR=1:** set by all 61 wrappers, by every helper `.sh`, and by `lib.sh:15`.

## 4. The 17 choices of report §4

1. Layout (one helper per number, thin wrappers): **right.**
2. Canonical SIL instead of `-dump-ast` plus the manifest: **right, after M3.**
   - Because every wrapper is `@_transparent`, inlining removes the mapping table, which could be wrong.
   - A wrapper that is not transparent shows up as a difference: the check fails loudly, it does not pass
     silently.
   - The floors 1000/50 guard against SIL without locations on the Mode A side, which is what they are for:
     `total` counts Mode A's references, and an empty Mode C side fails line by line anyway. 1000 is below
     the lowest measured count (1164), and 50 below 77. That is right.
   - But the name alignment must be limited to the app's declared names (M3).
   - W09_PARITY_FLOOR: S3.
3. GUI checks and preflight: **would change.** The lock must be required (M8), and taken after the build
   (S4).
4. No file panel in a screenshot: **would change** (M5, M6).
5. Both path forms in `mode-a.sha256`: **right.**
6. build.sh rebases local package paths: **right** (F1 is real; it is asserted to happen exactly once).
7. Transcript interface (stdout, a scratch directory with `Samples/`): **right.** The cli lane must adapt
   `run-transcript.sh`.
8. Q19 word by word: **would change** to line by line, with spaces collapsed inside a line (M2). Replacing
   derived names by kind, with the list of replacements in the report, is right.
9. `screens.tsv` format and verbs: **right.** Bounds and frontmost checks per M7.
10. Crash reports: **right** (N5).
11. x.2 build log must show a compile step, PNG test of W04.4b: **right.**
12. x.1 reading of "on a cited line": **right.** Counting string text is lenient, and the report says so.
13. x.10 keyed by (stem, line, token), report format, table: **right**, with S1 added.
14. Availability platform names exempt: **right** (D-0070). No app uses them today.
15. W09.0 index stores from `swiftc -typecheck -index-store-path`: **right.** F2 still needs an owner.
16. Product name without Latin letters: **right** (Q3, D-0073).
17. `make-keywords.py --check` exit 0 means current: **needs a decision.** It is an interface L6 must
    implement. Record it in L6's task.

## 5. Can they pass once the apps are converted? F1–F6

| | Real? | Blocks | Whose work |
|---|---|---|---|
| F1 xcodegen `relativePath` | real, worked around in build.sh | nothing now | done. L6 writes `path: ../..` relative to the spec |
| F2 `gikh scan` lists the app's own `extension Array` method | real | **W09.0** for every app (the scan covers all five) | a `gikh scan` fix (leave out declarations of the scanned module), new task. The other two `+` lines (`CGPoint.y`, `DismissAction.callAsFunction`) are P3 |
| F3 `@main` reaches Mode C as `main` | real | **W09x.10** for all five | P12 implementer (L3): report it as class `attribute` (Q5) |
| F4 ArgumentParser property wrappers, `ParsableCommand` wrapper | real | W09a.7, .8, .9, .11, .12 (and W09.0) | P4, library lane L4 |
| F5 checklist locations | real | **W09x.1** for all five | L6 (CHECKLIST rewrite) |
| F6 no words for `user`, `defaults` | real | W09x.5 for b–e, W09.0 (`--missing-words`) | translator L5 plus the merge (D-0089 task 0125) |

Other things no planned item names yet, which some check needs:
- W09x.2 needs a **full** Mode A `xcodebuild` log in `evidence/W09/<app>/mode-a-build.log`. Main has only
  tail logs, and no hashes for cli. The GUI queue (L0) must redo these, with full logs.
- W09x.10 needs PROGRESS.md's `<!-- W09-fallbacks:begin/end -->` table (orchestrator).
- W09a.9 needs `--help` of every subcommand in the transcript (the cli lane).
- W09e.6 needs `make-keywords.py --check` (L6, E1).
- W09e.4 needs `Harness/` (L6, E3).
- Every b–e GUI check needs Accessibility granted by the user (Q17, for x.9).

None of these makes a check impossible.

## 6. Portability

- No path to the author's workspace, to scratch, or to `/Users/` in any of the 88 files.
- Data comes from `GIKH_ROOT` (default: the tree holding the script), and the originals from
  `GIKH_MODE_A_DIR` (default `$ROOT/.mode-a`; without it, x.3 compares by hash only, as §1.4 intends).
- Python: standard library only (`collections difflib glob json os re subprocess sys unicodedata ctypes`),
  always `python3 -I`.
- Tools:
  - `xcodegen` 2.49.0 at `/opt/homebrew/bin` (unpinned; N6);
  - `xcrun swiftc`, `swift-demangle` and `xcodebuild` from Xcode 27.2;
  - `swift` (interpreter, for the image and session tests);
  - `screencapture`, `sips`, `ioreg` and `plutil`, all in macOS.
- The Mode A spec convention: N7.

## Cleanup

Deleted: the review workspace's `.build` (the root package build), its `Examples/cli` and
`evidence/W09/cli` (mine), then `jj workspace forget review-w09-checks` and the directory
`.worktrees/review-w09-checks`. Scratch `$CLAUDE_JOB_DIR/tmp/reviewer-w09-checks` keeps only `case.sh`,
small logs and the test fixtures (under 1 MB). No `gikh-w09.*` temporary directory is left.

VERDICT: LOCK AFTER FIXES — M1, M2, M3, M4, M5, M6, M7, M8
