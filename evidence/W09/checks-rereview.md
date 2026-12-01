# W09 check scripts: re-review after the fixes

Reviewer: reviewer-w09-checks (claude-opus-5-5), the author of `evidence/W09/checks-prelock-review.md`.
Scope: what changed since that review, judged from the scripts (not from report §10), plus anything a fix
could have broken.

What I ran:
- No GUI use: no app launched, no event sent, no screenshot.
- No heavy build. The workspace has no `.build`, and I did not rerun the author's xcodebuild self-tests
  for M4 and S6.

Checks done:
- **Hashes:** `shasum -a 256 -c evidence/W09/checks-before-lock.sha256` gives all 89 files `OK` (61
  wrappers, 28 helpers; `tcpf_errors.py` is new).
- **Syntax:** `bash -n` is clean on every wrapper and every helper `.sh`.
- **UI helper:** `ui/ui.swift` compiles with `swiftc -swift-version 6 -warnings-as-errors`.

## Per item

| Item | Result | Where, and how judged |
|---|---|---|
| M1 unlocated errors, crashed jobs | **fixed** | `tcpf.sh:45-61` records each job's status in `jobs.tsv`. `tcpf_errors.py:17-41` counts located errors, unlocated `error:` lines, a status above 128, and a non-zero exit with no error line. My own `jobs.tsv` (a warning-only job exiting 1, `<unknown>:0: error:`, status 139) gives three error lines. `w09-0.sh` still counts `: error: `, and every new line has it. |
| M2 Q19 flattens lines | **fixed** | `transcript_names.py` compares line by line inside each block. My joined input now FAILS (exit 1). A real split now FAILS too. Correction: in my first review the "split" input was a no-op (the line had no double space), so only the "joined" finding was real. Leading indentation still counts: an unindented help line FAILS. |
| M3 homonyms merged | **fixed** | `sil_parity.py` `declared_names()` and the union at `x.text.strip("`") in declared` map only names the app declares. A class with two English names, not all of them app-declared, is a problem: `alignment_problems`, carried into `problems` (`:301`). A framework name is never mapped, so on a wrong-sense line the two different English declarations stay visible. |
| M4 incremental pass | **fixed** (reading; the author's xcodebuild self-test not rerun) | `check-7.sh`: it deletes the app's `PROJECT_TEMP_DIR` and product, read from the settings `build.sh:92` saves. Each path is asserted to lie under the app's DerivedData. "No compile line" is now a failure. When the settings file is missing the build stays incremental, but that then fails rather than passes, which is the safe direction. |
| M5 x.2 screenshot via launch-app.sh | **fixed** | `check-2.sh` GIKH_REBUILD path: `start_app`, then `"$UI" shot`, where exit 2 means NOT RUN. No PNG goes to `launch-app.sh` or `launch-with-document.sh`, and no check calls the latter. |
| M6 `ui shot` guard | **fixed** (compiled; untested on a screen) | `ui.swift` `checkedWindow()`: at least one AX window; every one standard with no sheet; every layer-0 window of the pid of 50×50 or more matches an AX frame within 2 pt. The capture is by that window's id, then checked again and the PNG deleted if anything changed. **But see R1.** |
| M7 events to another app | **fixed** (compiled; untested on a screen) | `requireFrontmost` before every event; `requirePoint` (inside the window, topmost window at the point is the app's) before every mouse event. Keys go through `postToPid`. A drag checks all its points first. Clicks are still posted to the HID tap after the checks, with a millisecond race between check and event; acceptable. Whether `activate()` from a background process works on macOS 27 is untested. If it does not, every step refuses (NOT RUN), which is safe. |
| M8 no lock by default | **fixed** | `lib.sh` `gui_required` is the first GUI step in check-8 and check-9 and on check-2's GIKH_REBUILD path. `gui_lock` calls it again. The owner file is written and removed with the lock. |
| S1 keyword-equal members | **fixed** | `fallbacks.py:91-108`: no exemption after `.`, except `self`, `Type`, `Protocol` and `init`. No false failure for today's apps: with the main checkout's tool, `Author?.none` and `.some` become Yiddish wrappers (`.קײנס`, `.עפּעס`), and `.set` stays English as an untranslated word (F6), which W09x.5 catches. |
| S2 empty Mode C | **fixed** | `check-10.sh:30-36` requires a Mode C file for every `.gikh`; `fallbacks.py:76` fails on an empty directory. |
| S3 floor override | **fixed** | `parity.sh:38-44, 75-77`: `W09_PARITY_FLOOR` without `W09_SELF_TEST=1` fails; with it, the run exits 3. |
| S4 lock held during xcodebuild | **fixed** | check-2, check-8 and check-9 each: `gui_required` plus the session check, then `build.sh`, then `gui_preflight` (the lock). |
| S5 viewer showing only the panel | **fixed** (untested on a screen) | `check-8.sh`: `ui window` refuses a panel; the viewer also needs `ui has-window <pid> ״ליסטע`. |
| S6 warnings-as-errors setting | **fixed** (the author's self-test not rerun) | `check-7.sh` reads the setting from the saved `-showBuildSettings` for the built targets, and requires YES for each. |
| S7 `mode-a.sh` deletes | **fixed** | `mode-a.sh:44-48`: it deletes only an existing directory that holds `.made-by-mode-a.sh`. |
| S8 Harness round trip | **fixed** (decided: covered by W09e.3) | `check-3.sh:24-30` sets `PARTS="Sources Harness"` for the viewer. `sha_check` in `lib.sh:113-117` and check-2's count leave out `Harness/` lines. The viewer's evidence `mode-a-sources.sha256` must now list `Harness/main.swift`. The GUI queue must be told. |
| Choice 17 | **fixed** | `check-6.sh:46-54`: `--check` must exit 0 **and** `--stdout` must equal `Resources/Keywords.txt` byte for byte. |
| N1, N6, N8 | fixed | `check-3.sh:40` is anchored. `build.sh:28` prints the tool versions. The lock has an owner file. |

## New problem

**R1 (must fix): W09b.9 and W09d.9 can never pass, because every screen with a sheet is refused.**
- **What happens:** `checkedWindow()` refuses whenever an AX window has a sheet child or is not a standard
  window. Every step and every `shot` calls it. In check-9, `ui_step` turns exit 2 into NOT RUN for the
  whole run.
- **Which rows:** the apps' own sheets and dialogs are rows of `SCREENS.md`:
  - swiftui rows 5 and 6 (the editor sheet; row 6 also types a name into the sheet and presses Save);
  - swiftdata rows 8, 9 and 12 (sheets) and row 10 (a confirmation dialog).
- **What I found in the sources:** `.sheet` or `confirmationDialog` in
  `.mode-a/swiftui/Sources/ContentView.swift`, `.mode-a/swiftdata/Sources/{ContentView,BookDetailView}.swift`.
- **Not caused by the fixes:** the old guard refused sheets too, and I missed it in the first review.
  The fix keeps it.
- **Capture:** even when a sheet is allowed, `screencapture -l<parent id>` captures one window. On current
  macOS a sheet is its own window, so it would not be in the PNG.

*Fix:*
- In `screens.tsv`, a row may be marked `sheet` (a fifth column, or a flag next to `same`). Only on
  such a row, `checkedWindow()` accepts exactly one sheet on the app's standard window, and `key`,
  `type`, clicks and `shot` work there.
- The sheet must positively not be a file panel: refuse if its AX subtree holds an `AXBrowser`, or an
  outline with file-browser columns, or an `AXIdentifier` naming a save or open panel. The exact
  signature has to be confirmed once on screen in the GUI queue, with a deliberate open panel, before
  the lock.
- Capture the parent window and its sheet together: `screencapture -R` of the parent's frame, after
  checking that every on-screen window meeting that rectangle, front to back, belongs to the pid. Or
  capture each window with `-l` and keep both PNGs.
- Until then, the alternative is a recorded decision that those six rows are `manual`. That moves them to
  the user, which Q17 meant only for the pinch.

## Notes (no change needed for the lock)

- `transcript_names.py`: line counts must now match. ArgumentParser puts a description on the next line
  when a label overflows its column. A Yiddish flag longer than its English one could therefore fail
  W09a.8 falsely, so the cli lane should watch for that.
- `tcpf.sh`: the job loop reads `jobs.txt` on standard input, and `bash -c "$job"` inherits it. That is
  unchanged and harmless for `swift-frontend`; adding `< /dev/null` would make it certain.
- Viewer `SCREENS.md` row "W10.1a" asks for a screenshot of the open panel. W09e.9 ignores rows that are
  not numbered, but W10 has to settle it against the "no file panel in a screenshot" rule.

## Not tested on a screen (as the lead asked)

These are verified only by reading and compiling, never run:
- M5, M6, M7, S5;
- the lock order (S4) in a real GUI run;
- `ui has-window`;
- `start_app` / `stop_app` from `lib.sh`;
- the whole check-9 loop.

These are the author's self-tests, which I did not rerun (no heavy build):
- M4 and S6: their xcodebuild runs;
- M1, M3, S3, S7, S8: their end-to-end runs. For M1 and M3 I read the code and probed the helpers
  directly.

Scratch: `$CLAUDE_JOB_DIR/tmp/reviewer-w09-checks` (small fixtures only; no build output).

VERDICT: LOCK AFTER FIXES
