# Review 8: reworked D-0028 (`scripts/testlock.py`)

Reviewer: independent reviewer (claude-opus-5-5), the same one who wrote review 7. I did none of the work.
Date: 2026-11-28.

## Content reviewed

The uncommitted `scripts/testlock.py` in `/Users/yankee/Documents/Projects/gikh/.worktrees/lockchg`, on top of
HEAD `0b1d36e` (D-0029 landed):

- `scripts/testlock.py` SHA-256 **`c90a498af202feb2bb503a49b430848499437bfee76ffa709c2ce0de07c7615b`** (matches the expected hash).
  It is the only modified file in the workspace.
- The draft D-0028 entry and sequence in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/lockchg-report-2.md`.

Scratch copy: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/lockchg-review8/repo` (a `git clone` of the main repository at
`0b1d36e`, tags fetched, the new `testlock.py` copied in). The workspace and main repository were not modified.

## (4) Diff against the content reviewed in review 7 (`4d2d410b…`)

`diff` of the two versions shows exactly these changes and nothing else:
1. `BUILD_PARTS` is now `{".build", ".swiftpm"}` (`DerivedData`, `xcuserdata` dropped), and `build_output()` matches only
   `parts[2]` (`len(parts) >= 3 and parts[0] == "Spikes" and (parts[2] in BUILD_PARTS or parts[2].endswith(BUILD_SUFFIXES))`), the
   fix proposed in review 7 B1, word for word. The docstring and comment were updated to match.
2. `verify_committed` adds the grafts check: the path from `git rev-parse --git-path info/grafts` (made absolute against
   the root) fails if it `exists()` or `is_symlink()`. The docstring's rule 4 was updated to match.
3. The history diff gains `--no-renames`.

## (1) B1: closed

- Re-ran the review-7 reproducer: `Spikes/names/Sources/פרוב/DerivedData/Extra.swift` → `check.sh --only W00.3` shows
  `FAIL LOCK … file is not locked: Spikes/names/Sources/פרוב/DerivedData/Extra.swift`.
- Files under `Sources/פרוב/{DerivedData,xcuserdata,X.xcodeproj,.build}/` are all reported `file is not locked`.
- Depth 1 (`Spikes/.build/z`, `Spikes/Top.xcodeproj`) is scanned and reported. A real `.BUILD` directory is scanned and
  reported (it is not an exact match, so this is stricter).
- Still excluded, as intended: `Spikes/names/.build/…`, `Spikes/names/.swiftpm/configuration/mirrors.json`,
  `Spikes/xcode-hello/XcodeHello.xcodeproj/…`, `Spikes/names/W.xcworkspace/…`, and a symlink `Spikes/plugin-hello/.build → /tmp`
  (`182 verified`). HEAD tracking any of these still fails rule 4 (review 7, unchanged code).
- Nothing in the locked fixtures points a build at an excluded top-level name. `Spikes/names/Package.swift` uses default
  `Sources/<target>` paths. `plugin-*` use `sources: ["main.gikh"]`. The `xcode-*/project.yml` files use `sources: path: Sources`.
  All of these files are locked, so redirecting a build into `.build/` would need a locked edit.

**What the excluded top-level names can still feed into a check (N2).** This is real, and one claim in the draft is wrong:

- `Spikes/<fixture>/.swiftpm/configuration/mirrors.json` is read by SwiftPM (dependency redirection for the `plugin-*`
  fixtures).
- Stale `.build/` products: W01.1 and W01.3 do not clear `.build`.
- **Stray files inside `<Name>.xcodeproj/` survive regeneration.** I tested this with xcodegen on a copy of `xcode-hello`. After
  `xcodegen generate`, a line appended to `project.pbxproj` was gone (the file is rewritten). But
  `XcodeHello.xcodeproj/xcuserdata/u.xcuserdatad/xcschemes/Evil.xcscheme` and
  `XcodeHello.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/configuration/mirrors.json` were both still there. So the
  draft's "`build.sh` regenerates the `.xcodeproj` each time" is true only of `project.pbxproj`. Xcode may read the
  leftover workspace SwiftPM configuration and user schemes. I did not run xcodebuild to confirm that (it is GUI-adjacent
  and needs the network).

Is the residual acceptable? **Yes, as an accepted residual, provided the text is accurate.** These are build-system
inputs of the same class as those that were never under the lock:

- the repository root's `.build/` (including the `.build/checkouts/` sources of swift-syntax and Yams);
- the root's `.swiftpm/`;
- the user-level `~/.swiftpm/configuration/mirrors.json`, which SwiftPM also honours.

