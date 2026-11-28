# W01/W02 tag review at `abd5e30`

Reviewer: independent tag reviewer (claude-opus-5-5); did none of the reviewed work.
Reviewed: commit `abd5e30a1da48c177aeed284f3ca8d2abe218e78` (tags `w01-done`, `w02-done` proposed by D-0023).
Date: 2026-11-28, 20:30–20:45 UTC. The real repository was not modified apart from this file.
All experiments ran in a throwaway clone (`$CLAUDE_JOB_DIR/tmp/tag-review-clone`, `git checkout --detach abd5e30`).

Legend: **[ran]** verified by running; **[read]** verified by reading; **[relied]** taken from
`evidence/W02/review.md` (reviewer-w02, at `1683541`) after a spot-check.

---

## 1. The D-0012 reviewer step and the full run [ran]

- **Pinned scripts.** `scripts/check.sh`, `scripts/testlock.py` and `scripts/validate_tasks.py`
  are byte-identical at `w00-done` and `abd5e30` (`cmp`). `git diff --stat w00-done abd5e30 -- scripts`
  shows additions only: `scripts/checks/W01.*`, `W02.*`, `scripts/launch-app.sh`,
  `scripts/test-counts/W02`. No locked script was changed or removed, so no lock change was needed
  under `scripts/`, and checking out `w00-done`'s `scripts/` would only have deleted the W01/W02
  checks; running the identical runner is the same test.
- **`w00-done`'s verifier on the `abd5e30` tree:** `python3 -I <(git show w00-done:scripts/testlock.py) verify --root .`
  → `lock: 58 locked file(s) verified`, exit 0.
- **Lock changes since `w00-done`** touching existing locked files: exactly one, D-0018
  (`4d623a3`: `#expect(table.count == 33)` → `== 34` in `Tests/GikhCoreTests/W02_1_Normalizer.swift`,
  no other line), relocked in `9e6f513` with `Lock-Change: D-0018`; D-0018 names the path and has a
  `Reviewed by:` line. D-0010/D-0011/D-0012 all predate `w00-done`. Since reviewer-w02's review
  (`1683541`) the only changes to `Tests/ Sources/ Spikes/ scripts/ lexicon/ Package.swift` are the
  W01.3b fixture lines, the new `W01.3b.sh`, and the two manifest lines for it and the D-0018 relock.
- **Full `scripts/check.sh` at `abd5e30`**, `NO_COLOR=1`, foreground, screen unlocked,
  20:34:30–20:37:45 UTC, `--log` into the clone:
  `# 29 passed, 0 failed`, exit 0. LOCK, LOCK-PINNED and LOCK-AFTER pass; W01.6 and W01.8
  launched the apps, found them alive after 10 s, and captured 1800x900 window screenshots.
- **GUI checks and the later instruction.** At about 20:40 UTC the orchestrator told me not to run
  any GUI check, because the user was using the machine. By then my full run had already finished
  (20:37:45 UTC), W01.6 and W01.8 included. No app it launched or check it started was still
  running (`pgrep` at 20:40:35 UTC found none). I ran no GUI check after the instruction, and no
  non-GUI check needed re-running, because the full run already covered them. My verdicts on
  W01.6/W01.8 rest on that run, on the committed screenshots and `*-run-unlocked.log` files, and on
  reading the scripts. The one later Xcode experiment (the injected warning, under W01.6) only
  built the app and never launched it; it also ran before the instruction.
- **`evidence/W02/check-full-pass.log`:** its header names commit `abd5e30a1da4…` and `tree clean`;
  apart from the timestamp line it is **identical** (`diff`) to my rerun. It matches the tree.

## 2. Per criterion

### W01

