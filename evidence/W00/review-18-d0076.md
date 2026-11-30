# Review 18: D-0076, a lock change to scripts/check.sh, W04.10.sh and W07.8.sh (task 0111, colour)

**Reviewer:** reviewer-locks (claude-opus-5-5). I am independent of the change's author (task 0111) and of the scripts' authors.

**Change reviewed:** `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0111/lockchange/`. It contains `README.md`, full copies under `scripts/`, `lockchange.patch`, and `before.sha256` / `after.sha256`.

**Method.**
- Read-only, apart from this file. I made no jj or git writes.
- Every experiment ran under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/`:
  - `colour/` holds the throwaway packages and logs;
  - `combined/` holds the combined W07.8.sh;
  - `root/` was a scratch copy of the repository, built in and then deleted.
- Two W07.8 runs were done one at a time. Disk before them: 16 GiB free.

## 1. Hashes

| File | before (head = `Tests/tests.lock` = author's `before.sha256`) | after (author's copy = `after.sha256`) |
|---|---|---|
| `scripts/check.sh` | `433260359d5074693133ef1b44b4c92c5235cb545e62d1c989b19f0f6d797ecf` | `4ba27a0d1a1b4472bd9242a828da79139aa5fba24e0283bab9e30f24a1e5c761` |
| `scripts/checks/W04.10.sh` | `f63299e54aa7fb510bbd875f00ec3ea07ea104b44bfd72bbcf8b124d4da995a0` | `afd07cbb9747c439dfa754af9cf873c8618773aa5a48dce5a56bcae12c55092e` |
| `scripts/checks/W07.8.sh` | `6815695b71d4b1369d87bef878cba9ef97e87ec5dce1489dd70025cc4a60b052` | `c49ec9a77d562bf3fd3333c33af4755cbe91b84edaabf5843b33050260e2de42` |
| `scripts/checks/W07.8.sh`, **combined with D-0075** (§6) | same | `754980ce0a8ecab5847193fb830804c411ff44c8e545ef42093c9d71e6aa19f1` |

I recomputed every value with `shasum -a 256`. The "before" values equal the `tests.lock` entries.

## 2. My own diff and byte check

- `patch -p1 < lockchange.patch` on copies of the three locked files reproduces the author's copies exactly (`cmp`), with no `.rej` file.
- Each file gains one block of pure insertion: comment lines and `export NO_COLOR=1`. All other lines are identical; a Python line-by-line comparison shows the rest of each file equal after the block.

| File | inserted at line | lines | rest identical | CR | final newline | non-ASCII or control characters |
|---|---|---|---|---|---|---|
| check.sh | 38 (after `export GIKH_ROOT`) | 6 | yes | no | kept | none |
| W04.10.sh | 8 (after `fail()`, before `ROOT=`) | 4 | yes | no | kept | none |
| W07.8.sh | 45 (after `fail()`, before `ROOT=`) | 4 | yes | no | kept | none |

- In check.sh the export comes before the `GIKH_CHECKS_DIR` self-test branch, and check.sh runs every check as `bash "$file"` (line 168) without `env -i` or `unset`.
- So every check, and the self-test, inherits the variable.

## 3. Claim 1: who colours, and when

I reproduced this on my own package (`colour/pkg`, `main.swift:1` = `let x: Int = "s"`). Every run had output to a file and stdin from `/dev/null`. The `-color` columns count `(^| )-(no-)color-diagnostics` in the `-v` output.

```
swift build -v:
hostile (no NO_COLOR, TERM=xterm-256color, COLORTERM)  exit=1 esc=4 plain=0 -color=2 -no-color=1
TERM unset                                            exit=1 esc=4 plain=0 -color=2 -no-color=0
TERM=dumb                                             exit=1 esc=4 plain=0 -color=2 -no-color=0
CLICOLOR=0 CLICOLOR_FORCE=0                           exit=1 esc=4 plain=0 -color=2 -no-color=1
NO_COLOR=1 (TERM=xterm-256color)                      exit=1 esc=0 plain=1 -color=0 -no-color=3
NO_COLOR= (empty)                                     exit=1 esc=0 plain=1 -color=0 -no-color=3
NO_COLOR=0                                            exit=1 esc=0 plain=1 -color=0 -no-color=3
NO_COLOR=1 CLICOLOR_FORCE=1 FORCE_COLOR=1             exit=1 esc=0 plain=1 -color=0 -no-color=3
swift test (same failing package), no NO_COLOR        exit=1 esc=4 plain=0
swift test, NO_COLOR=1                                exit=1 esc=0 plain=1
xcrun swiftc -typecheck, no NO_COLOR, CLICOLOR_FORCE=1 exit=1 esc=0 plain=1
xcodebuild -scheme p, hostile + CLICOLOR_FORCE=1 FORCE_COLOR=1  exit=65 esc=0 plain=1 -color=0 -no-color=2
swift build under a pty (script -q), NO_COLOR=1       colour SGR codes 0, plain=1
passing swift-testing package, with and without NO_COLOR: identical "Test run with 2 tests in 0 suites passed" line, no ESC
```

- A coloured line reads `…/main.swift:1:14: ESC[1;31merror: ESC[1;39mcannot convert…ESC[0;0m`.
- Claim 1 holds:
  - `swift build` and `swift test` colour into a file exactly when `NO_COLOR` is absent;
  - any value of `NO_COLOR` turns colour off;
  - `TERM`, `CLICOLOR`, `CLICOLOR_FORCE` and `FORCE_COLOR` change nothing;
  - `swiftc` run directly and `xcodebuild` do not colour into a file.
- I did not repeat the author's `--build-system native` rows. No check uses that build system.
- **W01.7's premise is false on this toolchain.** With `NO_COLOR=1` the one-line `file:line:col: error:` form is present (plain=1 above). See §7.

## 4. Claim 2: what is affected

**The three affected lines.** I applied the regexes, copied verbatim, to my coloured and plain logs:

```
hostile.log    W04.10:164 0   W04.10:225 0   W07.8:346 0   substring "error:" 1   W01.7-style (ANSI stripped) 1
NO_COLOR1.log  W04.10:164 1   W04.10:225 1   W07.8:346 1   substring "error:" 1   W01.7-style (ANSI stripped) 1
```

- **W04.10:164** reads the `swift build` of nested-names (line 155). Under colour it gives a false FAIL.
- **W04.10:225** is a negative assertion ("a compiler error means Mode C was compiled"). Under colour it becomes vacuous.
- **W07.8:346** reads the sweep and control logs, which come from `swift build` (lines 334–335). Both error maps come out empty, so the sweep passes vacuously.
  - Floors do not catch this. `SWEEP_MIN_*` read `sweep-counts.txt`, written by the generator before any build.
  - The `grep -q '/Sources/sweepcontrol/main.swift'` guard at line 366 does not catch it either: the path comes before the escape codes, so it still matches.

**Spot-check of the survey.** I grepped every `error:`, `warning:`, `x1b`, `NO_COLOR` and `CLICOLOR` in W01.x, W04.2, W04.4, W04.4b, W04.5, W04.6, W05.x, W06.x and W07.x, and read where each log comes from.

- **Strip ANSI first** (unaffected): W01.7:35, W04.4b:44, W04.5:61 and 89, and W05.6:111.
- **Bare substring `error:` or `warning:`**, which survives the escape code placed before the word (unaffected): W04.4:32 (swift build; the only allowed warning is SwiftPM's own, uncoloured), W04.6:85 and 94 (gikh compile/swiftc and xcodebuild), W04.2:50, W07.2:610, W07.8:284, 299 and 315.
- **`": warning: "` / `": error: "` with the colon-space in front.** These forms *would* break under colour. Every use reads gikh's own output, which is plain:
  - W06.7:145–146 reads to-yiddish and `gikh fmt` stderr;
  - W06.8:116, 171 and 176 read `gikh to-yiddish` and `to-english` stderr;
  - W06.3:112 and W06.4:113 read the `te2.err` / `te.err` stderr of `gikh to-english`;
  - W06.5:124 and W05.9:122 also read gikh output.

  I agree with the survey's reasoning: they parse gikh, not the compiler.
- **Location before the escape codes** (unaffected): W06.4:198 `main\.gikh:22:`.
- **Cosmetic only** (they feed failure messages): W07.8:275, 291, 327, 665 and 693.
- **swiftc direct** (unaffected): W07.8:716.

**Checks newer than the author's survey.** The survey was made at `23b124d`, with 658 locked files; head has 702. Three checks have been added since, and I read them:
- **W04.11** already does `export NO_COLOR=1` at line 10. Its `: error: ` matches (101, 117) read `gikh compile` output anyway.
- **W06.9** matches only substrings in gikh stderr. Its `swift test` count parser has the same form as all others, and I showed above that the summary line is identical with and without colour.
- **W07.10** compiles its sweep and F5 probes with `xcrun swiftc` directly (lines 74 and 192), so its `^\S*sweep\.swift:(\d+):\d+: error: ` (199) is unaffected.

The conclusion stands: only W04.10 and W07.8 change result, and those two get the line.

**Should a W07.8 floor be raised so that a vacuous sweep cannot pass again, whatever the cause?** A count floor is the wrong tool.
- The 3 control errors are synthesis artefacts. A better synthesiser may legitimately bring them to 0, so a floor on "fail without the library" would have to be lowered by another lock change.
- The robust guard is a consistency assertion. **If either build exits non-zero, the parser must have read at least one `main.swift:L:C: error:` line from its log; otherwise fail ("the sweep build failed but no error line could be read").** Today neither build's exit status is even recorded (lines 334–335).
- This catches any future change in diagnostic format, not only colour.
- I recommend it as a follow-up, together with the step-3 autoclosure note of review 17. It is not required for task 0111, whose cause the `NO_COLOR` line removes.
- W04.10:225 has the same shape of weakness. It is a negative regex with no positive control in the same log. The same kind of guard fits there: the log must show the plugin's refusal, which line 220's `lines` already requires. So W04.10:225 is acceptable as it is.

## 5. Claim 3: independent of the environment, through check.sh and directly

I ran the combined W07.8.sh directly in a hostile environment on a scratch copy of the repository: `env -u NO_COLOR TERM=xterm-256color COLORTERM=truecolor CLICOLOR_FORCE=1 FORCE_COLOR=1`, with `GIKH_MODE_A_DIR` set to the main checkout's `.mode-a`.

- **Run 1, library at head** (06:53–07:00 UTC). Exit 1, failing only on D-0075's expected step-4 result (`attribute without reason: …״גיך.swift:342`). The sweep is not vacuous:
  ```
  sweep: 9 calls; 3 fail without the library too (synthesis, excluded); 0 fail only with the library, 0 of them ambiguous
  ```
  Every other step passed: calls (21 values equal), classstatics, Sendable, ranking 14/14, and English 6 sources.
- **Run 2, the same with the H2 one-line library fix** (`@_disfavoredOverload ` removed at :342; 07:01–07:06 UTC). **Exit 0.** The same sweep line appears, with `124 carry @_disfavoredOverload; 62 reachable`, and 0 offenders.

The author's runs 1–9 and probe 4b cover the old scripts: a false FAIL and a vacuous PASS in the hostile environment, and the check.sh path.
- I did not repeat W04.10 or check.sh end to end.
- The mechanism (§3), the regex results (§4) and the fact that the insertion is pure (§2) are enough to show that the line makes both direct runs and check.sh runs independent of colour variables.
- Checks without the line are unaffected when run directly (§4).

## 6. The combined W07.8.sh (D-0075 + D-0076)

Built at `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/combined/scripts/checks/W07.8.sh`. I applied D-0075's `W07.8.sh.diff` and then D-0076's W07.8 hunk to head's file. Both applied cleanly, with no `.rej`.

| Comparison | Result |
|---|---|
| combined against D-0075's file | only `44a45,48`, the NO_COLOR block |
| combined against D-0076's file | only `482c482,483` and `486c487,488`, the autoclosure hunks |
| combined against head | 10 changed lines (+2 net from D-0075, +4 from D-0076); 763 lines |
| order of application | the reverse order gives a byte-identical file |
| `bash -n` | ok |

SHA-256 of the combined file: `754980ce0a8ecab5847193fb830804c411ff44c8e545ef42093c9d71e6aa19f1`.

Runs: see §5. It fails at head only by D-0075's design, and passes (exit 0) once the H2 library fix is in. **The combined file is what should enter `tests.lock`**, in the same merge as the H2 implementation.

## 7. The author's open points

1. **Set the variable, or strip ANSI codes?** Setting it is right for this change.
   - It removes the cause for every check at once, including checks not yet written that run through check.sh.
   - It is a one-line insertion that changes no parser.
   - Stripping (as in W01.7, W04.4b, W04.5 and W05.6) is defence in depth and could be added later without conflict.
   - The author's rule for new checks should be recorded in D-0076: a check that matches `swift build`/`swift test` compiler lines exports `NO_COLOR=1` itself or strips ANSI codes. W08 checks are being written now.
2. **Leaving `CLICOLOR_FORCE` alone: agreed.** Measured to have no effect with or without `NO_COLOR` (§3). Unsetting it would add a line that guards against nothing.
3. **W01.7's comment (lines 13–15)** says `NO_COLOR` "is deliberately not set: it switches swift to a multi-line diagnostic layout without the one-line form". That is false on this toolchain (§3), and from now on check.sh always sets it.
   - It changes no result: W01.7 strips ANSI and matches substrings, and the author's run 5 shows W01.7 passing with `NO_COLOR=1` through check.sh.
   - It does contradict the runner. A later agent could read it as a reason to remove the runner's line, or not to add the line to a new check.
   - **My recommendation: correct it in this same lock change**, as a comment-only edit, because it is cheap now and would need its own lock change later. For example: "NO_COLOR is set by scripts/check.sh (task 0111, D-0076); swift 6.4.2 keeps the one-line form with it. Colour escapes are stripped before matching anyway, so a direct run does not depend on it."
   - I do not make the verdict depend on it, because it changes no result. If it is added, it needs only a byte check: comment lines only, no CR, final newline kept. I will do that check on request.

## 8. Findings

1. The change is exactly what it claims: three pure insertions of a comment plus `export NO_COLOR=1`; the patch reproduces the copies; the "before" hashes equal `tests.lock`.
2. Claim 1 is confirmed independently, including `swift test`, a pty, `swiftc` direct and `xcodebuild`.
3. Claim 2 is confirmed. The three affected lines fail or go vacuous under colour and work with `NO_COLOR=1`. Every other compiler- or xcodebuild-matching line in the surveyed checks is unaffected. The three checks added since the survey (W04.11, W06.9, W07.10) are also unaffected; W04.11 already sets the variable.
4. Claim 3 is confirmed for W07.8 by running it directly in a hostile environment: the sweep is not vacuous (3 control errors seen), and the run exits 0 with the H2 library fix.
5. The combined W07.8.sh is exactly the two diffs, independent of order; SHA-256 `754980ce…19f1`.
6. **Recommendations, not blockers:**
   - (a) fix W01.7's false comment in this lock change (§7.3);
   - (b) follow-up: in W07.8 step 3, record both builds' exit status and fail when a failed build yields no parsable error line (§4), together with review 17's step-3 autoclosure note.

**The decision record (D-0076) should state:**
- the measured rule (§3);
- the affected lines and their failure modes (false FAIL at W04.10:164, vacuous PASS at W04.10:225 and W07.8:346);
- the three before/after hashes;
- that W07.8's new hash is the combined `754980ce…19f1` when D-0075 is applied in the same merge;
- the rule for new checks (§7.1);
- that `CLICOLOR_FORCE` is not unset, and why;
- what was decided about W01.7's comment.

VERDICT: APPLY