Locking the per-fixture copies would not close that class. None of them can be committed (rule 4). None of them can weaken a
locked fixture, an expected output or a check script: they can only change what a build produces. A check then judges that
output against locked expectations, the same position as tampering with the root build cache.

## (2) S1 grafts: closed

Probed in the scratch copy. Every case below fails with `a grafts file exists (…): grafted parents can hide history`:

- a grafts file holding HEAD;
- an empty grafts file;
- a symlinked grafts file;
- a dangling symlink;
- `GIT_GRAFT_FILE=<elsewhere>` (`--git-path` follows it);
- running from a linked `git worktree`, with the grafts file in the common dir (`--git-path` resolves to `<common>/info/grafts`;
  in the lockchg jj workspace it prints `/Users/yankee/Documents/Projects/gikh/.git/info/grafts`).

With no `info/` directory at all, it verifies. The check is in `verify_committed`, so `--tree-only` and W00.3 are unaffected.
The shallow check is unchanged from review 7 (fails closed on any output other than `false`).

## (3) `--no-renames`: loosens nothing

- Without rename detection, a rename appears as its deletion plus its addition. The list of names is therefore a superset of
  the old one, and copy detection was never on.
- Rule 5 (`MANIFEST in files and len(files) > 1`) and rule 7 (`in_tests and outside`) are monotone in that list, so they can
  only report more.
- Rule 6 and rule 8 do not use the list.
- On the review-7 N1 case (`git mv` of a locked test into `Sources/` plus a `Sources/` edit), the old version reports only
  `locked file missing`. The new one also reports `changes test files together with non-test files`.
- No historical commit since the base newly fails: the full history verifies (below).

## (5) Draft D-0028 text against the code

Items 1–5 match the code:

- the root list;
- the exclusion, anchored at `Spikes/<fixture>/X` with X = `.build`, `.swiftpm`, `*.xcodeproj`, `*.xcworkspace`;
- rule 4 tracking;
- the `--is-shallow-repository` and `--git-path info/grafts` checks;
- `-z` for `ls-tree`/`diff` and `--no-renames`;
- rules 7 and 9 limited to `Tests/`.

The pinned-verifier paragraph and residuals N3/N4 are accurate. One correction is needed in the N2 residual (should-fix, text
only):

> replace "and `xcode-*/.build/DerivedData` (`build.sh` regenerates the `.xcodeproj` each time)" with "`xcode-*/.build/DerivedData`,
> and files inside the generated `.xcodeproj` other than `project.pbxproj` (`build.sh` runs xcodegen, which rewrites
> `project.pbxproj` but leaves for example `xcuserdata/` and `project.xcworkspace/xcshareddata/swiftpm/configuration/` in place)"

This sign-off covers the entry with that wording.

## (6) Sequence

Replayed with plain git in the scratch copy:

1. The D-0028 entry inserted before `## D-0029` (with `Reviewed by:` filled for the simulation) → commit `DECISIONS.md` alone.
2. Commit `scripts/testlock.py` alone.
3. `git ls-tree -r -z --name-only HEAD -- Spikes | xargs -0 python3 -I scripts/testlock.py add` → 182 entries, then
   `relock D-0028 scripts/testlock.py` → 182 entries. Commit `Tests/tests.lock` alone with `Lock-Change: D-0028`.

Results:

- New verifier: `lock: 182 locked file(s) verified`, exit 0.
- Pinned `w03-done` verifier (`git show w03-done:scripts/testlock.py`, `--root .`): `lock: 182 locked file(s) verified`, exit 0.
- `NO_COLOR=1 bash scripts/check.sh --only W00.3`: PASS LOCK, PASS LOCK-PINNED, PASS W00.3, PASS LOCK-AFTER (4 passed, 0 failed).

## Findings

- **Blocking:** none.
- **Should-fix:** the N2 residual wording in D-0028, as above. The text is not yet committed, so correct it when pasting.
  Optionally, a later task could clear `.build` in W01.1/W01.3 and delete the `.xcodeproj` before xcodegen in `build.sh`.
  Both now need a lock change, because those files become locked.
- **Note:** environment variables (`GIT_SHALLOW_FILE`, `GIT_DIR`, `GIT_COMMON_DIR`, …) can still steer git under the
  verifier. Whoever controls the environment of `check.sh` controls the check anyway; this is outside the lock's threat model.

## Sign-off

D-0028 is signed off for `scripts/testlock.py` with SHA-256 `c90a498af202feb2bb503a49b430848499437bfee76ffa709c2ce0de07c7615b`
and the draft entry in `lockchg-report-2.md`, with the N2 wording corrected as stated above.

VERDICT: SIGN-OFF — D-0028
