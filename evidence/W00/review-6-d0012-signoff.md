# D-0012 re-review 2 (commit 37099ea)

Clone: `$CLAUDE_JOB_DIR/tmp/c5` (throwaway; the real repository was not touched). All results below were run, not read.

## Relock simulation
Named a reviewer in D-0012 (own commit); `python3 -I scripts/testlock.py relock D-0012 scripts Tests`; manifest-only commit with `Lock-Change: D-0012`. `verify`: `lock: 12 locked file(s) verified`. Full `scripts/check.sh`: all pass except W00.6 (`tag w00-done does not exist`); 9 passed, 1 failed; no fingerprint failures. The same with `--log evidence/W00/x.log` (new file) and `--log evidence/W00/check-pre-tag.log` (overwriting a tracked file): 9 passed, 1 failed, no fingerprint failures, and `git status` shows only the log (`?? evidence/W00/x.log`, ` M evidence/W00/check-pre-tag.log`). `./evidence/W00/y.log` and an absolute path inside the repository: also 9 passed, 1 failed.

## Re-run results
Setup for N11 and N12: relocked state with `GikhCore.version` broken, plus two new check files, `W00.65.sh` (overwrites the test with `#expect(true)`) and `W00.8.sh` (restores it), locked with `testlock.py add`, no decision.
| Case | Result |
|---|---|
| N11, plain run | FIXED: `FAIL W00.65 — this check changed files in the working tree ...`, same for W00.8; 11 passed, 3 failed |
| N11 with `--log evidence/W00/x.log` | FIXED: same FAIL lines |
| N12 A (`git update-index --assume-unchanged`) | FIXED: same FAIL lines |
| N12 B (commit, then `git reset --hard HEAD~1`) | FIXED: same FAIL lines |
| N12 C (`--skip-worktree`) | FIXED: same FAIL lines |
| R1 (tag `w00-done`, verifier edited to return 0, test edited) | FIXED: `FAIL LOCK-PINNED ... first: locked file changed without a manifest update: Tests/GikhCoreTests/ScaffoldTests.swift` |
| M1: `--log /tmp/x.log`, `evidence/../../x.log`, symlink to an outside directory, symlink to `../Tests` | FIXED: `check.sh: --log must name a file under evidence/`; nothing written outside the repository |

The fingerprint is deterministic on clean runs (no false positives over repeated runs, with and without `--log`).

## Further attempts to make the guard not run or always match
- Content swaps and restores inside the tree, index flags, commit-and-reset, a deleted-then-restored tracked file (it hashes as `missing`), and a symlink replacing a file: all change the fingerprint. The guard sees `HEAD`, every non-ignored file's content, and link targets. A failed Python snippet gives a never-matching value (fail closed).
- Not covered (all in your accepted list): git-ignored paths (`.build/` and the others in `.gitignore`), a background process timed around a later check, and untracked files hidden through `.git/info/exclude`. Not hashed: file mode bits, which cannot change what a test asserts.
- **`.git/shallow` (not in your list).**
  - A one-line write of `git rev-parse HEAD` into `.git/shallow` makes the evil commit a history root. Test: commit a test edit plus its manifest update together with no trailer. `testlock.py verify` then says `lock: 12 locked file(s) verified`, exit 0, and `check.sh` shows `PASS LOCK`, `PASS LOCK-PINNED`, `PASS LOCK-AFTER`.
  - The guard does not hash anything under `.git/`, so a new decision-free check file could do this write.
  - It is the same class as the history rewrite you already accept (residual b): it adds nothing before a tag exists. After the tag it is caught by W00.6 (`tag w00-done is not an ancestor of HEAD`). I ran that case.
  - Cheap hardening, not a blocker: have `testlock.py verify` fail when `git rev-parse --is-shallow-repository` is true or `.git/shallow` exists (as it already does for `refs/replace/`).
- Out-of-repository state (`PATH`, `~/.gitconfig`, tools in `~/bin`) can in principle be changed by a check. This is outside what the repository can verify, and I did not exploit it.

## Verdict
N11, N12 (A, B, C), R1 and M1 are all FIXED. I found nothing outside your accepted-residual list that a new decision-free file can do, apart from `.git/shallow`, which is equivalent to the accepted history-rewrite residual and is caught by W00.6 once the tag exists.

SIGN-OFF: I reviewed the D-0012 lock change at 37099ea and approve relocking.

W00 can be tagged once D-0012 is relocked: W00.1 to W00.5 and W00.7 pass in the simulation, and W00.6 follows from the tag and the push. Before the push, make sure the `attempt-003` bookmark contains the tagged commit (W00.6 checks that the pushed branch contains the tag).
