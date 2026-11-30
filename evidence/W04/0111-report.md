# Task 0111: check results depend on the caller's colour settings — lock change proposal

Author: colour-0111 (continuing tests-w04's work; handoff `evidence/handoffs/tests-w04.md`).
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0111/` (below: `$T`). Toolchain: Swift 6.4.2, Xcode 27.2.

## 1. The change (three locked files, one line each plus a comment)

`export NO_COLOR=1`:
- in `scripts/check.sh`, right after `export GIKH_ROOT="$ROOT"`, so every check run through the
  runner gets it;
- in `scripts/checks/W04.10.sh` and `scripts/checks/W07.8.sh`, right after `fail()`, so a direct
  run of the two checks whose results colour actually changes does not depend on the caller.

Files: `lockchange/scripts/check.sh`, `lockchange/scripts/checks/W04.10.sh`,
`lockchange/scripts/checks/W07.8.sh` (full copies); `lockchange/lockchange.patch` (`diff -ru`,
applies with `patch -p1` at the repository root; `patch --dry-run -p1` at head succeeds);
`lockchange/before.sha256` (equal to the `Tests/tests.lock` entries at head) and
`lockchange/after.sha256` (both `shasum -a 256 -c` format, repository-relative paths; run
`before` at the repository root and `after` inside `lockchange/`).

To apply (orchestrator, after review): copy the three files over, then
`python3 -I scripts/testlock.py relock D-NNNN scripts/check.sh scripts/checks/W04.10.sh scripts/checks/W07.8.sh`.

## 2. When compiler output is coloured (acceptance criterion 1)

Throwaway package `$T/exp/pkg` (an executable whose `main.swift:1` is `let x: Int = "s"`). Every
case is run with stdout and stderr redirected to a file and stdin from `/dev/null`, as the checks
do. Harness: `$T/exp/matrix.sh <pkgdir>` and `$T/exp/matrix2.sh` (rerun them with
`$T/exp/matrix.sh $T/exp/pkg` and `$T/exp/matrix2.sh`; each case's log is `m-<label>.log` beside the
package). The `-color-diag` columns count `(^| )-(no-)color-diagnostics` in the `-v` output. The
one `-no-color-diagnostics` in the coloured rows is SwiftPM compiling `Package.swift`, not the
target.

```
hostile                      exit=1 esc_lines=5  -color-diag=2 -no-color-diag=1 plain_error_lines=0
TERM-unset                   exit=1 esc_lines=5  -color-diag=2 -no-color-diag=1 plain_error_lines=0
TERM=dumb                    exit=1 esc_lines=5  -color-diag=3                  (matrix2)
TERM=xterm-256               exit=1 esc_lines=5  -color-diag=2 -no-color-diag=0 plain_error_lines=0
CLICOLOR=0                   exit=1 esc_lines=5  -color-diag=2 -no-color-diag=0 plain_error_lines=0
CLICOLOR_FORCE=0             exit=1 esc_lines=5  -color-diag=2 -no-color-diag=1 plain_error_lines=0
NO_COLOR=1                   exit=1 esc_lines=0  -color-diag=0 -no-color-diag=3 plain_error_lines=1
NO_COLOR=empty               exit=1 esc_lines=0  -color-diag=0 -no-color-diag=3 plain_error_lines=1
NO_COLOR=0                   exit=1 esc_lines=0  -color-diag=0 -no-color-diag=3 plain_error_lines=1
NO_COLOR=1+CLICOLOR_FORCE=1  exit=1 esc_lines=0  -color-diag=0 -no-color-diag=3 plain_error_lines=1  (also FORCE_COLOR=1)
native-hostile               exit=1 esc_lines=0  -color-diag=0 -no-color-diag=2 plain_error_lines=2  (--build-system native)
native-CLICOLOR_FORCE=1      exit=1 esc_lines=0  -color-diag=0 -no-color-diag=3 plain_error_lines=2
native-NO_COLOR=1            exit=1 esc_lines=0  -color-diag=0 -no-color-diag=2 plain_error_lines=2
swift test (passing pkg) hostile / NO_COLOR=1   exit=0 esc_lines=0 / 0
swiftc -typecheck hostile / +CLICOLOR_FORCE=1   exit=1 esc_lines=0 plain_error=1 (both)
xcodebuild hostile+CLICOLOR_FORCE=1             exit=65 esc_lines=0 -color-diag=0 -no-color-diag=2 plain_error=1
```

("hostile" = `env -u NO_COLOR TERM=xterm-ghostty COLORTERM=truecolor`.) A coloured error line looks
like `…/main.swift:1:14: ESC[1;31merror: ESC[1;39mcannot convert…ESC[0;0m`, so the plain `: error: `
text is broken.

Conclusions:
- **Who decides:** `swift build` (and the build inside `swift test`, which uses the same backend)
  with its default SwiftBuild backend. It passes `-color-diagnostics` to swift-frontend (and
  `-fcolor-diagnostics` to clang) **whenever the variable `NO_COLOR` is absent** from its
  environment. It does this even when the output goes to a file. With `NO_COLOR` present, whatever
  its value (`1`, `0`, empty), it passes `-no-color-diagnostics`.
- **What does not matter:** `TERM` (unset, `dumb`, `xterm-256color`, `xterm-ghostty`), `COLORTERM`,
  `CLICOLOR`, `CLICOLOR_FORCE` and `FORCE_COLOR`, nor whether stdout or stderr is a terminal.
- **The native build system** (`--build-system native`) decides by isatty instead: never coloured
  into a file, coloured under a pty (handoff, `pty-native.log`).
- **`swiftc` run directly** (`gikh compile`, the W07.8 `-dump-ast` step) and **`xcodebuild`**
  (which always passes `-no-color-diagnostics`) never colour into a file.
- **SwiftPM's own lines** (`error: Build failed`, plugin errors, `warning: no rule to process file`)
  are not coloured into a file.
- **Under a pty**, SwiftPM writes `ESC[2K` line clears even with `NO_COLOR=1`. No check gives a
  build a terminal, so this does not matter.
- **A passing `swift test`** prints no colour into a file.

So `NO_COLOR` alone controls the colour, and setting it settles the result for every case.
`CLICOLOR_FORCE` needs no unsetting: it has no effect, measured with and without `NO_COLOR`.

## 3. Survey of check.sh and scripts/checks/*.sh at head (acceptance criterion 2)

`scripts/check.sh` does not touch colour. Nothing in it names `NO_COLOR`, `TERM` or `CLICOLOR`. It
exports `GIKH_ROOT` and `GIT_NO_REPLACE_OBJECTS` and runs each check as `bash "$file"`, so the
caller's environment reaches every check unchanged. Command used:
`grep -n -E 'error:|warning:|\\x1b|\\033|NO_COLOR|TERM|CLICOLOR' scripts/check.sh scripts/checks/*.sh`,
then each hit was read for where its text comes from.

**Affected: they match `swift build` compiler lines with a pattern that the ESC codes break.**

| Check, line | Pattern | Effect under colour |
|---|---|---|
| W04.10:164 | `^(.*?):(\d+):(\d+): error: ` on the deliberate-error build | **false FAIL** (the reported bug) |
| W04.10:225 (`check_refused`) | `\.swift:\d+:\d+: error:` must NOT occur ("Mode C was never compiled") | **silent false PASS**: the negative assertion becomes vacuous |
| W07.8:346 | `/Sources/<t>/main\.swift:(\d+):\d+: error: (.*)` on the sweep and control builds | **silent false PASS**: both maps are empty, so "no call fails only with the library" holds trivially. The floors (`SWEEP_MIN_*`) do not catch it: they read `sweep-counts.txt`, written by the generator, not by the logs. |
| W07.8:275, 291, 327, 665, 693 | `grep -E '\.swift:[0-9]+:[0-9]+: error:'` | cosmetic: they only feed failure messages, which would show no error line |
| W07.8:716 | the same, on `swiftc -dump-ast` output | not affected (`swiftc` direct) |

**Not affected, with the reason:**
- **Substring tests of `error:` or `warning:`** still match, because the ESC code comes *before*
  the word. This covers W04.4:32, W04.10 `other_warnings` and lines 112 and 182, W04.6:85 and 94,
  W04.2:50, W07.2:610, and W07.8:284, 299 and 315.
  - W04.6's logs come from `gikh compile` (`swiftc`) and `xcodebuild`.
  - W04.2's log is gikh's own output.
  - The only allowed warning (`no rule to process file`) is SwiftPM's own and is uncoloured.
- **W06.4:198 `main\.gikh:22:`** matches the location, which comes before the ESC codes.
- **W01.7, W04.4b, W04.5 and W05.6** already strip `\x1b\[[0-9;]*m` before matching.
- **W05.9, W06.2, W06.3, W06.4, W06.5, W06.7 and W06.8** (including W06.8:116 `split(": error: ")`)
  parse gikh's own output. gikh prints plain text: `grep -rn 'NO_COLOR|CLICOLOR|isatty|COLORTERM'
  Sources Plugins` finds nothing.
- **The many `Test run with N tests` parsers** are safe: `swift test` writes no colour into a file,
  and their `sed` allows a prefix anyway.
- **W04.10's Xcode parts** and `check_refused` on SwiftPM plugin errors match uncoloured lines.

Only W04.10 and W07.8 change result. That is why only they, and the runner, get the line.

## 4. Proof (acceptance criterion: same result whatever the colour variables hold)

### 4a. Real checks on a throwaway copy of the repository at head

Head was `23b124d` (git HEAD of the colocated checkout; at that point the lock verified 658 files).
The copy was made with
`rsync -a --exclude .build --exclude .swiftpm --exclude /.worktrees --exclude /.jj <checkout>/ $T/demo/`.
It keeps `.git`, because `testlock.py` and check.sh's fingerprint read it, and `.mode-a` without
its build directories, because W07.8 reads it by default. `cmp` confirmed that the three scripts
in the copy were identical to the main checkout's.

"hostile" = `env -u NO_COLOR TERM=xterm-ghostty COLORTERM=truecolor CLICOLOR_FORCE=1 FORCE_COLOR=1`.
Runs 1–3 were typed by hand; runs 4–9 are `$T/runs/rest.sh`. Logs are in `$T/runs/<n>-*.log`, and
check.sh's per-check logs from runs 4–7 are in `$T/runs/check-logs-last/`.

| # | Scripts | How | Env | Result (from the log) |
|---|---|---|---|---|
| 1 | original | `GIKH_ROOT=$PWD bash scripts/checks/W04.10.sh` | hostile | exit 1: `no 'error:' line at B/y.gikh:4 in the build output` (the reported bug) |
| 2 | original | the same | `NO_COLOR=1` | exit 0 |
| 3 | **new** | the same | hostile | exit 0; `nested-names: the deliberate error is reported at B/y.gikh line 4`, the same-name refusals pass |
| 4 | **new** | `bash scripts/check.sh --only W04.10` | hostile | `PASS W04.10` (LOCK, LOCK-PINNED and LOCK-AFTER FAIL, as expected: the scripts are changed and not yet relocked) |
| 5 | **new** | `bash scripts/check.sh --only W01.7` | hostile | `PASS W01.7`, so W01.7 passes with `NO_COLOR=1` now set by the runner |
| 6 | **new** | `GIKH_ROOT=$PWD bash scripts/checks/W07.8.sh` | hostile | pass; `sweep: 9 calls; 3 fail without the library too …; 0 fail only with the library` |
| 7 | original | `bash scripts/check.sh --only W04.10` | hostile | `FAIL W04.10 — no 'error:' line at B/y.gikh:4 in the build output` |
| 8 | original | W07.8 directly | hostile | **pass, but vacuous**: `sweep: 9 calls; 0 fail without the library too` (the control's three errors are invisible) |
| 9 | original | W07.8 directly | `NO_COLOR=1` | pass; `sweep: 9 calls; 3 fail without the library too …` (the same as run 6) |

The `exit=` values printed in `$T/runs/rest.out` are wrong and must be ignored. My helper evaluated
`$?` after a `$(date)` substitution, so it reported date's status. The table is taken from the
logs.

Runs 2/3, 7/4 and 9/6/8 show the following:
- The new scripts give in the hostile environment the result the old ones give with `NO_COLOR=1`.
- The old scripts give a false FAIL (W04.10) and a vacuous PASS (W07.8) in the hostile environment.
- With `NO_COLOR=1` already set, the new line changes nothing. It sets the same variable, and runs
  6 and 9 print identical sweep and floor lines.

The demonstration copy was deleted afterwards, for disk space (it was 2.3 GB; the disk had filled
up earlier, see §6). To rerun it:
1. Recreate the copy with the rsync above.
2. Run the table's commands from inside the copy.
3. Install the new files with `cp $T/lockchange/scripts/check.sh scripts/` and
   `cp $T/lockchange/scripts/checks/{W04.10,W07.8}.sh scripts/checks/`.
4. Check them with `shasum -a 256 -c $T/lockchange/after.sha256` from `$T/lockchange`.

Runs take about 2 minutes (W04.10 directly) and about 3 minutes (W07.8) each when the machine is
quiet.

### 4b. The negative assertion W04.10:225 and the runner alone (a small probe)

W04.10 fails before it reaches `check_refused` in the hostile environment, so line 225's vacuity
cannot show in runs 1 and 7. The probe `$T/mini/probe/P.1.sh` does the following:
- it builds `$T/mini/pkg`, the package with the type error, to a file;
- it applies the three regexes, copied verbatim, of W04.10:164, W04.10:225 and W07.8:346;
- it passes only if all three see the error line.

It was run through the original and the new check.sh with
`GIKH_CHECKS_DIR=$T/mini/probe GIKH_CHECK_LOG_DIR=…`. That skips the lock. Outside a git
repository, check.sh's fingerprint then always reports "changed files", which is a harness
artefact. Logs are in `$T/mini/logs/<case>/`.

```
orig-checksh-hostile   FAIL P.1 … lines with ESC: 5; W04.10:164 matches 0; W04.10:225 matches 0; W07.8:346 matches 0
new-checksh-hostile    PASS P.1   (env inside the check: NO_COLOR=1 …; matches 1/1/1)
orig-checksh-NO_COLOR  PASS P.1
new-checksh-NO_COLOR   PASS P.1
direct, hostile        exit 1, matches 0/0/0   (a check without the line is not protected when run directly)
```

So under colour, line 225 ("no compiler error, so Mode C was never compiled") would hold even if
Mode C had been compiled with errors. With the change it sees them.

## 5. Choices no decision settles (for the orchestrator to record)

1. **The variable is set rather than the logs stripped.** Measured fact: `NO_COLOR` alone controls
   the colour. One line per file is the smallest change. Stripping `\x1b\[[0-9;]*m` in W04.10 and
   W07.8, as W01.7 and W04.5 already do, would also survive a future toolchain that colours some
   other way, but it is a larger edit to two parsers. It is not done; it could be added later
   without conflict.
2. **The checks set `NO_COLOR` themselves only where colour changes the result** (W04.10, W07.8).
   check.sh covers every other check. A check run directly that only matches substrings is
   unaffected (§3).
3. **`CLICOLOR_FORCE` and `FORCE_COLOR` are not unset.** They were measured to have no effect, with
   or without `NO_COLOR`, on swift build, swiftc and xcodebuild.
4. **W01.7's comment (lines 13–15) is now wrong** but is left unchanged. It says NO_COLOR is
   "deliberately not set", because it would switch swift to a layout without the one-line form.
   The measurements show the one-line form with `NO_COLOR=1` (`$T/exp/pkg/m-NO_COLOR=1.log`), and
   run 5 shows W01.7 passing under it. Through check.sh it now always runs with `NO_COLOR=1`.
   Correcting the comment is a comment-only lock change; it is left to the orchestrator.
5. **A suggested rule for future checks** (W08 is being written now): a new check that matches
   `swift build` or `swift test` compiler lines must either `export NO_COLOR=1` itself or strip
   ANSI codes before matching. check.sh covers runs made through it.

## 6. Environment notes

- **The disk filled up during this task.** My first rsync of the checkout, which included the
  `.mode-a/*/.build` directories, failed with `No space left on device` at 263 MiB free. I deleted
  my partial copy and my own build directories at once and told team-lead. Big consumers at the
  time:
  - `$CLAUDE_JOB_DIR/tmp`: 40 GB
  - `.worktrees`: 18 GB
  - the root `.build`: 2 GB

  Other agents' builds at around 21:50 local time (05:50 UTC) may have failed with ENOSPC. Such
  failures are spurious. Space later recovered (17–26 GB) without any action of mine on other
  files.
- **No build failure of mine was unexplained.** `spurious/` is empty.
- **W01.7 built inside the copy's `Spikes/`.** In run 5, W01.7, run through check.sh, built
  `Spikes/plugin-error/.build` and `Spikes/xcode-error/.build` inside the throwaway copy. That is
  the check's own behaviour, in scratch, not in the repository.

## 7. DECISIONS entry text (proposed, D-NNNN)

> **D-NNNN — Checks run with `NO_COLOR=1` (task 0111).**
>
> **The problem.** SwiftPM's default SwiftBuild backend makes `swift build` (and the build in
> `swift test`) pass `-color-diagnostics` whenever `NO_COLOR` is absent from the environment. It
> does so even into a file, and `TERM`, `COLORTERM`, `CLICOLOR`, `CLICOLOR_FORCE`, `FORCE_COLOR`
> and isatty do not change it. `NO_COLOR` with any value turns it off. `swiftc` run directly and
> `xcodebuild` never colour into a file. Coloured error lines broke three matches:
> - W04.10's error match, a false FAIL;
> - W04.10's "no compiler error" assertion, a vacuous PASS;
> - W07.8's sweep parser, a vacuous PASS; the sweep floors do not catch it.
>
> **The change.** `scripts/check.sh` exports `NO_COLOR=1` for every check. W04.10 and W07.8 also
> export it, so that direct runs are covered too. Other checks match only substrings that colour
> leaves intact, or strip ANSI codes already, or parse gikh's uncoloured output.
>
> **Rule for future checks.** A new check that matches compiler lines from `swift build` or
> `swift test` must export `NO_COLOR=1` or strip ANSI codes.
>
> **Evidence.** Task 0111's report (the lockchange README). Locked files changed: `scripts/check.sh`,
> `scripts/checks/W04.10.sh`, `scripts/checks/W07.8.sh`.

## Files added or changed (all in scratch; nothing in the repository)

- **The change:** `$T/lockchange/scripts/check.sh`, `$T/lockchange/scripts/checks/W04.10.sh`,
  `$T/lockchange/scripts/checks/W07.8.sh`, `$T/lockchange/lockchange.patch`,
  `$T/lockchange/before.sha256`, `$T/lockchange/after.sha256` and `$T/lockchange/README.md`
  (this file).
- **Experiment scripts and logs:** `$T/exp/matrix.sh` and `$T/exp/matrix2.sh` (tests-w04's
  `run.sh` and older `out-*.log` files are also kept), with the logs `$T/exp/*/m-*.log`.
- **The probe:** `$T/mini/` (probe, both check.sh copies, the package, `logs/`).
- **The demonstration:** `$T/runs/` (the logs, `rest.sh`, `check-logs-last/`).
- **Leftover:** `$T/repo/` is tests-w04's stale `git archive` of 61dee24f, not used.

VERDICT: DONE
