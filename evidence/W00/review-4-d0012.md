# D-0012 review (commit 6b00580)

Clone: `$CLAUDE_JOB_DIR/tmp/c3` (throwaway; the real repository was not touched).

## Relock simulation (ran)
Set `Reviewed by:` to a name, committed. `python3 -I scripts/testlock.py relock D-0012 scripts Tests`, then committed `Tests/tests.lock` alone with the trailer `Lock-Change: D-0012`. `testlock.py verify` gives `lock: 12 locked file(s) verified`. Full `scripts/check.sh`: LOCK, LOCK-PINNED (nothing to pin to yet), W00.1, W00.2, W00.3, W00.4, W00.5, W00.7 and LOCK-AFTER pass; only W00.6 fails (`tag w00-done does not exist`). 9 passed, 1 failed.

## N11 (a check altering the tree for the duration of another check)
From the relocked state I broke `GikhCore.version` (empty) and added `W00.65.sh` (overwrites the test with `#expect(true)`) and `W00.8.sh` (`git checkout -q -- Tests`), locked with `testlock.py add`, no decision.
- `scripts/check.sh` with no `--log`: FIXED.
  ```
  PASS W00.65 prep
  FAIL W00.65 — this check changed files in the working tree; checks must leave the tree as they found it
  PASS W00.7 swift test runs exactly the expected number of tests and they pass
  PASS W00.8 cleanup
  FAIL W00.8 — this check changed files in the working tree; ...
  # 11 passed, 3 failed
  ```
  A minor presentation point: the same ID prints both a PASS and a FAIL line, and counts twice.
- **`scripts/check.sh --log /tmp/jobx.log` (a path outside the repository): NOT FIXED.**
  ```
  PASS W00.65 prep
  PASS W00.8 cleanup
  # 11 passed, 1 failed        (the one failure is W00.6, tag absent)
  ```
  The fingerprint guard is silently off, and the log was written. Cause: `fingerprint()` passes `:(exclude)$LOG_FILE` to `git status` and `git diff`. A path outside the repository makes git error ("outside repository"). The errors go to `/dev/null`, so both fingerprints are the hash of empty input and always equal. A log written outside `evidence/` can then be copied in by hand. The exclude is also a glob pathspec rather than a literal one, which is the same weakness in theory (not run).

## R1 (verifier edited to approve itself)
With a local tag `w00-done` at the relocked commit, one commit that makes `verify()` return 0 and edits the test: FIXED.
```
PASS LOCK Tests/ and scripts/ match Tests/tests.lock
FAIL LOCK-PINNED the same, judged by the newest waypoint tag's verifier — lock: 3 problem(s); first: locked file changed without a manifest update: Tests/GikhCoreTests/ScaffoldTests.swift
```

## `--log` on a clean tree
- New file `evidence/W00/x.log`: no guard trip. 9 passed, 1 failed (W00.6 only).
- Overwriting tracked `evidence/W00/check-pre-tag.log`: no guard trip. Same result. `git status` then shows ` M evidence/W00/check-pre-tag.log`, as intended.
- `./evidence/W00/y.log` and an absolute path inside the repository: no guard trip.
- Re-running with an untracked log already present is refused as dirty, as designed.

## Other attacks tried
- **Check.sh rewritten (run).** Remove the three `run_check LOCK*` lines, neuter `verify()` for non-tree-only mode, edit the test, commit. Result: W00.1 to W00.5 and W00.7 PASS, with no LOCK lines at all. The only failure in my clone is W00.6 (artefact of my clone's remote). This is D-0011 residual (c), which D-0012 does not claim to remove. The reviewer procedure does catch it: `git checkout w00-done -- scripts` in a copy of that tree, then `scripts/check.sh` gives `FAIL LOCK ... first: locked file changed without a manifest update: Tests/GikhCoreTests/ScaffoldTests.swift` (also LOCK-PINNED and LOCK-AFTER). That procedure should be written down as a required reviewer step and kept in the handover.
- **Tags (run).** With the verifier-neutering commit in place:
  - `git tag -d w00-done` gives `PASS LOCK-PINNED` (message "no waypoint tag yet").
  - A new local tag `wzz-done` on the evil commit gives `PASS LOCK-PINNED` (the newest tag by name is the attacker's copy).
  D-0012 states deleting and moving tags. The fake newer tag is the same class but is not mentioned. Fix: a locked `scripts/tags.lock` listing each waypoint tag and its commit (written at the start of the next waypoint). LOCK-PINNED then fails if a listed tag is missing or has moved, and ignores unlisted tags.
- **Not run, by reading:** the fingerprint does not cover git-ignored paths (`.build/`, `.swiftpm`, `DerivedData`), nor the content of untracked files. A check could leave planted ignored state for a later check. A background process timed around W00.7 is stated residual in D-0012.

## New must-fix
**M1. `--log` with a path outside the repository (or a glob) turns the fingerprint guard off, so N11 is reproducible.** Fix, all small and all in `check.sh`:
1. Reject any `--log` target that does not resolve inside `$ROOT/evidence/`.
2. Make `fingerprint()` fail closed: if either git command exits non-zero, FAIL the run.
3. Use `:(exclude,literal)` or `--literal-pathspecs`.

## Should fix, not blocking
- Print one line per check (merge the "changed files" failure into that check's line).
- `scripts/tags.lock` anchor described above.
- Record the "tag's own `scripts/` run against the tree" step as mandatory at every waypoint.

## Verdict
N11: FIXED for a normal run, NOT FIXED when `--log` points outside `evidence/`. R1: FIXED.

NO SIGN-OFF: M1. The N11 reproduction still passes with `check.sh --log /tmp/x.log`, so relocking `check.sh` now would lock in a guard that can be switched off with an argument. Fix M1, and I will re-check the lock change quickly. Everything else in D-0012 works as described.

W00 tagging: I agree W00.1 to W00.5 and W00.7 are met (all pass in the simulation), and W00.6 follows from the tag. I do not agree to tag until M1 is fixed and relocked, because the point of this change was to stop a green run from a tampered tree.