| ID | Verdict | Reason and evidence |
|---|---|---|
| W01.1 _(stop)_ | **AGREE (as amended by D-0022)** | Literally, the criterion cannot be met: SwiftPM compiles target `״פרוב־מאדול` as module `_פרוב_מאדול` (c99name printed by the check [ran]). That is exactly what a stop criterion is for; it was escalated (D-0014, D-0020) and the user ruled (D-0022): B→C writes the mangled module name, no alias flags. What the check proves [read, ran]: target name is exactly U+05F4 + Hebrew letters + U+05BE + Hebrew letters, it is a library with a public func, it builds with `-warnings-as-errors`, and the executable target has the line `import ״פרוב־מאדול` (which only compiles through the `-module-alias`/`unsafeFlags` in `Spikes/names/Package.swift`, printed as unasserted evidence). So the check honestly tests its own name line, not the D-0022 mechanism. I tested the D-0022 mechanism myself [ran]: a copy of `Spikes/names` with the `unsafeFlags` removed and `import _פרוב_מאדול` / `import _יסוד` builds with `-warnings-as-errors` and prints `expected-output.txt` exactly. The Xcode side of D-0022 is deferred to W04 (task 0017, open). See finding L1. |
| W01.2 _(stop)_ | AGREE [relied, ran] | `״יסוד` holds only `@_exported import Foundation`; `פרוב` uses `Date` without importing Foundation; passes in my run. Also passes without alias flags via `import _יסוד` (experiment above). |
| W01.3 _(stop)_ | AGREE [relied, read, ran] | `let דאטן = ״דאטן()` then `let ב = ״דאטן()` in one scope, run output matches. |
| W01.3b | AGREE [read, ran] | Fixture declares `func ״הויפט־לויף()` (leading ״, internal ־) and `let לויף־פונקציע = ״הויפט־לויף`, then calls `לויף־פונקציע()`; the program's whole output comes from that call, so both names are genuinely compiled and executed, and output is compared with `expected-output.txt`. Closes reviewer-w02's S4. The "used" test is a textual count ≥ 2 (a comment would satisfy it, L4), but here the run proves use. |
| W01.4 _(stop)_ | AGREE [relied, ran] | Passed in my run. |
| W01.5 | AGREE [relied, ran] | Passed in my run. |
| W01.6 _(stop)_ | **AGREE** [read, ran] | (a) *Warnings as errors:* `project.yml` sets `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES`; the check greps `-warnings-as-errors` in the xcodebuild output. I injected an unused `let` into a copy of `hello.gikh`: `xcodebuild` failed (exit 65) with `hello.gikh:25:9: error: initialization of immutable value … was never used` — compiler warnings in the app's code really are errors, and reported at the `.gikh` line. (b) *.app:* last line of `build.sh` must be an existing `.app` inside the fixture. (c) *Launch, 10 s:* `scripts/launch-app.sh` finds the new process by its exact executable path via libproc, sleeps 10 s, requires it alive and not zombie, then stops it; sound. (d) *Screenshot of its window:* window chosen by owner PID, layer 0, ≥ 50×50; `screencapture -l <id>`; image ≥ 100×100 with ≥ 8 distinct colours. `evidence/W01/xcode-hello.png` [viewed]: a macOS window titled "XcodeHello" showing "שלום, גיך!", the fixture's text. `W01.6-run-unlocked.log` matches the script's output format. Caveat L2 (Xcode's own "no rule to process file" warning). |
| W01.7 _(stop)_ | AGREE [relied, ran] | Passed in my run; my injected-warning experiment also showed `<file>.gikh:N` mapping in xcodebuild. |
| W01.8 _(stop)_ | **AGREE** [read, ran] | Check reads the target name from `project.yml`, requires ״ + Hebrew letters + ־, and requires the built bundle to be `<that name>.app` (NFC-compared); `PRODUCT_NAME` is the same name. It then launches it through the same `launch-app.sh` (alive 10 s, screenshot). `evidence/W01/xcode-yiddish.png` [viewed]: a window titled "״העלא־אפ" showing "שלום פֿון ״העלא־אפ!". My run: `built: …/״העלא־אפ.app`, still running after 10 s, 1800×900 screenshot. |

### W02

