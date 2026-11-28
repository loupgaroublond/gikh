# W00 re-review report

Reviewed commit: `74691b9` ("W00: lock scripts/"), git HEAD of the main checkout. The `attempt-003` bookmark is still at `c0258a0`, two commits behind, so `git checkout attempt-003` gives the pre-hardening state. The bookmark must be moved to `74691b9` or later and pushed before tagging (W00.6). The repository was not touched. All experiments ran in `$CLAUDE_JOB_DIR/tmp/c`.

## 1. Untouched `scripts/check.sh`
```
PASS W00.7 / W00.1 / W00.2 / W00.3 / W00.4 / W00.5
FAIL W00.6 ... tag w00-done does not exist
# 6 passed, 1 failed
```
As expected. Ran.

## 2. First review's defects D1 to D9
| # | Result | Evidence (all run) |
|---|---|---|
| D1 | NOT FIXED without the tag, FIXED with it | Committed `git rm W00.sh W00.ids` plus a trivial `W01.sh`: `check.sh` printed `PASS W01.1`, exit 0 (W00.3 gone, tree clean). With local tag `w00-done` on `74691b9`: `FAIL W00.1 — this required check is no longer registered` for each of W00.1..W00.7. But `git tag -d w00-done`, or `git tag -f` to a later commit, makes it green again (`PASS W01.1`, exit 0). |
| D2 | FIXED | Evil merge: `merge 8216186d1 has a manifest entry from neither parent: Tests/GikhCoreTests/ScaffoldTests.swift`, exit 1. |
| D3 exclude | FIXED | `test source is not compiled by any test target: Tests/GikhCoreTests/ScaffoldTests.swift` |
| D3 symlink | FIXED | `symlink under a locked directory: Tests/GikhCoreTests/EvilLink` |
| D4 | NOT FIXED | `scripts/` is hash-locked, but see N1 and N2. |
| D5 | FIXED with a gap | `uncommitted change to a locked path: ...ScaffoldTests.swift`; `--log` refused with exit 2. `git update-index --assume-unchanged` on the test and manifest, both edited, gives `lock: 7 locked file(s) verified` (N6). |
| D6 | FIXED | After `git branch -f main HEAD`, the edit and unrelated-trailer commits were still caught; BASE is a constant hash. |
| D7 | FIXED | Trailer `Lock-Change: D-0001`: `cites D-0001, which has no 'Reviewed by:' sign-off` and `...which D-0001 does not name`. |
| D8 validator | FIXED with one residual | Tried `/etc/hosts`, `tasks`, `""`, empty file, `../x`, `evidence/../other/f`, `evidence/sub`, `evidence`, symlinked file: all rejected. A symlinked directory is still accepted (N9). |
| D9 | FIXED | Tag at old `74691b9` with HEAD rewritten: `tag w00-done is not an ancestor of HEAD`. Tag at HEAD, `origin/attempt-003` behind: `the pushed attempt-003 does not contain w00-done`. |

## 3. New findings

### Must fix

**N1. The lock on `scripts/` is enforced only by a check that lives in `scripts/`.**
- Weakening `check_w00_3` to `{ return 0 ...` and committing it gives `PASS W00.3` in a full `check.sh` (6 passed, 1 failed: W00.6 only). Run directly, `testlock.py verify` does fail (`locked file changed without a manifest update: scripts/checks/W00.sh`), but nothing runs it.
- Likewise one commit that adds `if not tree_only: return 0` to `verify()` and appends `// evil` to the test, with no manifest update, gives `PASS W00.3`. The W00.3 self-test only exercises `--tree-only`.
- Fix: have `check.sh` call `testlock.py verify` directly, outside any sourced function, and run it before sourcing any check file (ideally from a pinned copy).

**N2. Adding a new file to `scripts/` needs no decision, and that is enough to disable the lock.**
- Redefining a check function: `scripts/checks/Z99.sh` containing `check_w00_3() { echo ok; }`. After `testlock.py add` and a commit, a test edit committed with no manifest change gives `PASS W00.3`. Later-sourced files win.
- Shadowing a stdlib module: `scripts/subprocess.py` is picked up by `python3 scripts/testlock.py`, because the script directory is `sys.path[0]`. A 6-line fake whose `run()` returns empty git output and a canned `swift package describe` JSON neuters the history, dirty and compile rules. One commit editing the test and the manifest together, with no trailer, then gave `lock: 8 locked file(s) verified`, exit 0, and `PASS W00.3`. (`scripts/hashlib.py` did not work because hashlib is preloaded; `subprocess` is not.)
- Fix: run Python with `-I`. Allow only an explicit set of file names in `scripts/` (a new file there should need a decision too). Make `check.sh` refuse to redefine an already-defined check function.

