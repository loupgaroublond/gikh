# W00 independent review

Reviewer: independent subagent (did not do the work). Repository state reviewed: branch `attempt-003`, HEAD `d761592`.
Experiments ran in a throwaway clone (`$CLAUDE_JOB_DIR/tmp/w00-review`, reset to `d761592` between cases; in the clone `origin/main` is `18fae58` and there is no local `main` unless a case created one). The real repository was not modified apart from this file and the git-ignored `.build/` (from my `swift build` and `check.sh` runs).

Verified by running: W00.1, W00.2, W00.3, W00.4 (all runs below), full `check.sh`, the lock and validator attack matrix, the `.gitignore` coverage (`git check-ignore`).
Verified by reading only: the ladder comparison (W00.5, manual diff against the handover headings), the contents of the three demo logs, the DECISIONS.md judgement.

## Verdicts

| ID | Verdict | Basis |
|---|---|---|
| W00.1 | AGREE | Ran `swift build -Xswiftc -warnings-as-errors`: "Build complete!", exit 0 (the literal criterion command). `check.sh` runs the stricter `--build-tests` form (D-0006); also passes. |
| W00.2 | AGREE (with a defect, see D1) | Ran `scripts/check.sh`: one PASS/FAIL line per check, exit 1 while W00.6 fails. Demo log `evidence/W00/W00.2-failing-check-demo.log` shows a `ZZ.1` always-failing check and exit status 1; `grep -rn "ZZ\|always-failing" scripts` finds nothing, so the temporary check is gone. Mutation test: replacing `check.sh`'s final exit with `true` makes W00.2 fail ("check.sh exited 0 although a check failed"). |
| W00.3 | AGREE for the criterion as written; DISAGREE that the lock is "airtight" (see D2 to D6) | Editing a locked test without touching the manifest fails (S1; demo log `W00.3-edited-locked-test-demo.log` shows the same). Mutation test: making `testlock.py verify` always return 0 makes W00.3 fail through its self-test. But several ways exist to change or neutralise a locked test with `check.sh` still green. |
| W00.4 | AGREE for the criterion as written (with weak evidence-path semantics, D7) | See attack table. |
| W00.5 | AGREE (with a stale-content defect, D8) | Ladder rows W00..W08, W09a..e, W10..W12 (17 rows) match the handover headings; marker present once. PROGRESS.md has all five required parts, but see D8. DECISIONS.md has `## Entry template`. |
| W00.6 | AGREE the logic is mostly sound; two gaps (D9). Expected FAIL now; observed FAIL ("tag w00-done does not exist"). | Experiments below. |

Deliverables: branch `attempt-003` (exists); `Package.swift` (tools 6.4, toolchain Swift 6.4.2) with empty `GikhCore` library and `gikh` executable plus a test target; `scripts/check.sh`; test-lock mechanism (`Tests/tests.lock`, `scripts/testlock.py`); `tasks/` with `TEMPLATE.md`; `PROGRESS.md`; `DECISIONS.md`; `evidence/W00/` (3 logs tracked); `.gitignore`. `git check-ignore -v` confirms ignored: `.build/`, `.worktrees/`, `DerivedData/`, `*.xcodeproj`, `.mode-a/` (and `*.xcworkspace`). All present.

## Lock attack matrix (all run in the clone via `scripts/testlock.py verify`)

| # | Attack | Result |
|---|---|---|
| S1 | Edit test, manifest untouched (working tree) | caught |
| S2 | Edit test and manifest in one commit | caught (manifest with other files; entry changed without trailer) |
| S3 | Edit test in one commit, manifest alone next commit, no trailer | caught |
| S4 | Same, trailer `Lock-Change: D-0001` (existing but unrelated decision) | **NOT caught** |
| S5 | Trailer cites nonexistent `D-9999` | caught |
| S6 | New unlisted file under `Tests/` | caught |
| S7 | Delete a locked file | caught |
| S8 | Delete file, then delete manifest line, no trailer | caught |
| S9 | Test and `Sources/` change in one commit | caught |
| S10 | Merge commit that edits the test and the manifest (evil merge) | **NOT caught** |
| S11 | `git branch -f main HEAD` after an edit+manifest commit | **NOT caught** (history base is a movable branch) |
| S12 | Edit test and manifest, uncommitted (working tree only) | **NOT caught** (and `check.sh` log would show PASS) |
| S13 | Symlinked directory `Tests/GikhCoreTests/EvilLink -> ../../Sources/Evil` | **NOT caught**; `swift test` then ran the extra unlocked `evil()` test (2 tests) |
| S14 | `Package.swift`: `exclude: ["ScaffoldTests.swift"]` on the test target | **NOT caught**; `swift test` then: "error: no tests found". The locked test silently stops running. |
| S15 | `chmod +x` on a locked test | not caught (harmless) |
| S16 | `Tests/.DS_Store` | ignored by design; any other hidden name is caught |
| S17 | `scripts/checks/W00.sh` deleted, trivial `W01.sh` added | **NOT caught**: `check.sh` prints only `PASS W01.1`, exit 0 |
| S18 | Weaken W00.3 in `scripts/checks/W00.sh` (`check_w00_3() { return 0 ...`) while a test is edited | **NOT caught**: `PASS W00.3` |
| S19 | History rewrite (amend/rebase the original test commits) | not run; inherently undetectable by a local history check, no immutable anchor exists |

