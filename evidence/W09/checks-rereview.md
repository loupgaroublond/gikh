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

Verdict of the re-review (superseded by the third look below): LOCK AFTER FIXES (R1).

## Third look (after the on-screen fixes)

Scope: only what changed since the re-review. That is `ui/ui.swift`, `lib.sh` (`start_app`,
`run_screens`), `check-9.sh` and the new `screens_rows.py`, read in the scripts themselves, against
report §11 and D-0095.

What I ran:
- `shasum -a 256 -c evidence/W09/checks-before-lock.sha256`: **90 files, all `OK`**.
- `ui.swift` compiles with `swiftc -swift-version 6 -warnings-as-errors`.
- `bash -n` is clean on `lib.sh` and `check-9.sh`.
- `screens_rows.py` on my own rows: flags `sheet` and `same,sheet` are accepted; `Sheet` is refused
  (the row is rejected and reported missing).

No GUI use. The open-panel test (QUESTIONS I7) is accepted as left to the user, and not raised again.

| Change | Result |
|---|---|
| **R1, the sheet rule (D-0095)** | **Fixed, fails closed.** See the four points below. |
| **Point check by AX hit test** | **Accepted; not a strict guarantee (T1).** See below. |
| **`click-row` as a real mouse click** | **Fine.** `ui.swift:357-365`: a mouse click at the element's centre, through `post()`. So it runs the frontmost check, the inside-the-window check and the hit test before both the down and the up event. An element outside the checked window refuses. |
| **Label matching** | **Fine for safety; it can pick the wrong element (T2).** NFC is applied on both sides (`:86-93`, `:361`, `:370`). `click-button` needs exact equality with one of title, value, description and help (`texts(...).contains(title)` on the array). `click-row` matches a **substring** of any of those, on the first match in depth-first order over `AXRow/AXCell/AXOutlineRow/AXStaticText/AXGroup`. That was already so before this round, and it is not new. |
| **A sheet only has to touch its window** | **Fine.** The sheet is an AX child of that window, so its parentage comes from the AX tree, not from geometry. "Touch" (`intersects`, `:184`) only stops a sheet far from its window. |
| **`screencapture -l` only** | **Fine.** One capture of the checked window by id. With a sheet, the image must have the size of window ∪ sheet at one scale (`:314-326`), else it is deleted. The state is checked again afterwards in a child process (`:327-332`, `:435-450`). |
| **swiftdata `--in-memory`** | **Fine.** `lib.sh:240-244`: `open -n … --args --in-memory`. The original reads `ProcessInfo…arguments.contains("--in-memory")` (`LibraryStore.swift:29`). That is string text, so it stays the same in Mode B and Mode C. Every swiftdata launch goes through `start_app`: x.2 rebuild, x.8 and x.9. |

**The sheet rule in detail** (`ui.swift:139-204`):
- **Default:** without `--sheet`, any sheet refuses. A window that is not a standard window always
  refuses, flagged row or not. An in-process `NSOpenPanel` shown as its own window is caught there.
- **Inside a sheet:** every element reachable through `kAXChildren` must belong to the app's pid (a
  remote panel view refuses) and have a role from a fixed list. That list has no outline, browser,
  table, list, split group, toolbar or search role. The walk also refuses:
  - an element without a role;
  - an empty subtree;
  - more than 4000 elements;
  - an identifier naming a panel, browser, sidebar or path control.
- **Count and capture:** at most one sheet. It must match a CG window of the pid by frame, and its
  parent must be the captured window. No other layer-0 window of the pid may exist.
- **Could a file panel pass or be captured?** Only if it hung as a sheet on a row the author flagged
  `sheet`, and its whole AX-reachable tree used only the allowed roles in the app's own process. An open
  or save panel shows its file list and sidebar through outline, browser or table elements, so it does
  not meet that. A window of another process is not captured: the capture names one window id of the
  pid. The leftover risk is an element the panel does not expose through `kAXChildren`; the
  look-before-commit rule covers it.

**T1. The AX hit test is not a strict guarantee** (should-fix, not blocking).
- **What it does:** `requirePoint` (`:223-235`) requires the point to lie inside the window and the
  element at that point (`AXUIElementCopyElementAtPosition`) to belong to the pid. On screen that hit
  test skipped the Dock's click-through window, which defeated the old check. It also refuses an AX
  element of any other app that lies over the point.
- **The gap:** a window of another process that takes clicks but exposes no accessibility tree, at a
  floating layer between 1 and 19. The hit test reports the element below it, which is the app's,
  and the click goes to the overlay.
- **Why it is narrow:** `requireFrontmost` already makes the frontmost layer-0 window the app's, so
  another app's normal window cannot be above the point.
- *Suggested hardening:* also refuse when an on-screen window of another pid with layer 1–19 and alpha
  above 0 contains the point. The Dock at layer 20 stays excluded.
- **A related limit that fails closed:** the inside-the-window test uses the window's bounds, so a click
  on the part of a sheet that hangs below the window (the 625 pt editor sheet) refuses. Rows use
  `click-button`, which uses AXPress and no point, as the author's on-screen run did.

**T2. `click-row` matches a substring** (note).
- The first `AXStaticText`/`AXGroup` whose title, value, description or help *contains* the text gets
  the click. A short text can therefore hit a toolbar label or another row.
- It is not a safety problem: the click stays inside the app's window under the M7 checks. The cost is
  a wrong screen, which the "differs from previous" rule and looking at each PNG catch.
- `screens.tsv` should use unique texts.
- `has-window` (`:296`) matches the title without NFC, unlike the others. That is harmless for the
  ASCII-free sample title, but inconsistent.

**T3. No image-size check without a sheet** (note). The sheet case checks the image's size. A plain
window's capture is not checked against the window's frame. If a window group ever included an
attached child window that the CG list does not show as the pid's, it would go unnoticed. The
`mine`-window test makes that unlikely. Checking `img.width/height` against `w.bounds` at one scale
would close it cheaply.

Still untested on a screen, as report §11 says:
- the file-panel case (I7);
- the viewer without a document;
- an M7 refusal because another app is frontmost;
- the GUI checks on Yiddish builds, which cannot be built before P1–P13;
- the viewer's step loop.

T1–T3 do not block the lock: each fails closed or costs a wrong screenshot that a person looks at, never
an event or an image outside the app.

VERDICT: LOCK