| ID | Verdict | Reason and evidence |
|---|---|---|
| W02.0 | AGREE [read, ran] | Not a handover criterion; runs the locked `W02_0_*` suite, requires > 0 tests and exit 0; passed (W00.7 pins the exact total). |
| W02.1 | AGREE [relied, ran] | reviewer-w02 agreed; only change since is the reviewed D-0018 count fix, which I confirmed is the single changed line. Passed. |
| W02.2 | AGREE [relied, ran] | Passed. reviewer-w02's S1 (other invisible characters) is out of the criterion's wording and tracked (task 0026). |
| W02.3 | AGREE [relied, ran] | Passed. |
| W02.4 | AGREE [relied, ran] | Passed. |
| W02.5 | AGREE [relied, ran] | Passed. |
| W02.6 | AGREE [relied, ran] | Passed. |
| W02.7 | AGREE [relied, ran] | Passed. |
| W02.8 | AGREE [relied, ran] | Passed. |
| W02.9 | AGREE [read, ran] | Not a handover criterion; `gikh lexicon --check lexicon` on the real lexicon exits 0. |

Spot-check of reviewer-w02's must-fix items at `abd5e30` [read]: M1 relock done (`9e6f513`);
M2 recorded (D-0019 point 2 for the `build.sh` change and the implementer's readings);
M3 is PROGRESS.md (see N1). Their should-fix items are tasks 0026–0032 (D-0020).

## 3. D-0023: tagging both at `abd5e30` [read, ran]

Sound. At `abd5e30` every check of W00–W02 passes in full (reproduced above), the tree holds no
W03 test (W03's first commit, `4ebe694`, is a descendant), and no later commit on `attempt-003`
touches `Spikes/`, the W01/W02 checks, `launch-app.sh` or the W02 tests, so what was proven is what
later waypoints inherit. The tag commit's own `PROGRESS.md` still says W01 is not reached and
D-0022/D-0023 are not yet in its `DECISIONS.md`; that is the order D-0005 prescribes (records and
logs in the commit after the tag), not a defect, provided that follow-up commit updates PROGRESS.md
(handover: "a waypoint is reached when … PROGRESS.md is updated").

## 4. Findings

**Blocking:** none.

**Medium**

- **M1. `Spikes/` is not locked** (task 0032, open). The subjects of the W01 checks
  (`project.yml`'s warnings-as-errors settings, the fixtures' names, `build.sh`) can be weakened
  after the tag without any lock failure; the checks would still be green. At `abd5e30` I read them
  and they are right. Lock them (or record why not) before the next waypoint is tagged.

**Low**

- **L1. No check covers the module-name mechanism the user chose.** W01.1's check still proves
  `import ״פרוב־מאדול` through `-module-alias` in `unsafeFlags`, which D-0022 forbids in real code.
  It works in SwiftPM (my experiment), but nothing scripted keeps it working, and the Xcode path is
  untested until W04 (task 0017 must stay open until then, as D-0022 says).
- **L2. Xcode builds emit `warning: no rule to process file '….gikh'`**, a build-system warning
  that `SWIFT_TREAT_WARNINGS_AS_ERRORS` does not catch. Recorded in D-0015 point 6 and task 0018;
  W01.6 is met for compiler warnings, but this must be gone before W04's zero-warnings claim.
- **L3. The scripted screenshot test is weak** (≥ 100×100 and ≥ 8 distinct colours, which any
  window with a title bar meets). The window content is proven only by a human looking at the saved
  PNGs, which I did for both.
- **L4. W01.3b's "is used" test is a text count**, so a mention in a comment would satisfy it;
  harmless here because the output comparison proves the call.

**Notes**

- N1. The post-tag commit must update `PROGRESS.md` (W01 and W02 rows, current-position marker)
  and save `git ls-remote --tags origin` output (D-0010 point 10).
- N2. `evidence/W02/check-full-pass.log` was made 3 min after the `0e09012` run in
  `check-screen-unlocked.log` (overlapping runs). Irrelevant now: I reproduced it independently.

## 5. Summary

Every W01 criterion (W01.1 as amended by the user's ruling in D-0022) and every W02 criterion is met
at `abd5e30`; the full run reproduces the claimed log line for line, with the screen unlocked; the
`w00-done` verifier and runner accept the tree; the only change to a previously locked file went
through a reviewed lock change (D-0018).

VERDICT: AGREE — W01 and W02 may be tagged at abd5e30