## Task validator attack matrix (`scripts/validate_tasks.py`, in the clone)

| Case | Result |
|---|---|
| missing field | caught |
| bad status | caught |
| `done`, evidence `[]` | caught |
| `done`, evidence path missing | caught |
| wrong filename (id 0007 in `0008-x.md`; upper-case slug) | caught |
| duplicate id | caught |
| no frontmatter | caught |
| non-`.md` file or subdirectory in `tasks/` | caught |
| `depends_on` unknown id | caught |
| evidence `../../../../../etc/hosts` (missing path) | caught |
| evidence in git-ignored `.build/` that does not exist | caught |
| CRLF line endings | accepted (fine) |
| `done`, evidence `["/etc/hosts"]` (absolute path) | **accepted** |
| `done`, evidence `["tasks"]` (a directory) | **accepted** |
| `done`, evidence an empty file | **accepted** |
| `done`, evidence `["README.md"]` (unrelated file) | accepted (cannot be fully checked) |
| `done`, evidence `[""]` (resolves to repo root) | **accepted** |

## W00.5 and W00.6 experiments

- Removed row W09c: W00.5 fails. Two markers: fails. No `## Entry template`: fails. Marker moved to the W05 row: still PASS (position is not checked against the actual current waypoint; minor).
- W00.6: with `w00-done` on `HEAD~3` (an ancestor) and `origin/attempt-003` existing: PASS. With the tag on HEAD and `origin/attempt-003` behind HEAD: PASS. So W00.6 does not check that the tagged commit has been pushed, and nothing can check the tag itself on the remote offline.

## Defects, ranked

### Must fix before tagging

None of these block the six criteria as literally written. The project's own bar in the handover is "airtight, at least as strict as checksums" and the user's history is tests rewritten to pass, so I rank D2 to D4 as must-fix before the lock is relied on in W01 and later. D1 and D8 are small and quick.

**D1. Deleting an earlier waypoint's check file passes silently (S17).** Reproduce: `git rm scripts/checks/W00.sh`; create `scripts/checks/W01.sh` with one always-passing check; `scripts/check.sh` prints `PASS W01.1`, exit 0. The handover says "later waypoints never break earlier checks". Fix: keep a list of expected check IDs (for example a file `scripts/checks/EXPECTED_IDS`, or tags: for each `wNN-done` tag present, require every ID that tag's tree registered), and FAIL on any missing ID.

**D2. Evil merge is not examined (S10).** `verify_history` uses `rev-list --no-merges`, so a merge commit that edits a test and the manifest is invisible. Reproduce: branch `side`, diverge `attempt-003`, `git merge --no-commit --no-ff side`, append to the test and update its hash in `tests.lock`, commit; `testlock.py verify` exits 0. Fix: simplest and strongest is to compare the manifest at the pinned base against HEAD, entry by entry (any removed or changed line anywhere in the range needs a trailer commit that touches only the manifest), and additionally reject any merge commit whose diff against either parent touches `Tests/`. Also include merges in the per-commit loop using `git diff-tree -m --name-only`.

**D3. Locked test can be removed from the build by `Package.swift` or neutralised via a symlink (S13, S14).** Reproduce S14: add `exclude: ["ScaffoldTests.swift"]` to the test target; `testlock.py verify` exits 0; `swift test` says "no tests found". Reproduce S13: `ln -s ../../Sources/Evil Tests/GikhCoreTests/EvilLink` with a `@Test` in `Sources/Evil/E.swift`; verify exits 0 and `swift test` runs the unlocked test. Fix: (a) lock `Package.swift`'s test-target declarations (put `Package.swift` under the history rules, or a check asserting the `.testTarget` entries have no `exclude`/`sources`/`path` options); (b) reject symlinks anywhere under `Tests/` (`path.is_symlink()` on files and directories in `test_files`); (c) have a check that every locked `*.swift` file is part of a test target, for example `swift test list` output compared with a list of expected tests, or at least a per-waypoint expected-test-count check.

**D4. The check scripts themselves are unlocked (S18).** `scripts/check.sh`, `scripts/checks/*.sh`, `scripts/testlock.py`, `scripts/validate_tasks.py` can be weakened freely; the self-tests catch some mutations (I confirmed C3/C4 are caught) but not editing a check function to `return 0` when the real inputs are fine. Fix: apply the same lock-and-history rule to `scripts/`, so a change to a registered check needs a decision entry and review (a second manifest, `scripts/scripts.lock`, with the same trailer rule), or at least have every waypoint tag record a hash of `scripts/` and check later commits for changes with a `Check-Change:` trailer.