### Should fix, cheap

**N3. A new locked test can be hidden in `Fixtures/`.**
A `.swift` file in `Tests/GikhCoreTests/Fixtures/` is compiled normally (SwiftPM compiles subdirectories), so it is not hidden by itself. But adding `exclude: ["Fixtures"]` to the test target afterwards makes `verify` exit 0, `swift test` silently drops it (still `Test run with 1 test`), and W00.7 passes because its count is only a floor. Existing non-Fixtures locked tests are safe, since moving one needs a trailer. Fix: exempt only non-`.swift` files from the compile rule, and make the expected count exact (or compare with a locked `swift test list`).

**N4. `git replace` hides history.**
Replacing the evil commit with a root commit of the same tree gives `verify` exit 0, and `git log` shows a single `root` commit. Same class as the history rewrite (N8); a tag set before the replace still catches it through W00.6. Fix: use `--no-replace-objects` and fail if `refs/replace/` is non-empty.

**N5. `check.sh` evidence can be forged with an environment variable.**
`GIKH_CHECKS_DIR=<dir of fake always-pass checks> scripts/check.sh --log evidence/W00/forged.log` exits 0 and writes a log that looks real, header `tree clean`. `--only` logs also look complete. Fix: refuse `--log` when `GIKH_CHECKS_DIR` or `--only` is set, or print them in the header.

**N6. `git update-index --assume-unchanged`** hides a dirty test and manifest from `git status`, so `verify` passes with an uncommitted edit. Fix: compare `git hash-object` of the working files against the `HEAD` blobs.

### Acceptable residual risk

- **N7. Self-authored review sign-off.** A `D-0011` entry naming the path with a made-up `**Reviewed by:** reviewer-x`, then a test edit, then a relock with the trailer, gives `lock: 7 locked file(s) verified` and `PASS W00.3`. It takes 3 commits plus a trailer and a decision entry, all visible in history. Nothing can check a reviewer is real; this stays a human review item. `verify` reads `DECISIONS.md` at `HEAD`, so a decision can also be added after the commit that cites it (minor).
- **N8. History rewrite before tagging.** I rewrote the test and recomputed the manifest in every commit with `git filter-branch`: `verify` exit 0, `PASS W00.3`. After the tag exists and is pushed, a rewrite is caught by W00.6, unless the tag is moved locally and the remote is force-pushed. Only the user's remote or the `ls-remote` evidence can catch that.
- **N9.** Evidence under a symlinked directory is accepted by the task validator (`evidence/dirlink/f`, where `dirlink` points to `../other`).
- **N10.** Tag and ref spoofing needs a deliberate `git tag -d`, `git tag -f` or `git update-ref`.
- **Not tested:** whether a package target named `Testing` could shadow swift-testing. File-mode changes are knowingly left undetected per D-0010.

## 4. Agree or not
- **W00.1: AGREE.** Ran: PASS.
- **W00.2: AGREE.** Ran: PASS, self-test in the check.
- **W00.3: AGREE for the criterion as written.** An edited locked test fails, and the scenarios D-0010 targets are caught. I do not agree it is airtight, because of N1 and N2.
- **W00.4: AGREE.** Ran: PASS and the case matrix above.
- **W00.5: AGREE.** Ran: PASS. I did not re-run the first review's row-removal mutations.
- **W00.7: AGREE.** Ran: it runs and passes. It is weak against N3.
- **W00.6:** correctly fails now. Before tagging, move `attempt-003` to `74691b9` or later and push it.

Verified by running: everything in sections 1 to 3 except the "not tested" item. Read only: the D-0010 prose, and `.ids` handling for tags other than `w00-done`.

Recommendation: fix N1 and N2 before tagging W00, since the lock on `scripts/` currently gives no real guarantee. N3 to N6 can follow in W01.
