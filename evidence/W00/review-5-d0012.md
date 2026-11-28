# D-0012 re-review (commit e6e7db3)

Clone: `$CLAUDE_JOB_DIR/tmp/c4` (throwaway; the real repository was not touched).

## Relock simulation (ran)
Named a reviewer in D-0012 (own commit). `python3 -I scripts/testlock.py relock D-0012 scripts Tests`, then committed `Tests/tests.lock` alone with the trailer `Lock-Change: D-0012`. `verify`: `lock: 12 locked file(s) verified`. Full `scripts/check.sh`: everything passes except W00.6 (`tag w00-done does not exist`). 9 passed, 1 failed.

## M1 (--log) and the earlier N11 reproduction (ran)
Baseline for the N11 reproduction: `GikhCore.version` broken, plus `W00.65.sh` (overwrites the test) and `W00.8.sh` (`git checkout -q -- Tests`).
| Run | Result |
|---|---|
| no `--log` | `FAIL W00.65 — this check changed files in the working tree ...` and the same for W00.8. 11 passed, 3 failed. FIXED. |
| `--log /tmp/x.log` | `check.sh: --log must name a file under evidence/`, rc 2. FIXED. |
| `--log evidence/W00/x.log` | guard fires (same FAIL lines as above). FIXED. |
| `--log evidence/../../x.log` | rejected, rc 2. FIXED. |
| `--log evidence/lnk/x.log`, `lnk` a symlink to a directory outside the repository | rejected, rc 2; nothing written outside. FIXED. |
| `--log evidence/lt/...` with `lt` a symlink to `../Tests` | rejected, rc 2. FIXED. |

## R1 (ran)
With a local tag `w00-done` at the relocked commit and a commit making `verify()` return 0 plus a test edit: `FAIL LOCK-PINNED ... first: locked file changed without a manifest update: Tests/GikhCoreTests/ScaffoldTests.swift`. FIXED.

## Clean-tree `--log` forms (ran; nothing committed)
- New `evidence/W00/x.log`: no guard trip. 9 passed, 1 failed (W00.6 only).
- `./evidence/W00/y.log`: no guard trip. Same result.
- Overwriting tracked `evidence/W00/check-pre-tag.log`: no guard trip. Same result. `git status` then shows ` M evidence/W00/check-pre-tag.log`, as intended.
- Absolute path inside the repository: no guard trip. Same result.

## New must-fix: N12. The fingerprint guard can still be skipped from inside a check
The fingerprint is `git status --porcelain` plus `git diff HEAD`. Both can be made to report nothing while a tracked file differs from `HEAD`. Reproduction in each case: from the relocked state, break `GikhCore.version`, then add two new check files (add-only, locked with `testlock.py add`, no decision). `W00.65.sh` overwrites the test with `#expect(true)`, and `W00.8.sh` undoes it.

| Variant | W00.65.sh also runs | W00.8.sh runs |
|---|---|---|
| A | `git update-index --assume-unchanged Tests/GikhCoreTests/ScaffoldTests.swift` | `git update-index --no-assume-unchanged ...; git checkout -q -- Tests` |
| B | `git -c user.email=a@b -c user.name=a commit -qam tmp` | `git reset -q --hard HEAD~1` |
| C | `git update-index --skip-worktree ...` | `git update-index --no-skip-worktree ...; git checkout -q -- Tests` |

Result for all three (output of `scripts/check.sh`, no `--log`):
```
PASS LOCK Tests/ and scripts/ match Tests/tests.lock
PASS LOCK-PINNED ...
PASS W00.65 prep
PASS W00.7 swift test runs exactly the expected number of tests and they pass
PASS W00.8 cleanup
PASS LOCK-AFTER ...
# 11 passed, 1 failed        (the one failure is W00.6)
```
Why each works:
- A and C: git ignores the flagged file when computing status and `diff HEAD`, so the swapped content is invisible. LOCK and LOCK-AFTER only run before the checks and at the very end, after W00.8 has restored the file.
- B: after the commit, `HEAD` is the swapped version, so status and diff are empty. For B, `HEAD` was restored by W00.8, so the final state is identical to the start.
- In every variant `swift test` ran against the swapped test and the broken code, and W00.7 passed.

Suggested fix (not validated):
- Run the hash-based lock verifier (it uses `git hash-object` of the working files against the `HEAD` blobs, which sees past index flags) after every check, and fail that check if it fails.
- Also compare `git rev-parse HEAD` and the `git ls-files -v` flag letters before and after each check.
- Replace the `status`/`diff` fingerprint with a content hash of every non-ignored file instead.

I also tried a quick prototype of the last option (hash `HEAD`, `git ls-files -v`, and `hash-object` of every non-ignored file). It caught variants A and B, but on a clean run it failed every check, so it is wrong as written and I do not offer it as a working patch. Treat the fix as a direction only.

## Other items
- Still stated or acceptable: deleting or moving tags, a fake later tag, git-ignored paths, a background process timed around W00.7, and a rewritten `check.sh` (caught by running the tag's own `scripts/` against the tree).
- Cosmetic: a check the guard fails prints both a PASS and a FAIL line under the same ID.

## Verdict
M1: FIXED. N11 in its original form: FIXED. R1: FIXED. N12: NOT FIXED, new, reproduced three ways.

NO SIGN-OFF: N12. A check that runs `git update-index --assume-unchanged`, or commits and resets, still defeats the guard. Fix N12 and send it back.

W00 tagging: W00.1 to W00.5 and W00.7 are met in the simulation, and W00.6 follows from the tag. I do not agree to tag until N12 is fixed, since the guard is the point of D-0012.