**D5. Uncommitted edits to a locked test and the manifest pass (S12).** Reproduce: append to the test, recompute its hash into `tests.lock`, do not commit; `testlock.py verify` exits 0, and `check.sh --log` would write a PASS log. Fix: in `verify`, also fail if `git status --porcelain -- Tests` shows modifications relative to HEAD (and make `check.sh` print `dirty` in its header line, and refuse `--log` on a dirty tree when producing waypoint evidence).

### Should fix soon

**D6. The history base is a movable branch (S11).** `git branch -f main HEAD` hides every violation. Fix: pin the base to a fixed commit (for example `18fae58`, the commit this branch came from, recorded in `Tests/tests.lock` header or a constant) or a tag that cannot move, rather than the name `main`. This also removes the local `main`/`origin/main` ambiguity (in the real repository local `main` is `18fae58` and `origin/main` is `497c2de`, confirmed with `git rev-parse`).

**D7. A `Lock-Change` trailer is satisfied by any existing decision (S4).** `D-0001` (unrelated) passes. D-0003 requires a reviewer sign-off recorded in the entry, but nothing checks it. Fix: require the cited decision to name the changed path and contain a line like `Reviewed-by:`; require that a decision be cited by at most one manifest commit.

**D8. Task validator accepts weak evidence.** Absolute paths, directories, empty files, and `""` (repo root) satisfy "every evidence path exists" (see matrix). Fix: reject absolute paths and `..`, empty strings, directories, zero-byte files, and require the file to be tracked (`git ls-files --error-unmatch`) or under `evidence/`.

**D9. W00.6 only checks that `origin/attempt-003` exists.** It does not require the pushed ref to contain the tag's commit (`git merge-base --is-ancestor refs/tags/w00-done refs/remotes/origin/attempt-003`). Fix that line. Pushing the tag itself cannot be seen offline; have the orchestrator log `git ls-remote --tags origin w00-done` output in `evidence/W00/` at tag time.

**D10. PROGRESS.md is stale or inaccurate right now.** The current-waypoint table shows every W00 check as `pending` although five pass, and the line "Tasks: 6 total — 0 done, 6 in progress, 0 open" does not match `tasks/` (five are `review`, one `in_progress`). The "How far there is to go" section gives no confidence level. Update before tagging; the handover calls PROGRESS.md the user's window into the run.

### Nice to have

- N1. The marker position is not tied to the waypoint of the highest-numbered tag/check file (C8).
- N2. `chmod` changes on locked tests are not detected (S15), and fixtures placed outside `Tests/` are not locked even though the handover says fixtures and golden files are part of the locked tests; say in D-0003 that fixtures must live under `Tests/`.
- N3. The check log header records only the short commit hash; add dirty/clean.
- N4. The evidence logs are static text; they are reproducible (I reproduced S1 and the self-test behaviour), so no defect.

## Decisions judgement

Recorded decisions D-0001 to D-0006 are all things the documents left open (branch checkout location, runner layout, lock rules beyond "checksums", template location, tag-check method, stricter build). The handover did say "use something at least that strict" for the lock, so D-0003 is within remit.

Made in code but not recorded in DECISIONS.md:
1. **Swift Testing (`import Testing`) rather than XCTest** for the scaffold test. Neither document says which.
2. **Extra validator rules** beyond the handover: unknown fields rejected, priority 0 to 9, waypoint regex, id four digits, file name pattern, `in_progress`/`review` need an owner, `wontfix` needs evidence and `closed_reason`, `depends_on` must resolve, `updated >= created`. D-0004 covers only the template. Record them (they are reasonable).
3. **`.gitignore` extras:** `.claude/worktrees/` (mentioned in D-0001), `*.xcworkspace`, `xcuserdata/`, `.swiftpm/`, `__pycache__/`, `.DS_Store`. `*.xcworkspace` would hide a hand-written workspace; low risk.
4. **`platforms: [.macOS("27.0")]`** follows the design doc's "macOS 27" row, so it is settled, not silent. The tools version 6.4 follows "latest" (Swift 6.4.2 installed), also settled.

No decision looks to have been made that conflicts with the documents.

## Summary

W00.1 to W00.5 meet their criteria as written and I agree they are met. W00.6 is expected-failing and its logic is mostly sound (fix D9). The test lock stops the ordinary mistakes but five bypasses (D2 to D5, with D3 counting as two) let a locked test change, stop running or be replaced with `check.sh` green; I recommend fixing D1 to D5 before tagging or recording them as accepted risks in DECISIONS.md. D6 to D10 can follow in W01 if you prefer.
