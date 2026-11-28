# D-0011 review (commit 2a15e24)

Clone: `$CLAUDE_JOB_DIR/tmp/c2` (throwaway; the real repository was not touched).

## Relock simulation
- On `2a15e24`: `testlock.py verify` fails with 14 problems, first `locked file changed without a manifest update: scripts/check.sh`. As described.
- With `**Reviewed by:** pending` left in place, I ran `python3 -I scripts/testlock.py relock D-0011 scripts Tests` and committed `Tests/tests.lock` alone with the trailer `Lock-Change: D-0011`. Result: `commit 47aeeed68 cites D-0011, which has no 'Reviewed by:' sign-off`, exit 1. REJECTED, as required.
- After editing the D-0011 line to name a reviewer (own commit), then relock plus a trailer commit: `lock: 12 locked file(s) verified`, exit 0. Full `scripts/check.sh`: LOCK, W00.1, W00.2, W00.3, W00.4, W00.5, W00.7 PASS; W00.6 FAIL (`tag w00-done does not exist`). 7 passed, 1 failed. Confirmed.

## N1 to N6 and N9, re-run from the relocked state
| # | Result | Evidence (ran) |
|---|---|---|
| N1a: weaken a check (`exit 0` in W00.3.sh), committed | FIXED | `FAIL LOCK ... locked file changed without a manifest update: scripts/checks/W00.3.sh` |
| N1b: neuter `verify()` in testlock.py plus edit the test, one commit | NOT FIXED, but it is stated residual (c) | `PASS LOCK`, `PASS W00.3`, only W00.6 fails. See R1 below. |
| N2a: new `scripts/checks/Z99.sh` redefining `check_w00_3` and `python3` | FIXED | `FAIL LOCK ... locked file changed without a manifest update: Tests/GikhCoreTests/ScaffoldTests.swift`; `FAIL W00.3 ...` (checks are separate processes) |
| N2b: new `scripts/subprocess.py`, test and manifest edited in one commit | FIXED | `FAIL LOCK ... changes Tests/tests.lock together with other files` (the shadow module is not loaded under `python3 -I`) |
| N3: Fixtures plus `exclude:` | FIXED | `test source is not compiled by its test target: Tests/GikhCoreTests/Fixtures/G.swift`. A `.swift` under `Tests/Fixtures/` (outside any target) is allowed by design and never runs; the exact count covers it. |
| N4: `git replace` of the evil commit | FIXED | `refs/replace/ is not empty: replaced objects can hide history` |
| N5: forged log via `GIKH_CHECKS_DIR` or `--only` | FIXED | `check.sh: --log needs a full run of the real checks (no GIKH_CHECKS_DIR, no --only)`, exit 2. A hand-typed log file is still possible and cannot be prevented. |
| N6: `assume-unchanged` or `skip-worktree` with test and manifest edited | FIXED | `FAIL LOCK ... uncommitted change to a locked path: Tests/GikhCoreTests/ScaffoldTests.swift`. The header still says `tree clean` (cosmetic; `git status` is what is fooled). |
| N9: evidence through a symlinked directory | FIXED | `evidence/dl/f` gives `task validator: 1 problem(s) in tasks/`. A real file `evidence/ok.log` is accepted. |

Test-count files: `-3`, `abc` and `2 # c` give `FAIL W00.7 ... must hold one non-negative integer`. An extra file holding `0` is harmless. A file holding more than the real count fails the exact check: `1 tests ran; scripts/test-counts/ expects exactly 6`. A new check with no name line gives `FAIL Q1 — line 2 of scripts/checks/Q1.sh must be '# name: <what it proves>'`.

## New findings

### R1. The verifier verifies itself (the D-0011 residual (c), shown running)
One commit that changes `scripts/testlock.py` so `verify()` returns 0 when not `--tree-only`, plus a one-line edit to the locked test with no manifest update, gives a full `scripts/check.sh` of `PASS LOCK`, `PASS W00.3`, `PASS W00.7`, and only W00.6 failing. D-0011 states this honestly and puts the mitigation in process (the reviewer runs the previous tag's `testlock.py verify`). Not blocking for this relock, because no in-repo scheme removes it for W00. Recommended: automate it from W01. Once a `w*-done` tag exists, have the runner run the LOCK line from `git show <latest tag>:scripts/testlock.py` (`| python3 -I -`), so a changed verifier in the working tree no longer vouches for itself.

### N11. NEW, must fix before W01 locks any tests: a new check file can temporarily alter locked files while other checks run
Adding a check file needs no decision. LOCK runs once, first. A pair of new files (`W00.65.sh` and `W00.8.sh`, sorted around `W00.7.sh`) can swap the test for a trivially passing one just before `swift test` and restore it afterwards.

Reproduction: I made `GikhCore.version` empty in `Sources/` (the real test then fails), then committed:
- `scripts/checks/W00.65.sh`: overwrites `Tests/GikhCoreTests/ScaffoldTests.swift` with `#expect(true)`.
- `scripts/checks/W00.8.sh`: `git checkout -q -- Tests`.

Both were added with `testlock.py add` and no decision. Result:
- `scripts/check.sh`: `PASS LOCK`, `PASS W00.7 swift test ... pass`, `PASS W00.8 cleanup`, all other checks green except W00.6. The tree ends clean.
- Afterwards a plain `swift test` fails: `Test versionIsSet() failed`.

Fix options (cheap):
- Have the runner record a hash of `Tests/` and `Sources/` before and after each check, and FAIL a check that changes them.
- Re-run the LOCK verification after all checks as a final LOCK2 line.
- Run each check with `Tests/` read-only.

It is stated nowhere in D-0011. The honest-risk list should add it until fixed: "a new check file is arbitrary code with write access".

### Minor, accepted
- Header `tree clean` can be wrong under `assume-unchanged` (LOCK still catches it).
- Running with `GIKH_CHECKS_DIR` prints PASS lines with no LOCK line. Only `--log` is refused; stdout can be pasted. The reviewer should insist on the log file and a `LOCK` line.
- Residual (a) and (b) are stated accurately. I re-saw (a): a self-written `Reviewed by:` passes, and `verify` reads `DECISIONS.md` at HEAD, so a decision added after the commit that cites it is accepted. This stays a human audit item.

## Judgement on the residual risks in D-0011
(a) reviewer sign-off cannot be proven: stated honestly, acceptable. (b) history rewrite before tag: stated honestly, acceptable (a rewrite after tag and push is caught by W00.6; I saw this last round). (c) self-verifying `check.sh` and `testlock.py`: stated honestly, but it also covers `testlock.py`, not only `check.sh`, and I reproduced it as R1. It needs the trusted-copy step to be a written part of the waypoint procedure. Missing from the list: N11.

SIGN-OFF decision: I approve relocking D-0011 at 2a15e24. Every N1 to N6 and N9 reproduction is now rejected except the stated residual R1. N11 and the trusted-copy automation (R1) are required follow-ups before W01 locks real tests.
