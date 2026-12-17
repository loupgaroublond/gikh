# Decision log

Every decision an agent makes that [`gikh-design_5.md`](gikh-design_5.md) and
[`gikh-handover.md`](gikh-handover.md) don't settle is recorded here. The user reviews this log.
Newest entries are at the bottom. IDs are never reused.

## How entries are classified

Every entry carries four attributes, added on 2026-12-06 and 2026-12-09 at the user's request. The
orchestrator assigned the first three from each entry's title and decision text; an agent that read
every entry in full assigned the fourth. The user has not checked them.

**Addresses** is the one thing the entry is mostly about, from furthest from the product to nearest:

| Value | What it covers |
|---|---|
| `process` | How the build is run: branches, workspaces, how many agents work at once, the order of work, when a waypoint is tagged, when tests are locked |
| `checks` | The checks, the test lock, test tooling and fixtures: what counts as evidence. Every lock change is here |
| `design` | What Gikh is and does where the design document is silent: language rules, file formats, what a command accepts, refuses or prints |
| `code` | How the implementation does it: internal interfaces, where a rule lives, an implementer's readings that no user would notice |
| `examples` | The example apps: their conventions, layout and conversion |

**Kind** says whether the entry outlives the build:

- `output`: it fixes something in what is delivered (the tool, the library, the apps, the documents, or what a test or check accepts as correct). It still matters when the build is finished.
- `execution`: it is only about how the work is carried out. It is moot once the output is complete.
- `mixed`: one entry records both, usually a review's findings together with what waits on them.

A `checks` entry is `output` when it changes what a check or test accepts, and `execution` when it
only concerns the machinery (the lock, the runner, when something is locked).

**Human review** is `false` until the user has reviewed the entry, then `true`.

**In effect** says whether the decision still holds: `yes`; `partly (…)`, naming each part a later
entry replaced, amended or withdrew, and that entry; or `no (…)`. The text that no longer holds is
~~crossed out~~ where it stands and never deleted. Where an entry only accepts a design report's
numbered choices, the choice that was replaced is named in the attribute line, since its text is not
in this file. When a new entry replaces an older one, the older entry is marked in the same change.

The table is written by `python3 -I tools/decisions_table.py`, which counts the entries themselves; run it
after adding an entry or changing an attribute (`--check` only reports whether the table is current).

<!-- decisions-table:begin -->
| Addresses | output | execution | mixed | All |
|---|---|---|---|---|
| process | (0/**0**) | (2/**21**) | (1/**6**) | (3/**27**) |
| checks | (2/**28**) | (4/**22**) | (1/**8**) | (7/**58**) |
| design | (14/**65**) | (0/**0**) | (1/**2**) | (15/**67**) |
| code | (0/**33**) | (0/**0**) | (0/**4**) | (0/**37**) |
| examples | (0/**5**) | (0/**0**) | (0/**0**) | (0/**5**) |
| *All* | *(16/**131**)* | *(6/**43**)* | *(3/**20**)* | *(25/**194**)* |

Each cell is (reviewed by the user / entries). Counted through D-0194 by `tools/decisions_table.py`.
In effect: 152 fully, 33 partly, 9 not.
<!-- decisions-table:end -->

## Entry template

```markdown
## D-NNNN — Short title

- **Addresses:** process | checks | design | code | examples
- **Kind:** output | execution | mixed
- **Human review:** false
- **In effect:** yes | partly (what, replaced by D-NNNN) | no (replaced by D-NNNN)
- **Date:** YYYY-MM-DD
- **Decided by:** agent label (model)
- **Tasks:** tasks/NNNN-slug.md
- **Decision:** what was decided.
- **Alternatives:** what else was considered.
- **Why:** the reasoning.
```

---

## D-0001 — Working branch `attempt-003`, checked out in a worktree

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** partly (the orchestrator's git worktree replaced by D-0007: it works in the main checkout with jj; subagent git worktrees replaced by jj workspaces under `.worktrees/`, D-0024)
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0001-package-skeleton.md
- **Decision:** The working branch is `attempt-003`, off `main` at `18fae58`. ~~The orchestrator's own~~
  ~~checkout of it lives at `.claude/worktrees/attempt-003` (gitignored), not in the user's main~~
  ~~checkout.~~ (superseded by D-0007) Subagent worktrees go under `.worktrees/` as the handover says.
- **Alternatives:** Switch the user's main checkout to `attempt-003`.
- **Why:** The orchestrator runs as a background session and must not disturb the user's working
  copy, which stays on `main`.

## D-0002 — `check.sh` layout and Python for repository scripts

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** partly (checks as shell functions in one file per waypoint replaced by D-0011 item 1: one standalone script per check)
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0002-check-script.md
- **Decision:** `scripts/check.sh` is a runner; ~~each waypoint's checks are shell functions in~~
  ~~`scripts/checks/<waypoint>.sh`, registered with `register <ID> "<name>" <function>`.~~ (replaced by D-0011 item 1) A waypoint's
  check file is added when work on that waypoint starts, so the runner always runs every waypoint
  reached so far. Full output of each check goes to `.build/check-logs/<ID>.log`. Repository
  scripts that need real parsing (TOML, checksums, git history) are Python 3.11+ using only the
  standard library (`tomllib`).
- **Alternatives:** One monolithic `check.sh`; writing the validators in Swift inside the package.
- **Why:** Per-waypoint files keep parallel work from colliding in one file. Swift validators
  would make the checks depend on the package building, so a broken build would hide every other
  result.

## D-0003 — Test lock mechanism

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** partly (rules 3 to 5: "since `main`" amended by D-0010 item 3 to the pinned commit `18fae58`; the lock itself was extended, not replaced, by D-0010, D-0011, D-0012 and D-0028)
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0003-test-lock.md
- **Decision:** Everything under `Tests/` is locked: test sources, fixtures and golden files.
  `Tests/tests.lock` holds a SHA-256 per file. `scripts/testlock.py verify` (check W00.3) fails if:
  1. a locked file is missing or differs from its checksum;
  2. any file under `Tests/` is not in the manifest;
  3. a commit since `main` changes the manifest together with any other file;
  4. a commit since `main` changes or removes an existing manifest entry without a
     `Lock-Change: D-NNNN` trailer naming an entry in this log;
  5. a commit since `main` changes files under `Tests/` together with files outside it.

  New tests are locked with `testlock.py add` (which refuses to change an existing entry).
  Changing a locked test needs `testlock.py relock D-NNNN`, the decision entry explaining the bug
  in the test, and a reviewer subagent's sign-off recorded in that entry.
- **Alternatives:** Checksums only (the handover's minimum); git hooks (not enforced in fresh
  clones or subagent worktrees).
- **Why:** Earlier attempts rewrote tests to pass. Checksums alone let an agent edit a test and
  the manifest in one quiet commit; rules 3–5 make every change to a locked test visible in
  history and tied to a reviewed decision.

## D-0004 — `tasks/TEMPLATE.md` is validated for shape only

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0004-task-validator.md
- **Decision:** The task template lives at `tasks/TEMPLATE.md`. The validator checks that its
  frontmatter has every field with valid values, but it is not counted as a task.
- **Alternatives:** Keep the template outside `tasks/`.
- **Why:** The handover asks for "`tasks/` with a template"; a template counted as an `open` task
  would make W12.2 impossible.

## D-0005 — How W00.6 (and later waypoint tags) are checked

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0006-push-and-tag-w00.md
- **Decision:** W00.6 passes when the tag `w00-done` exists and is an ancestor of `HEAD`, and the
  remote-tracking ref `origin/attempt-003` exists. It uses no network. Because the tag has to exist
  before the check can pass, the order at every waypoint is: every other check passes → reviewer
  agrees → tag and push → run `check.sh` in full → commit that full-pass log as evidence (one
  commit after the tag).
- **Alternatives:** Query the remote with `git ls-remote`; leave W00.6 as a manual step.
- **Why:** Checks must be runnable offline and in a fresh clone (W12.1), and every criterion has to
  be a named check.

## D-0006 — W00.1 also builds the test targets

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0001-package-skeleton.md
- **Decision:** W00.1 runs `swift build --build-tests -Xswiftc -warnings-as-errors`.
- **Alternatives:** Build only the products, as the criterion literally says.
- **Why:** The design doc requires zero warnings in tests too; this is strictly stronger.

## D-0007 — jj-native workflow in the main checkout (supersedes D-0001's worktree)

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** the user, in session; recorded by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0001-package-skeleton.md
- **Decision:** The repository is a colocated jj repository. The orchestrator works directly in
  the main checkout, on top of the `attempt-003` bookmark, with jj commands (`jj commit`,
  `jj bookmark set`, `jj git push`). The git worktree from D-0001 was removed after its commits
  were confirmed in jj. `.claude/settings.json` sets `worktree.bgIsolation: "none"` so a
  background session may edit this checkout. Where the handover says "git worktrees under
  `.worktrees/`" for parallel subagents, jj workspaces are the likely replacement; the user left
  that open ("tbd") and it will be decided when the first parallel coding task needs it.
- **Alternatives:** Keep a git worktree (rejected by the user); a jj workspace for the
  orchestrator (rejected by the user: "you can just work here because you're the only one").
- **Why:** The user's instruction. Git's `HEAD` in a colocated checkout is the parent of jj's
  working-copy change, so the git-based checks keep working unchanged.

## D-0008 — Swift Testing for tests

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0001-package-skeleton.md
- **Decision:** Tests use Swift Testing (`import Testing`, `@Test`, `#expect`), not XCTest.
- **Alternatives:** XCTest.
- **Why:** It is the current framework for the latest toolchain the design doc requires, and its
  parameterized tests suit fixture-driven checks. Found unrecorded by the W00 reviewer.

## D-0009 — Task validator rules beyond the handover's minimum

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0004-task-validator.md
- **Decision:** Besides the handover's rules, `scripts/validate_tasks.py` rejects: unknown
  fields; a priority outside 0–9; a waypoint that is not W00–W08, W09a–W09e or W10–W12; an id that
  is not four digits; a file name that is not `<id>-<slug>.md`; duplicate ids; `depends_on` naming
  a missing task; `updated` before `created`; `in_progress` or `review` with no owner; `wontfix`
  with no evidence or no `closed_reason`; evidence that is not a non-empty regular file under
  `evidence/`.
- **Alternatives:** Only the three rules in W00.4.
- **Why:** Each rule closes a way for a task file to claim more than it shows. The evidence rule
  came from the W00 review (an empty file, a directory or `/etc/hosts` used to count).

## D-0010 — Lock and check runner hardened after the W00 review

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** partly (point 7's "directories named `Fixtures`" replaced by D-0011 item 6; point 8's count file and "at least" replaced by D-0011 item 5; point 9 dropped by D-0011 item 4)
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w00 (claude-sonnet) findings
- **Tasks:** tasks/0007-harden-lock-after-review.md
- **Decision:** The independent W00 review (`evidence/W00/review.md`) agreed on W00.1–W00.5 but
  found ways to change or neutralise a locked test with `check.sh` still green. Changes, which
  extend D-0003:
  1. **`scripts/` is locked too**, in the same manifest. A change to a check, the runner, the
     lock verifier or the task validator needs a reviewed decision, like a change to a test.
     Adding a new script (a new waypoint's checks) needs no decision.
  2. **Merge commits are examined.** Every locked file and manifest entry in a merge must match
     one of its parents, and no parent's manifest entry may be dropped.
  3. **The history base is a pinned commit** (`18fae58`), not the branch name `main`.
  4. **A `Lock-Change:` trailer must cite a decision that names every changed path and has a
     `Reviewed by:` line**, and a decision can back only one lock change.
  5. **Uncommitted changes to locked paths fail verification**, and `check.sh --log` refuses to
     write an evidence log from a tree with uncommitted changes (`--allow-dirty` exists for the
     logged failure demonstrations; the log header then says `tree DIRTY`).
  6. **Symlinks under `Tests/` or `scripts/` are rejected.**
  7. **Every `.swift` file under `Tests/` must be compiled by a test target** (checked against
     `swift package describe`), so `exclude:` in `Package.swift` cannot switch a test off.
     ~~Fixtures and golden files, including `.swift` ones, live in directories named `Fixtures`~~
     ~~under `Tests/`, where they are locked but not compiled.~~ (replaced by D-0011 item 6)
  8. **New check W00.7** runs `swift test` and ~~requires at least the number of tests in~~
     ~~`scripts/checks/expected-test-count` (locked; raised whenever tests are locked).~~ (replaced by D-0011 item 5)
  9. ~~**Required check IDs.** Each waypoint lists its IDs in `scripts/checks/<waypoint>.ids`.~~
     ~~`check.sh` fails if an ID listed now, or at any `w*-done` tag, is no longer registered.~~ (dropped by D-0011 item 4)
  10. **W00.6** also requires the pushed branch to contain the tag's commit; the output of
      `git ls-remote --tags origin` is saved as evidence when a waypoint is tagged.
- **Alternatives:** Tag W00 as reviewed and record the gaps as accepted risks.
- **Why:** The handover requires the lock to be airtight, and rewritten tests sank the earlier
  attempts. Not fixed: file-mode changes on locked files are not detected (a mode change cannot
  alter what a test asserts), and the progress marker is not cross-checked against tags.

## D-0011 — Lock change: checks become standalone scripts; second-review fixes

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w00b (claude-sonnet) findings
- **Tasks:** tasks/0007-harden-lock-after-review.md
- **Reviewed by:** reviewer-w00b (claude-sonnet), at commit `2a15e24`; report and sign-off in
  `evidence/W00/review-3-d0011.md`
- **Locked paths changed:** `scripts/check.sh`, `scripts/testlock.py`,
  `scripts/validate_tasks.py`; removed: `scripts/checks/W00.sh`, `scripts/checks/W00.ids`,
  `scripts/checks/expected-test-count`. No file under `Tests/` changes.
- **Decision:** The second W00 review confirmed the D-0010 fixes but showed the lock on
  `scripts/` could be switched off from inside `scripts/`, because check files were sourced into
  the runner (a new file could redefine a check) and Python put `scripts/` on its module path
  (a new `subprocess.py` could fake git). Changes:
  1. **A check is one standalone file**, `scripts/checks/<ID>.sh`, with `# name:` on line 2, run
     by the runner as its own `bash` process. A new file can add a check; it cannot alter the
     runner or another check. `W00.sh` is split into `W00.1.sh` … `W00.7.sh`.
  2. **The runner runs the lock verifier itself**, first, as the `LOCK` line, not through a
     check that could be edited away.
  3. **Python runs in isolated mode** (`python3 -I`), so nothing in `scripts/` shadows the
     standard library.
  4. **Required-ID lists (`*.ids`) are dropped**: with each check a locked file, deleting one is
     already a lock failure.
  5. **The test count is exact** and is the sum of the files in `scripts/test-counts/` (one new
     file per batch of locked tests; existing files never change).
  6. **Compile rule tightened:** a `.swift` file inside a test target's directory must be
     compiled by it; any other `.swift` under `Tests/` must be under `Tests/Fixtures/`. This
     replaces D-0010 point 7's "directories named `Fixtures`".
  7. **Uncommitted changes are detected by comparing blob hashes with `HEAD`** (git index flags
     hide nothing); git runs with `--no-replace-objects` and a non-empty `refs/replace/` fails.
  8. **`check.sh --log` refuses a partial run (`--only`) or a substitute checks directory.**
  9. **Evidence paths must resolve inside `evidence/`** (no symlinked directories).
- **Alternatives:** Keep sourced check files and add an allow-list of file names in `scripts/`
  (every new waypoint would then need a lock change).
- **Why:** The handover requires an airtight lock. **Residual risks, accepted and visible:**
  (a) nothing can prove a `Reviewed by:` line is true — it is in history for the user to audit;
  (b) rewriting history before a waypoint tag is pushed is not detectable from inside the
  repository — after the push, the remote tag and the saved `git ls-remote` output are the
  anchor, and nothing is ever force-pushed; (c) an agent that rewrites `check.sh` itself is
  caught by the lock only if the lock is run from a trusted copy, so **at every waypoint the
  reviewer runs the previous waypoint tag's copy of `testlock.py verify`** against the tree.

## D-0012 — Lock change: runner guards against checks that tamper, and pins the verifier

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w00b (claude-sonnet) findings
- **Tasks:** tasks/0007-harden-lock-after-review.md
- **Reviewed by:** reviewer-w00b (claude-sonnet), at commit `37099ea`, after two refusals
  (`evidence/W00/review-4-d0012.md`, `review-5-d0012.md`); sign-off in
  `evidence/W00/review-6-d0012-signoff.md`
- **Locked paths changed:** `scripts/check.sh`. No file under `Tests/` changes.
- **Decision:** Two follow-ups the D-0011 review required before W01 locks real tests
  (`evidence/W00/review-3-d0011.md`, findings N11 and R1):
  1. **A check must leave the working tree as it found it.** The runner fingerprints the tree
     (the `HEAD` commit plus a hash of the content of every non-ignored file, read from disk so
     git index flags hide nothing; the evidence log being written is left out)
     before and after each check; a difference fails that check. After the last check the lock
     verifier runs again (`LOCK-AFTER`). A newly added check file can therefore not rewrite a
     test for the duration of the run and restore it afterwards. If the fingerprint cannot be
     taken, the check fails. `--log` only accepts a file that resolves inside `evidence/`.
  2. **`LOCK-PINNED`:** once a `w*-done` tag exists, the runner also runs the lock verifier
     taken from the newest tag (`git show <tag>:scripts/testlock.py`), so a commit that edits
     `testlock.py` to approve itself is judged by the copy it could not edit. This automates
     the reviewer step D-0011 residual (c) described.
- **Alternatives:** Leave both as reviewer procedure.
- **Why:** Cheap, and it removes two ways to get a green run from a tampered tree. Residual:
  a check that starts a background process timed to change and restore files while a later
  check runs is not caught; neither is deleting or moving waypoint tags locally, or adding a
  fake later `w*-done` tag (the pushed tags remain the anchor). The fingerprint does not cover
  git-ignored paths such as `.build/`. **Reviewer step at every waypoint:** run the previous
  waypoint tag's own `scripts/` against the current tree (in a throwaway clone:
  `git checkout <previous tag> -- scripts`, then `scripts/check.sh`), which also catches a
  rewritten `check.sh`.

## D-0013 — W01 agents share the main checkout on disjoint paths

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** no (replaced by D-0024)
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0009-w01-checks-and-launch-helper.md, tasks/0010-spike-yiddish-names.md
- **Decision:** ~~For W01, two subagents work at the same time in the main checkout: `spike-w01`~~
  ~~(opus) owns `Spikes/`, `Sources/`, `Plugins/` and `Package.swift`; `checks-w01` (sonnet) owns~~
  ~~only new files `scripts/checks/W01.*.sh` and `scripts/launch-app.sh`. Neither runs a~~
  ~~state-changing jj or git command; the orchestrator commits each agent's paths separately~~
  ~~(`jj commit <paths>`). The checks agent writes from the contract (`Spikes/README.md`) and may~~
  ~~not edit fixtures; the fixtures agent may not edit checks.~~ (replaced by D-0024)
- **Alternatives:** A jj workspace per agent (the user left workspaces "tbd", D-0007); running
  the two one after the other.
- **Why:** The paths do not overlap, so the earlier attempts' collisions (two workers editing
  the same definitions) cannot happen here, and no workspace decision is needed yet. Waypoints
  where agents must touch the same files will need workspaces or strict sequencing.

## D-0014 — Yiddish module names: SwiftPM mangles ״ and ־; spike uses `-module-alias` (question for the user)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** no (the provisional decision was corrected by D-0020 item 1 and settled by D-0022; "the orchestrator picks" in the last line withdrawn by D-0020 item 1)
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), from spike-w01 (claude-opus) findings
- **Tasks:** tasks/0010-spike-yiddish-names.md, tasks/0017-decide-module-name-mechanism.md
- **Finding:** SwiftPM accepts a *target* named `״פרוב־מאדול` or `״יסוד`, but compiles the
  *module* as `_פרוב_מאדול` / `_יסוד`: ״ (U+05F4) and ־ (U+05BE) are not valid in a C99
  identifier, and SwiftPM replaces them with `_`. Hebrew letters survive. `import ״יסוד` then
  fails ("unable to resolve module dependency") unless the importing target passes
  `-module-alias ״יסוד=_יסוד`, which in SwiftPM needs `unsafeFlags`. Tried and failed: no
  flags; `-module-name ״…` on the library; that plus an alias; SwiftPM's own `moduleAliases:`;
  the old native build system. Details: `evidence/W01/spike-report.md`.
- **Decision (provisional):** ~~W01.1 and W01.2 are met as written, through `-module-alias`: a~~
  ~~second target does import the module by its Yiddish name, and the check log prints the real~~
  ~~module name and the flags so nothing is hidden. The mechanism the real system uses is **not**~~
  ~~settled here; it is task 0017, to be decided before W04 builds real Mode B.~~ (corrected by D-0020 item 1; settled by D-0022)
- **Why this is flagged:** the design doc says `אימפּאָרט ״יסוד` "compiles as `import ״יסוד` in
  Mode C with no translation". That is only true with the alias flag on every importing target.
  The options, for the user:
  1. **Alias flags.** Mode C keeps `import ״יסוד`; every consumer target carries
     `-module-alias` flags (Xcode: `OTHER_SWIFT_FLAGS`; SwiftPM: `unsafeFlags`, which SwiftPM
     forbids in packages used as versioned dependencies; `gikh compile` adds them itself).
     Diagnostics may still show the real name `_יסוד`.
  2. **B→C rewrites the import** to the mangled name (`import _יסוד`). No flags anywhere; Mode C
     shows `_יסוד`. A mechanical spelling change, not an English fallback.
  3. **Module names never contain ״ or ־** (the Foundation module is `יסוד`; multi-word names
     are joined some other way), and Mode B's `״יסוד` maps to it. The design doc's own example
     names the module `יסוד` and imports it as `״יסוד`, so this may have been the intent.
- **Alternatives:** Treat it as a hard stop now.
- **Why not stop:** the criterion passes, nothing in W02 or W03 depends on the answer, and the
  handover says to stop only for what cannot be figured out. The orchestrator's recommendation
  is option 2 or 3; it will pick one in task 0017 if the user has not said otherwise by W04.

## D-0015 — Smaller choices made in the W01 spike

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** spike-w01 (claude-opus) and checks-w01 (claude-sonnet); recorded by orchestrator
- **Tasks:** tasks/0011-spike-build-plugin.md, tasks/0013-spike-xcode-apps.md,
  tasks/0009-w01-checks-and-launch-helper.md
- **Decision:**
  1. A target whose only source is `.gikh` must declare it (`sources: ["main.gikh"]`), or
     SwiftPM sees no sources and drops the target.
  2. The `gikh` stub parses its arguments by hand, with no swift-argument-parser, so fixtures
     that depend on the root package resolve without the network. The design doc lists
     ArgumentParser as a dependency; it comes in when the real CLI is built (W04/W08).
  3. The plugin names each output `<basename>.swift`. Two `.gikh` files with the same name in
     different folders would collide: task 0016.
  4. The Yiddish-named app keeps an ASCII bundle identifier; `CFBundleIdentifier` cannot hold
     Hebrew letters, ״ or ־. Target, product, bundle and executable names are Yiddish.
  5. Command-line Xcode builds pass `-skipPackagePluginValidation`, because nothing can answer
     Xcode's plugin trust prompt. In the Xcode app a user answers that prompt once.
  6. `build.sh` locates its own directory, so it works from any working directory.
  7. W01.4 builds with plain `swift build`: every plugin build prints the build system's
     `warning: no rule to process file '….gikh'`, which `-warnings-as-errors` does not catch
     (it is not a compiler warning). Removing it is task 0018, needed for W04's zero-warnings
     rule.
  8. Screenshots: checks capture the app's own window into a temporary directory and verify it
     is a real image (size, more than a few colours); with `GIKH_SAVE_EVIDENCE=1` they also
     copy it into `evidence/`. A locked screen or missing permission fails the check with a
     message naming the cause; it never skips.
  9. Check runs on the same fixtures must not overlap (they clear the fixture's DerivedData).
- **Alternatives:** n/a (each is forced by the toolchain or is the simplest choice).
- **Why:** recorded so none of them is silent.

## D-0016 — Start W02 preparation while W01.6 and W01.8 wait for an unlocked screen

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0013-spike-xcode-apps.md, tasks/0014-review-tag-w01.md
- **Decision:** W01.6 and W01.8 build, launch and stay running for 10 seconds, but their window
  screenshots cannot be taken while the Mac's screen is locked, and only the user can unlock it.
  W01 is therefore **not** reached and is not tagged. Meanwhile W02 work that cannot be affected
  by the outcome (the lexicon file format, and the locked tests for orthography and the lexicon)
  starts. W02 cannot be tagged before W01.
- **Alternatives:** Wait idle for the unlock; drop the screenshot from the checks (rejected: it
  is part of a stop criterion, and missing `.app` evidence is exactly what sank attempt 2).
- **Why:** The handover lets the orchestrator reorder work with a recorded reason, and the only
  thing missing in W01 is a human action, not engineering.

## D-0017 — W02 design: lexicon format, orthography rules and GikhCore API

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 7's "a maqaf marks a case hump only" and choice 7 of `evidence/W02/design-report.md`, a lexicon word holds no maqaf, replaced by D-0144 item 2; item 6 and choice 13 of the report, final forms applied mechanically, amended by D-0144 item 1: an entry may be canonically non-final)
- **Date:** 2026-11-28
- **Decided by:** design-w02 (claude-opus); reviewed and accepted by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0019-w02-design.md
- **Decision:** The lexicon format is `docs/lexicon-format.md`; the API is the skeleton in
  `Sources/GikhCore/`; the test plan is `docs/w02-test-plan.md`. The designer's report,
  `evidence/W02/design-report.md`, lists all 27 choices with alternatives and reasons; they are
  adopted as written. The ones that shape later waypoints:
  1. **Three files, one per tier** (`lexicon/canonical.yaml`, `suggested.yaml`,
     `candidates.yaml`). Canonical holds only what the design doc states: the 29 v4.1 keywords,
     transcribed byte for byte and marked "pending the user's spelling review", plus ביבליאָטעק
     and יסוד. Transcribing the user's document is not approving words.
  2. **English casing is recorded by how the English word is spelled** in the entry: all lower
     case is an ordinary word; two or more capitals is an acronym; lower-case acronyms (`url`)
     are separate entries.
  3. **A sense is the pair (English word, optional sense tag).** A word with several entries is
     never guessed: it stays as written and is reported as ambiguous.
  4. **Normalization touches Hebrew only** (presentation forms decomposed, marks in canonical
     order); everything else stays byte-identical. **Ligature vs two letters is a spelling
     variant recorded in the lexicon**, never derived automatically.
  5. **Forbidden inside names:** the design's format-character ranges plus LRM and RLM
     (U+200B–U+200F, U+202A–U+202E, U+2060–U+206F). Positions are 0-based Unicode-scalar offsets.
  6. **Final forms apply mechanically to bare letters only**; a pointed last letter is left
     alone (see the gap below).
  7. **Word splitting** of English names is defined exactly (underscores, digit runs, acronym
     runs, humps); ~~a maqaf marks a case hump only.~~ (replaced by D-0144 item 2)
  8. **W02.6 is read as applying to the dictionary name maps** (namespace + declaration
     signature), not to lexicon words, because the design explicitly lets several English words
     share one Yiddish word.
  9. **`לעקסיקאן.yaml` holds names only**; its words must be in the global canonical or
     suggested tier.
  10. **Tier conflicts:** canonical wins; every conflicting suggested entry is dropped and
      reported, never silently.
- **Gaps found in the design doc** (questions for the user, listed in `PROGRESS.md`):
  final forms vs words ending in פּ; the library name spelled both ביבליאָטעק and ביבליאטעק;
  W02.6's wording; how `init` declarations are written (a W03/W06 matter).
- **Alternatives:** given per choice in the report.
- **Why:** each choice is the simplest that satisfies W02.1–W02.8 and the design doc's rules.

## D-0018 — Lock change: a self-contradictory count in a W02.1 test

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), reported by impl-w02 (claude-opus)
- **Tasks:** tasks/0025-fix-w02-1-sweep-count.md
- **Reviewed by:** reviewer-w02 (claude-opus), at commit `4d623a3`; counted the table, compared
  it with Unicode's decompositions and §2.2; sign-off in `evidence/W02/review.md`
- **Locked paths changed:** `Tests/GikhCoreTests/W02_1_Normalizer.swift` (one line).
- **Decision:** In `presentationRangeSweep`, change `#expect(table.count == 33)` to
  `#expect(table.count == 34)`.
- **The bug in the test:** the assertion counts the rows of the test's own `decompositions`
  table, which has 34 rows with 34 different code points. The same test sweeps
  U+FB1D–U+FB4F (51 code points) and lists 17 as untouched: 51 − 17 = 34.
  `docs/lexicon-format.md` §2.2 and Unicode's canonical decompositions in that range also give
  34. The assertion never touches the implementation, so no implementation could make it pass;
  the implementer left it failing and reported it instead of working around it.
- **What does not change:** every row of the table, the list of untouched code points, and
  every assertion about what normalization produces. Nothing is weakened: the corrected line
  still fails if a row is added to or removed from the table.
- **Alternatives:** Delete the count assertion (rejected: it guards the table's size).
- **Why:** A locked test may change only to fix a genuine bug in the test (handover, "Tests").

## D-0019 — Choices made while implementing W02

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** impl-w02 (claude-opus); recorded by orchestrator after the W02 review found
  them unrecorded
- **Tasks:** tasks/0021-w02-implementation.md
- **Decision:**
  1. **Yams 6.2.2, pinned exactly**, with `Package.resolved` committed for the root package and
     for the SwiftPM fixtures that depend on it (`Spikes/plugin-hello`, `Spikes/plugin-error`),
     so a fixture build creates no new file. When the root's dependencies change, those two
     files are regenerated.
  2. **Xcode builds set warnings-as-errors in `project.yml`, never on the `xcodebuild` command
     line.** A command-line build setting also reaches package targets, and Yams' own target
     then fails ("Conflicting options '-warnings-as-errors' and '-suppress-warnings'"). The
     three `Spikes/xcode-*/build.sh` files were changed accordingly. The reviewer confirmed the
     app targets still fail on a warning. Every later Xcode project follows this rule.
  3. **Readings where `docs/lexicon-format.md` was silent** (each pinned by a locked test or
     chosen as the stricter option; full list in `evidence/W02/implementation-report.md`):
     pair rules are checked with each entry as the second of a pair, in file order;
     `Lexicon.load(directory:)` reads all three tier files before validating any; a non-Hebrew
     combining mark in the run after a Hebrew letter is ordered with that run; quoted scalars
     such as `"1"` and `"true"` are accepted where the unquoted value is.
  4. **`gikh lexicon --check <directory>`** exists now as the loader's command-line face; the
     rest of `gikh lexicon` comes in W08.
- **Alternatives:** n/a; recorded so none is silent.
- **Why:** the handover requires every such choice in this log.

## D-0020 — W02 review follow-ups; W01.1 is not "met as written"

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w02 (claude-opus) findings
- **Tasks:** tasks/0017-decide-module-name-mechanism.md and tasks 0026–0032
- **Decision:**
  1. **Correction to D-0014.** D-0014 said W01.1 and W01.2 are "met as written". The reviewer
     disagrees for W01.1, and is right: the criterion asks for a *module* whose name contains ״
     and ־, and the compiled module is `_פרוב_מאדול`, reached only through `-module-alias`. The
     check passes because a target with that name builds and is imported by that name, and the
     log prints the real module name. **W01.1 is a stop criterion. W01 will not be tagged until
     the user has answered the module-name question** (task 0017), in addition to the
     screenshots. D-0014's "if the user has not said otherwise the orchestrator picks" is
     withdrawn.
  2. **W01.3 gap closed:** the names fixture had no *declared* name containing ־ (only the
     module name did). It now declares and uses `״הויפט־לויף` and `לויף־פונקציע`, and the new
     check `W01.3b` proves they compile and run.
  3. **Review findings turned into tasks**, none blocking W02's criteria: other invisible
     characters in names (0026, includes a question for the user); Latin text accepted as the
     "Yiddish" of a project name (0027); a lower-case English entry whose Yiddish contains ״
     (0028); word lookup by canonical equivalence (0029); a check that runs the lexicon check
     and the keyword map on the real lexicon (0030); `english: foundation` in the canonical
     file is an agent's inference and needs the user's confirmation (0031); `Spikes/` is not
     under the lock (0032).
- **Alternatives:** Fix all seven before tagging W02 (not required by W02.1–W02.8; several need
  the user's answer first).
- **Why:** the reviewer's findings must not be lost, and an overstated claim must be corrected
  where it was made.

## D-0021 — W03 design: Mode B lexer, keyword table, parsing roles

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 5: the 114 spellings are 115 since D-0029, and a compound keyword may also be an entry of its own, D-0144 item 3; item 10's rule for a literal `/(` and choice 7 of `evidence/W03/design-report.md` replaced by D-0144 item 6; choice 12 of the report, a keyword's word shared with another English word is only reported, replaced by D-0144 item 8)
- **Date:** 2026-11-28
- **Decided by:** design-w03 (claude-opus); reviewed and accepted by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0033-w03-design.md
- **Decision:** The design is `docs/mode-b-lexer.md`, the API skeleton is in `Sources/GikhCore/`
  (`TextPosition`, `KeywordTable`, `ModeBLexer`, `ModeBParser`), the test plan is
  `docs/w03-test-plan.md`. The designer's report, `evidence/W03/design-report.md`, lists 20
  choices with alternatives and reasons; they are adopted as written. The ones that shape later
  waypoints:
  1. **The lexer converts every whole-word occurrence of a keyword's Yiddish word to English,
     in every position, and swift-syntax decides whether it is a keyword or a name.** A
     converted word that swift-syntax reads as an identifier is a name. Swift's own rules for
     contextual keywords therefore apply unchanged (W03.6).
  2. **The token stream is lossless** (whitespace, markers and comments are tokens; every token
     keeps its Mode B text and source range), which is what W04's source map and W05's
     byte-exact round trip need.
  3. **Every operator containing a slash is flipped**, not only division. Comment delimiters
     are not flipped.
  4. **The compiled keyword table is a checked-in generated Swift file**
     (`Sources/GikhCore/Generated/CompiledKeywordTable.swift`), written by
     `gikh lexicon --keyword-table lexicon`, with a check that it is current. A build plugin
     was rejected (the `gikh` tool is itself built by a plugin in consumers' builds).
  5. **The table covers a fixed list of ~~114~~ (115 since D-0029) keyword spellings.** Compound, capitalized and `#`
     keywords are built from lexicon words by W02's name conversion (`willSet` = will + set,
     `Self` = ״ + self); the lexicon needs no new fields.
  6. **Canonical and suggested words both feed the table**, canonical first; each row records
     its tier. (The design doc says "generated from the canonical lexicon"; without suggested
     words most keywords would have no Yiddish yet. Question 7 for the user.)
  7. **In code, the lexer rejects every default-ignorable or bidi-control character** other
     than Gikh's own markers between tokens (task 0026's default), and matches keywords by
     exact scalars (task 0029).
  8. **Roles are syntactic:** the criterion's five (type, value, argument label, member,
     attribute) plus tuple label, module, macro, compilation condition and other, each as
     declaration or reference.
  9. **swift-syntax 604.0.0, pinned exactly**, not exposed in the public API. Measured cost:
     about 20 seconds per fresh debug build directory, so `check.sh` grows by two to three
     minutes. Accepted for now; a prebuilt tool for consumers is the fallback if Xcode builds
     become painful (W09 or later).
  10. **Provisional rules for two contradictions in the design doc** (questions 1 and 2 for the
      user; no locked W03 test depends on them): Mode B regex literals are written only in the
      extended form `#/…/#`, because a bare `/…/` cannot be told from a flipped key path; ~~and a~~
      ~~literal `/(` in string text must be written with an escape, because `/(` is the flipped~~
      ~~interpolation.~~ (replaced by D-0144 item 6)
- **Gaps found in the design doc:** listed in the report (ten items), among them: the bidi rule
  cannot hold for line comments or for lines inside multi-line strings and comments (a W05
  matter), and where attributes such as `@escaping` are translated.
- **Alternatives:** given per choice in the report.
- **Why:** each choice keeps the lexer a closed, mechanical step as the design doc requires,
  and leaves W04–W06 what they need without building it now.

## D-0022 — Module names: B→C writes the mangled module name (the user's ruling)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** the user, in session ("for module names, if the suggestion is 0 cost at
  runtime, do it"); recorded by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0017-decide-module-name-mechanism.md
- **Decision:** The orchestrator's suggestion in D-0014 was to avoid alias flags. It costs
  nothing at runtime: a module's name exists only at compile and link time. So:
  1. **Mode B keeps the Yiddish module name as the casing rule gives it**:
     `אימפּאָרט ״יסוד`.
  2. **B→C rewrites a module name in an `import` (and in a `Module.name` qualification) to the
     name SwiftPM and Xcode actually give the module**: ״ and ־ become `_`, so Mode C says
     `import _יסוד`. Hebrew letters are unchanged. C→B reverses it from the same table. This is
     a spelling the toolchain forces, not an English fallback.
  3. **No `-module-alias` flags and no `unsafeFlags`** in ביבליאטעק, in the examples or in
     `gikh compile`.
  4. ביבליאטעק's targets are still *named* with ״ and ־ where the casing rule says so
     (`״יסוד`); the compiled module is `_יסוד`.
- **W01.1:** the stop criterion asked for a module whose name contains ״ and ־. The toolchain
  cannot produce one; the user has now ruled on what to do instead, which is what a stop
  criterion is for. The W01.1 fixture and check stay as they are: they prove the target name
  builds and record the real module name and the alias in the log. The mechanism above is
  proven in W04 (task 0017 stays open until the W04 Mode B hello imports a Yiddish-named module
  through all three build paths).
- **Alternatives:** alias flags on every consumer; module names with no ״ or ־ at all.
- **Why:** the user's instruction; zero runtime cost; no unsafe flags; Mode B stays consistent
  with the casing rule.

## D-0023 — W01 and W02 are tagged at the commit where W02 was completed

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0014-review-tag-w01.md, tasks/0023-review-tag-w02.md
- **Decision:** `w01-done` and `w02-done` both point at `abd5e30`, the commit where W02's
  implementation, review and bookkeeping were complete and before any W03 test existed. There,
  `scripts/check.sh` passes in full, 29 lines, including the two GUI checks, run while the
  user had the screen unlocked (`evidence/W02/check-full-pass.log`). The run was made in a
  clean clone of that commit, because the working copy was mid-way through W03's implementation
  and the screen was unlocked for only a few minutes. On the newer commit `0e09012` every W00–W02
  check also passes (`evidence/W01/check-screen-unlocked.log`); what fails there is W03, whose
  tests exist and whose implementation does not yet (and W00.7, which counts those tests).
  The screenshots and logs are committed after the tags, as D-0005 describes.
- **Alternatives:** tag at the current head (its W03 checks fail, so `check.sh` does not pass in
  full there); wait for W03 and tag all three together (loses the record that W01 and W02 were
  each reached).
- **Why:** preparing W03 ahead (D-0016) put its failing tests in the tree before W01 could be
  tagged. A tag belongs on a tree where every check of the waypoints reached passes.

## D-0024 — Parallel agents work in jj workspaces (the user's instruction)

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** the user, in session ("use jj workspaces for parallelism"); recorded by
  orchestrator (claude-fable-5-2)
- **Tasks:** none
- **Decision:** From now on, agents that work at the same time each get their own jj workspace
  (`jj workspace add`), with its own working copy and build directory. The orchestrator stays
  in the main checkout, brings each agent's change onto the working line with jj, and removes
  the workspace afterwards. This settles the question D-0007 left open and replaces D-0013's
  "disjoint paths in one checkout", under which concurrent builds collided. Workspaces live
  under `.worktrees/` (gitignored), the place the handover names for worktrees.
- **Alternatives:** one checkout with disjoint paths (D-0013); git worktrees (rejected by the
  user in D-0007).
- **Why:** the user's instruction.

## D-0025 — Choices made while implementing W03; W03 review follow-ups

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 8 reversed by D-0029)
- **Date:** 2026-11-28
- **Decided by:** impl-w03 (claude-opus); recorded by orchestrator (claude-fable-5-2) after
  reviewer-w03 (claude-opus) found them unrecorded
- **Tasks:** tasks/0035-w03-implementation.md and tasks 0038–0043
- **Decision:** Readings the implementer chose where `docs/mode-b-lexer.md` was open and no
  locked test decides:
  1. **A raw string closes only on exactly as many `#` as opened it.** `#"a"##` is an
     unterminated string. (Swift's own lexer closes at `"#` and then complains about the extra
     `#`; either way it is an error, with a different message and position.)
  2. **Invisible default-ignorable characters, variation selectors included, are never part of
     an operator**, even in the ranges §3.2 of the doc lists as operator continuations. §3.2 and
     §4.1 contradict each other on this; §4.1 wins. The doc is to be corrected (task 0040).
  3. **A bidi marker after a string's opening quote is string text**, not an error, although
     the doc's general rule calls a marker an error "if deleting it would join two tokens".
     Markers inside string text are never touched (design doc); the doc's wording is to be
     corrected (task 0040).
  4. **A marker joining the `#`s of a delimiter, the dots of `..`, or the parts of a decimal
     number is the "marker inside a token" error.**
  5. **The slash flip tracks backticks**, so a backticked name containing no slash is unchanged
     and its contents are not re-lexed.
  6. **Neither direction of the slash flip reports character or marker errors**; those belong
     to the lexer.
  7. **`SlashFlip.toModeB` converts a Mode C bare regex literal as if its slashes were
     division** (`/abc/` becomes `\abc\`), silently. Under the provisional rule for question B1
     this should be reported instead; fixing it waits for the user's answer to B1 (task 0042).
  8. ~~**The drafted suggestion for `nonsending` lost its `keyword: true` flag** (by the~~
     ~~orchestrator): it is a real Swift 6.2 keyword, but not one of the 114 spellings the design~~
     ~~pins, and the flag made the real keyword table impossible to generate. Adding it to the~~
     ~~list is a lock change (task 0038).~~ (reversed by D-0029)
  9. **Build cost, measured** (the acceptance point of task 0035): a clean debug build of the
     root package takes 20 s with swift-syntax; a clean `Spikes/plugin-hello` build 21 s; a
     clean `Spikes/xcode-hello/build.sh` 32 s. A full `check.sh` run now takes roughly ten
     minutes.
- **Review findings turned into tasks:** a `$` inside an identifier splits the name, and a
  keyword word inside such a name is converted (0041, a real defect found by the reviewer's
  probing; Swift accepts `$` inside identifiers); `fmt` will need a tolerant way to lex a file
  with a stray marker inside a token, since repairing that is `fmt`'s job (0043).
- **Not a decision but stated here for honesty:** `evidence/W03/implementation-report.md` was
  written before the `nonsending` fix and still says W03.7 fails and that `lexicon/` and
  `tasks/` were untouched; `evidence/W03/check.log` is the current state.
- **Alternatives:** n/a; recorded so none is silent.
- **Why:** the handover requires every such choice in this log, and the reviewer made the W03
  tag conditional on it.

## D-0026 — Tentative answers to four W02 review findings (tasks 0026–0029); a real-lexicon check (0030)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2). **Tentative**: the user was away; to be reviewed
  after the attempt.
- **Tasks:** tasks/0026-other-invisible-characters-in-names.md,
  tasks/0027-latin-yiddish-in-project-dictionary.md, tasks/0028-gershayim-in-lowercase-word.md,
  tasks/0029-word-lookup-canonical-equivalence.md, tasks/0030-check-real-lexicon-words.md
- **Decision:**
  1. Names reject every bidi control and default-ignorable character, not only the design's
     ranges: U+061C, U+00AD, U+FEFF, U+180E, U+034F, the Hangul fillers, variation selectors and
     the tag block among them (question A8 in `QUESTIONS.md`).
  2. A project dictionary entry whose Yiddish contains a Latin letter fails loading.
  3. A lower-case (word) lexicon entry may not contain ״; only acronym entries may.
  4. Word lookup compares Unicode scalars. Callers normalize first.
  5. A new check, W02.10, runs the lexicon check and the keyword table on the real `lexicon/`.
  Each is added as new locked tests in new files, written before the code; no existing locked
  test is changed. If an existing locked test contradicts one of these, that item waits for a
  reviewed lock change.
- **Alternatives:** leave each as found (the reviewer's findings stay open); for 1, reject only
  the three characters the reviewer named; for 2, report as untranslated instead of failing; for
  4, normalize inside the lookup.
- **Why:** each closes a way for text that looks right to be a different name to the compiler,
  or for English to pass as Yiddish, which the design forbids. Failing early is the cheapest
  behaviour to relax later.

## D-0027 — W01, W02 and W03 are tagged; where `w03-done` points; tag checks

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0014-review-tag-w01.md, tasks/0023-review-tag-w02.md,
  tasks/0037-review-tag-w03.md, tasks/0032-lock-spike-fixtures.md
- **Decision:**
  1. `w01-done` and `w02-done` are on `abd5e30` (D-0023), after an independent reviewer agreed
     and reproduced the full run there, 29 of 29 (`evidence/W01/tag-review.md`).
  2. `w03-done` is on `d07dceb`, the commit of the full run that passed 37 of 37 on a clean tree
     (`evidence/W03/check.log`); the W03 review (`evidence/W03/review.md`) was committed after it,
     as D-0005 describes.
  3. Each waypoint's tag has a check like W00.6, named `W01.tag`, `W02.tag`, `W03.tag`: the tag
     exists, is an ancestor of `HEAD`, and the pushed branch contains it.
  4. The tag reviewer asked for `Spikes/` to be locked before the next waypoint is tagged
     (finding M1, task 0032). W03 was tagged without that because the only difference in
     `Spikes/` between `abd5e30` (which the reviewer read) and `d07dceb` is two `Package.resolved`
     files, so nothing the W01 checks judge could have been weakened. Task 0032 is done before
     `w04-done`.
  5. The full `check.sh` run after tagging (D-0005) includes two GUI checks. The user put GUI
     testing on hold on 2026-11-28, so that run is queued; until then every non-GUI check is run
     at the head and its output saved.
- **Alternatives:** tag W03 at the head (it carries later, unrelated work); lock `Spikes/` first
  and delay all three tags; number the tag checks (`W01.9`), which would collide with later
  numbered checks.
- **Why:** a tag belongs on the tree that was proven; the tags had been waiting 14 hours on a
  review that stalled.
- **Added when implemented (2026-11-28):** the implementer's readings, accepted: rule 3 applies in
  every tier, candidates included; "Latin letter" in rule 2 means ASCII letters and letters in
  the Latin Unicode blocks (Swift's standard library has no script property); the lexicon check
  now keys words by scalars as well. The name maps and the variant rewriter still use `String`
  equality (task 0052). One existing locked test pins `isForbiddenFormatCharacter` to the
  design's three ranges, so rule 1 is a second predicate, `isForbiddenInName`; no locked test
  changed.

## D-0028 — Lock change: the verifier locks `Spikes/` and rejects a shallow or grafted repository

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), prepared by prep-lockchg (claude-opus)
- **Tasks:** tasks/0008-reject-shallow-repository.md, tasks/0032-lock-spike-fixtures.md
- **Reviewed by:** reviewer-lockchg (claude-opus), independent. Refused once
  (`evidence/W00/review-7-d0028-d0029.md`, a hole in the build-output exclusion); sign-off after
  the rework in `evidence/W00/review-8-d0028.md`, for `scripts/testlock.py` with SHA-256
  `c90a498af202feb2bb503a49b430848499437bfee76ffa709c2ce0de07c7615b`
- **Locked paths changed:** `scripts/testlock.py`. No file under `Tests/` changes. The manifest
  gains one entry per tracked file under `Spikes/` (24 files; additions, not changes).
- **Decision:**
  1. **`Spikes/` is a lock root** next to `Tests/` and `scripts/` (task 0032; W01 tag review
     finding M1). Every file under `Spikes/` must be in `Tests/tests.lock` with its checksum; an
     edited, added, deleted or symlinked file fails, and HEAD must hold exactly the locked
     content (rule 4), as for the other roots. The manifest stays the single file
     `Tests/tests.lock`.
  2. **Build output directly inside a fixture directory is not locked.** The spike packages and
     Xcode projects build in place. A path `Spikes/<fixture>/X/…` where X is `.build` or
     `.swiftpm` or ends in `.xcodeproj` or `.xcworkspace` is neither scanned nor lockable
     (`DerivedData` lives inside `.build`, `xcuserdata` inside the `.xcodeproj`). The exclusion is
     anchored at that one level: deeper, such a name is scanned like any file, because SwiftPM
     compiles sources in a target subdirectory named, for example, `DerivedData` (review 7, B1).
     In exchange, HEAD tracking any excluded path is a failure, so the exclusion cannot hide a
     committed fixture. Only `Spikes/` gets this exclusion; `Tests/` and `scripts/` are scanned as
     before. The tracked `Package.resolved` files are sources and are locked.
  3. **Rules that stay as they are:** "tests are committed alone" (rule 7) and the test-target
     compile rule (rule 9) still apply to `Tests/` only; `Spikes/` is treated like `scripts/`.
     Rule 9 already ignores every `.swift` file outside `Tests/`, so the spike sources cannot
     trip it.
  4. **A shallow or grafted repository fails** (task 0008; review 7, S1): rule 4 fails when
     `git rev-parse --is-shallow-repository` does not print `false`, and when the file
     `git rev-parse --git-path info/grafts` names exists (git still honours grafts, and
     `--no-replace-objects` does not turn them off). `--tree-only` is unaffected.
  5. **Paths are read exactly.** `ls-tree` and `diff` use `-z`: without it git quotes non-ASCII
     names (`Spikes/names/Sources/פרוב/main.swift`), and those would never match the disk. The
     history diff uses `--no-renames`, so a moved file shows both its old and new path and rules
     5 and 7 see both (review 7, N1); this only adds paths to what the rules judge.
- **The pinned verifier:** the `w03-done` copy of `testlock.py` checks every manifest entry's
  checksum whatever its root and scans only `Tests/` and `scripts/`, so the added `Spikes/`
  entries pass under it and are guarded by it against edits and deletions. Adding entries is not
  a "changed entry" for rule 6 in either copy.
- **Accepted residuals:**
  - (review 7, N2) In-place builds leave inputs outside the lock that a check run reads:
    `Spikes/<fixture>/.swiftpm/` (for example `configuration/mirrors.json`), stale `.build/`
    products (W01.1 and W01.3 do not clear `.build`; W01.4 and W01.7 do), 
    `xcode-*/.build/DerivedData`, and files inside the generated `.xcodeproj` other than
    `project.pbxproj` (`build.sh` runs xcodegen, which rewrites `project.pbxproj` but leaves for
    example `xcuserdata/` and `project.xcworkspace/xcshareddata/swiftpm/configuration/` in
    place). Same class as
    the repository root's own `.build/` and `.swiftpm/`, which were never locked.
  - (N3) Until a later `w*-done` tag carries this verifier, LOCK-PINNED (the `w03-done` copy)
    protects `Spikes/` only against edits and deletions of locked entries; added files,
    symlinks, tracked build output, shallow clones and grafts are caught by the LOCK line only.
  - (N4) `scripts/check.sh`'s LOCK and LOCK-AFTER descriptions still say "Tests/ and scripts/"
    (cosmetic; `check.sh` is not changed by this decision).
- **Alternatives:** a second manifest for `Spikes/` (not needed: the old verifier accepts the
  entries in the one manifest); excluding build-output names at any depth (refused in review 7,
  B1); excluding all gitignored paths via `git check-ignore` (rejected: `.gitignore` is not
  locked, so an added ignore rule could hide a fixture, and `--tree-only` has no git);
  committing `Spikes/` alone like tests (rejected: spike changes go with the check or source
  change that needs them, like `scripts/`); leaving `Spikes/` unlocked and relying on the W01
  checks' structure assertions (rejected by the tag reviewer, M1).
- **Why:** the W01 checks judge the `Spikes/` fixtures, so a fixture that can be weakened
  silently weakens the checks; the shallow-repository hole was the residual found in the D-0012
  sign-off review, and grafts are the same hole by another file.

## D-0029 — Lock change: `nonsending` joins the keyword list (115 spellings)

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), prepared by prep-lockchg (claude-opus)
- **Tasks:** tasks/0038-nonsending-keyword.md
- **Reviewed by:** reviewer-lockchg (claude-opus), independent; sign-off for the exact content hashed in
  `evidence/W00/review-7-d0028-d0029.md`
- **Locked paths changed:** `Tests/GikhCoreTests/W03_1_KeywordTable.swift` (the count and
  expected-issue lines only).
- **Decision:** `SwiftKeywords.all` gains `nonsending`, between `macro` and `safe` in the group
  "Keywords from Swift 5.5–6.2 missing from the reference's list" (115 spellings; first and last
  stay `associatedtype` and `unsafe`). swift-syntax 604.0.0 (`050f1a3`, the pinned version, as
  used by the Swift 6.4.2 toolchain) has `case nonsending` in `Keyword` (`Keyword.swift`:159,
  spelling `"nonsending"`), used in `nonisolated(nonsending)`. In the locked W03.1 test:
  - `theListOfSwiftKeywordsIsPinned`: 114 → 115 (twice);
  - the fixture lexicon has no word `nonsending`, so `W03ExpectedTable.issues` gains
    `missing("nonsending")` after `missing("macro")` (`SwiftKeywords.all` order), and its doc
    comment says 66;
  - the counts derived from that list: 65 → 66 (generated issues, twice), 115 → 116 and
    114 → 115 (`everySwiftKeywordHasExactlyOneRowOrOneIssue`), 64 → 65 and 66 → 67 (the four
    §2.3 "adding/deleting changes the table" tests).
  The suggestion אומשיקנדיק gets `keyword: true` back; the compiled table (W03.7) has 115 rows.
  `docs/mode-b-lexer.md` and `docs/w03-test-plan.md` are updated to match (not locked).
- **What does not change:** every row, every other expected issue and its order, every
  assertion's meaning. The test function name `generatedIssuesAreExactlyTheSixtyFiveOfThePlanInOrder`
  is left as it is (renaming it is not needed to fix the count).
- **Alternatives:** keep `nonsending` an ordinary word (rejected: it is a keyword in Swift 6.2+,
  and Mode B would then leave a keyword spelled by a dictionary-5 word); add it at the end of
  the list (rejected: the test pins `last == "unsafe"`, which would be a second change).
- **Why:** a locked test may change only to fix a genuine bug in it (handover, "Tests"): the
  pinned list was incomplete against the toolchain's own keyword set, and the counts follow
  from the list.
- **Follow-up from the review (N5):** swift-syntax 604 also has `accesses` and `initializes`
  (init-accessor effects, SE-0400), which the list lacks; and the list's exclusion of
  experimental spellings is not written down. Task 0058.

## D-0030 — W04 design: B→C, the source map, diagnostics, fallbacks, the build paths

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** design-w04 (claude-opus), accepted by orchestrator (claude-fable-5-2).
  **Tentative** where it answers a question that is the user's (marked below).
- **Tasks:** tasks/0044-w04-design.md, tasks/0017-decide-module-name-mechanism.md,
  tasks/0018-no-rule-to-process-gikh-warning.md, tasks/0059-fallback-view-body.md,
  tasks/0060-fallback-app-body.md
- **Decision:** the design in `docs/b-to-c.md` and the test plan in `docs/w04-test-plan.md`. All
  31 choices, each with its alternatives and reason, are numbered in
  `evidence/W04/design-report.md` section 2 and are accepted as written. The ones that shape
  everything after:
  1. **Line for line.** Mode B line L is Mode C line L + 1; one `#sourceLocation` at the top
     maps every line. B→C is token for token: keyword uses become English, every other word
     stays exactly as written (report items 1, 3).
  2. **Module names.** `ModuleName.compiled` replaces ״, ־ and ׳ with `_`, in `import` and in
     qualifications by an imported module (D-0022; items 6, 7).
  3. **Fallbacks.** One kind, `requirement`: a member declared directly in a type or extension
     that lists the protocol is written with its English name. Only the declaration is renamed.
     The table is a built-in part (empty until W07) merged with a project's
     `gikh-fallbacks.yaml`; every entry names a task of kind `fallback` (items 9–15).
  4. **Source map.** One entry per token, in a tab-separated `<stem>.gikhmap` next to the Mode
     C file in `.build/`. Mode C columns are UTF-8 bytes, `.gikh` columns are Unicode scalars
     (items 16–19).
  5. **Diagnostics** are rewritten only on `<file>.gikh:N:K: severity:` lines; names inside
     quotes are put back into Yiddish from the fallback, module and keyword tables (item 20).
  6. **Until ביבליאטעק exists (W07),** the W04 build fixtures use a small fixture wrapper
     package with Yiddish-named modules, which also proves the module-name mechanism in all
     three build paths (item 24; task 0017).
  7. **W04.4 is split** into W04.4 (`swift build`, `gikh compile`) and W04.4b (`xcodebuild`,
     launch, screenshot), so the GUI part can wait (item 27). Xcode fixtures generate their
     project and DerivedData under `<fixture>/.build/` (item 25).
  8. **The W01 spike fixtures `plugin-hello` and `compile-hello` change `\(` to `/(`** when B→C
     replaces the W01 stub, because their `.gikh` files hold Mode C today and the real
     transpiler reads Mode B (item 30). If `Spikes/` is locked by then, that is a reviewed lock
     change.
- **Tentative answers to questions for the user** (report section 3; `QUESTIONS.md` B7–B12):
  references to a fallback member are not renamed yet (B7); the column in `<file>.gikh:N:M`
  counts Unicode scalars, invisible markers included (B8); a project may have a
  `gikh-fallbacks.yaml` (B9); markers typed inside string text are kept in Mode C (B10);
  `gikh compile` takes module flags after `--` until W07 (B11); `@main` and other attributes
  wait for dictionary 5 in W07 (B12).
- **Alternatives:** listed per item in the report.
- **Why:** the designer built a reference implementation and ran every fixture of the plan
  through it, type-checked every golden, and built the fixtures through SwiftPM, `swiftc` and
  Xcode before delivering. The fallback tasks it created as 0049 and 0050 were renumbered 0059
  and 0060 (the numbers had been used meanwhile).

## D-0031 — The build system's "no rule to process file .gikh" warning (task 0018)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2), from spike-0018's investigation
  (`evidence/W04/0018-warning-investigation.md`). **Tentative**: the SwiftPM half is a question
  for the user (`QUESTIONS.md` B13).
- **Tasks:** tasks/0018-no-rule-to-process-gikh-warning.md, tasks/0062-swiftpm-gikh-warning.md
- **Decision:**
  1. **Xcode targets:** every xcodegen target whose sources include `.gikh` files sets
     `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"`. The plugin still receives the file; the warning is
     gone; errors still point at the `.gikh` line; the `.gikh` is not copied into the product
     (all verified in the investigation). This is part of the project layout of every example
     app. Check W04.4b asserts that an Xcode build prints no `warning:` line except Xcode's own
     unrelated `appintentsmetadataprocessor … Metadata extraction skipped` line. The two W04 app
     fixtures get the setting through a reviewed lock change.
  2. **SwiftPM packages:** the warning stays. A `.gikh` file named in `sources:` always gets it
     (swift-build warns for every file in the Sources phase with no rule, and SwiftPM never sets
     the flag that exempts plugin inputs); a `.gikh` file not named there makes SwiftPM drop the
     target as having no sources before any plugin runs. The only zero-warning layout is a
     committed placeholder `.swift` file beside the `.gikh`, which breaks "a target's only
     source is the `.gikh` file" (W01.4) and puts a non-Yiddish file in a Mode B package. It is
     not adopted. Check W04.4 therefore allows exactly this one warning in `swift build` output
     and fails on any other.
- **Alternatives:** the placeholder file (the user may choose it: B13); dropping the Xcode
  assertion too; waiting for an upstream SwiftPM change.
- **Why:** the five example apps are all Xcode projects, so the deliverables build with no
  warnings; for bare SwiftPM packages the toolchain leaves no way that keeps the source rule.
  Eleven other variants were tried and are recorded with their results.

## D-0032 — W04's check scripts are locked after their first run against a real implementation

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0047-w04-checks.md, tasks/0046-w04-implementation.md
- **Decision:** the tests and fixtures of W04 were locked before any implementation existed,
  as always. The seven check scripts (`W04.1`–`W04.6`, `W04.4b`) were also written before the
  implementation, by a different agent, but they stay in their author's workspace until the
  implementation has run them once. During that time only their author may edit them; the
  implementer reads and runs them and may not copy or change them. Their SHA-256 at the moment
  the implementer started is in `evidence/W04/check-scripts-before-implementation.sha256`, and
  every later change to them is listed with its reason when they are locked. They are locked
  before the implementation is merged.
- **Alternatives:** lock them at once, as in W02 and W03 (every script bug then costs a
  reviewed lock change; none of these scripts' logic past the precondition tests has run
  against real output yet, and W04's scripts are far longer than the earlier ones).
- **Why:** the lock exists so that the implementer cannot bend a check. That still holds: the
  implementer has no write access to them by rule, and the recorded hashes show what changed
  and who changed it.

## D-0033 — W07 design: the ביבליאטעק generator, its modules, dictionaries 2 and 5

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 4: the umbrella module ביבליאָטעק and choice 30 of `evidence/W07/design-report.md` replaced by D-0143; item 4's import in every Mode C file and choice 9 of the report replaced by D-0044 item 5; choice 28 of the report, wrapper modules in Swift 6 mode, replaced by D-0061 item 1; choice 7 of the report, `Self.` as the receiver, amended by D-0058 for static members of classes)
- **Date:** 2026-11-28
- **Decided by:** design-w07 (claude-opus), accepted by orchestrator (claude-fable-5-2).
  **Tentative** throughout: several points are the user's to judge (`QUESTIONS.md` D1–D8).
- **Tasks:** tasks/0049-w07-design.md
- **Decision:** the design in `docs/bibliotek-generator.md` and the test plan in
  `docs/w07-test-plan.md`. All 30 choices, each with alternatives and reason, are numbered in
  `evidence/W07/design-report.md` section 3, backed by 22 experiments against the installed SDK
  (section 2), and accepted as written. The ones that shape the rest of the build:
  1. **A selection list, not everything.** The generator wraps the symbols the five example
     apps use (`bibliotek/selection.yaml`), not every declaration of every framework (about
     60,000 declarations and 6,200 words). Growing the list later needs no redesign (item 1).
  2. **Objective-C APIs** (most of AppKit, and Foundation's classes) are in no
     `.swiftinterface`; they are read through `swift-synthesize-interface`, which gives plain
     Swift that the same reader parses (item 5). ArgumentParser's interface is committed
     (item 6).
  3. **What the generator emits:** `typealias` declarations and forwarding members in
     extensions, one member per extension block, every call fully qualified, in a fixed order
     so regeneration is byte-identical (items 7, 10, 11).
  4. **Modules:** one Yiddish-named wrapper module per configured framework group
     (`bibliotek/config.yaml`), ~~plus the umbrella ביבליאָטעק;~~ (replaced by D-0143) ~~B→C adds an import of the~~
     ~~standard-library wrapper to every Mode C file, as Swift implicitly imports `Swift`~~ (replaced by D-0044 item 5)
     (items 4, 9, 30).
  5. **Dictionary 2** reaches B→C as the generator's manifest, compiled into the `gikh` binary;
     a check derives the same mapping from the generated sources and requires equality
     (item 21).
  6. **A missing word** leaves its symbol unwrapped and counted as a fallback; a missing
     module-name word, or two symbols colliding on one Yiddish signature, fails generation
     (items 18, 19).
  7. **Macros.** In this SDK `@State` and `@Query` are macros, so a `typealias` would silently
     select different code; they, `@Model`, `@Observable`, `#Predicate` and the rest go through
     dictionary 5 (written in English in Mode C). Yiddish macro declarations are possible for
     some macros but silently break `@Model`'s attributes, so none are generated now
     (items 24, 25).
  8. **What renames cannot do** (each a fallback class with a reproducer and the compiler's
     answer, report section 5): protocol requirements (`body`, `id`, `run()`, `CodingKeys`),
     overrides, enum cases in exhaustive `switch` and in patterns with payloads, variadic
     functions such as `print`, macros and their arguments, `#selector`. Each becomes a
     `fallback` task when W07 is implemented; W11 works through them.
- **Alternatives:** listed per item in the report.
- **Why:** every form the generator emits, and every form it refuses, was compiled and run
  first. The fixture of the test plan was built end to end, and the client's binary has no
  reference to the wrapper module: the renames cost nothing at run time.

## D-0034 — Tests prepared ahead join the main line only when their waypoint is next

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0063-w07-locked-tests.md, tasks/0048-review-tag-w04.md, tasks/0056-gui-queue.md
- **Decision:** waypoints are designed, and their tests written, ahead of time in jj
  workspaces. A waypoint's tests are committed and locked on the working branch only when the
  waypoint before it is complete there, so that for every waypoint the branch has a commit at
  which every check of the waypoints reached so far passes. That commit is where the waypoint's
  tag goes. Until then the prepared tests wait in their workspace: nobody but their author
  writes there, the implementer of that waypoint does not exist yet, and the SHA-256 of every
  prepared file is recorded when the author delivers (`evidence/W07/tests-before-lock.sha256`),
  so that what is locked later can be shown to be what was written first.
  Waypoints are implemented in order (W04, W05, W06, W07, …).
- **Alternatives:** lock prepared tests at once, as was done for W03 before W01 and W02 were
  tagged (D-0016); that put failing tests in the tree and forced the tags onto older commits
  (D-0023). With GUI checks on hold, tags will lag the work by several waypoints, so the same
  problem would repeat at every one of them.
- **Why:** a tag belongs on a tree where every check passes. The GUI check of a waypoint can
  then be run later, in a workspace at that waypoint's complete commit, without later
  waypoints' unimplemented tests failing there.

## D-0035 — W05 design: the official form, the annotator, `fmt`, `verify`, C→B

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 6 amended by D-0043 item 1: C→B also restores the `#` + word keywords; item 4, a marker inside a name is rejected, replaced by D-0146 item 1)
- **Date:** 2026-11-29
- **Decided by:** design-w05 (claude-opus), accepted by orchestrator (claude-fable-5-2).
  **Tentative** where it answers a question that is the user's (`QUESTIONS.md` E1–E7).
- **Tasks:** tasks/0061-w05-design.md, tasks/0043-tolerant-lex-for-fmt.md
- **Decision:** the design in `docs/fmt-and-verify.md` and the test plan in
  `docs/w05-test-plan.md`. All 33 choices, each with alternatives and reason, are numbered in
  `evidence/W05/design-report.md` section 2 and accepted as written. The ones that shape the
  rest:
  1. **Where the design doc's marker rule cannot hold, the text wins over the marker.** A line
     that starts inside a multi-line string or comment gets no RLM, and a line that ends in a
     `//` comment or inside a multi-line token gets no closing PDI, because either marker would
     become part of the string or comment (rule 6). The isolate then ends with the line, which
     Unicode's algorithm does anyway (items 1, 4). Blank lines carry RLM alone (item 2).
  2. **A left-to-right run is one word that contains a left-to-right letter**, with a `#` or
     `@` directly before it; each gets its own LRI…PDI. Numbers are not wrapped; regex literals
     are (items 6–8).
  3. **`fmt` changes code words only:** normalization and spelling never touch string text,
     comments or regex literals. It does not flip slashes (its input is already Mode B), does
     not apply final forms, and leaves whitespace and line ends alone (items 5, 11–13).
  4. ~~**A marker inside a name is rejected with its position**, as the design doc says, not~~
     ~~repaired;~~ (replaced by D-0146 item 1) `verify` reports every such marker through a new repairing lexer built on the
     existing one (items 15, 17; task 0043).
  5. **Spellings come from a table compiled into the binary** (`gikh lexicon
     --spelling-table`), like the keyword table, so `fmt` works in a project without the
     lexicon files (item 19).
  6. **C→B** uses the Mode C text, the keyword table, and only the `module` and `fallback`
     entries of the source map, because module-name mangling cannot be reversed from the text
     (״, ־ and ׳ all become `_`). It finishes with `fmt` (items 20–22).
  7. **The build tools check "build form"** (markers and stored form), not spelling variants,
     so adding a variant to the lexicon can never break a build or a locked fixture; `verify`
     checks spellings (items 26–28).
  8. **The six `.gikh` files under `Spikes/` must be replaced by their `gikh fmt` output** when
     the build check lands, through a reviewed lock change, or W01.4–W01.8 would break. The
     locked W04 build fixtures are already in build form.
- **Alternatives:** listed per item in the report.
- **Why:** the designer built a reference implementation that reproduces all six locked W04
  golden files byte for byte, is idempotent on every fixture, and round-trips B→C→B byte for
  byte on 27 texts; the marker placements were rendered with CoreText in a fixed left-to-right
  paragraph and a first-strong paragraph before they were chosen.

## D-0036 — Lock change: two W04 app fixtures and two W01 spike fixtures, found by the first real build

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from impl-w04's findings (claude-opus)
- **Tasks:** tasks/0046-w04-implementation.md, tasks/0018-no-rule-to-process-gikh-warning.md
- **Reviewed by:** reviewer-lockchg (claude-opus), independent; sign-off in
  `evidence/W00/review-9-d0036.md` for the seven files with the SHA-256 values listed there
- **Locked paths changed:** `Tests/Fixtures/W04/builds/hello-app/project.yml`,
  `Tests/Fixtures/W04/builds/hello-app/build.sh`,
  `Tests/Fixtures/W04/builds/error-app/project.yml`,
  `Tests/Fixtures/W04/builds/error-app/build.sh`, `Spikes/plugin-hello/Sources/hello/main.gikh`,
  `Spikes/compile-hello/hello.gikh`, `Spikes/README.md`.
- **Decision:**
  1. **The two W04 app fixtures could not build.** They generate their Xcode project into
     `<fixture>/.build/xcode`. xcodegen 2.49.0 rebases file references to that directory but
     copies a local package's path into the project verbatim, so Xcode looked for the packages
     two levels too deep (under `Tests/Fixtures`): `xcodebuild: error: Could not resolve package dependencies: the
     package manifest at '…/Tests/Fixtures/Package.swift' cannot be accessed`. Fix, in both
     `project.yml` files: the three paths are written relative to `.build/xcode`
     (`../../../../../../..`, `../../../wrapper`, `../../Sources`), and both `build.sh` files
     pass `--project-root "$FIXTURE/.build/xcode"` to xcodegen so that it resolves and
     validates the spec's paths from there. The design had been verified with a different
     layout than the one written into the plan.
  2. **The same two `project.yml` files set `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"`** on the app
     target (D-0031), so the Xcode build prints no "no rule to process file" warning.
  3. **Two W01 spike `.gikh` files write string interpolation Mode B's way**, `/(` instead of
     `\(`. Since W04 the plugin and `gikh compile` run the real B→C on every `.gikh` file, and
     the Mode B lexer rejects `\(` in string text; B→C writes `\(` back, so the compiled
     program is unchanged (D-0030 item 8). `Spikes/README.md` says so, and two sentences about
     the W01 stub that the real transpiler made false are corrected.
  Nothing else in the seven files changes. No assertion of any test or check is changed.
- **Alternatives:** for 1, generate the project beside the sources (then generated files
  appear outside `.build/`, against W04.6); for 3, keep the W01 stub for the spikes (two
  transpilers in one tool).
- **Why:** a locked file changes only to fix a genuine bug in it. The path fix and the spike
  fix each stopped an acceptance check from being able to pass at all (W04.5, W04.6, W01.4,
  W01.5), for reasons that have nothing to do with the code under test. The
  `EXCLUDED_SOURCE_FILE_NAMES` setting is what D-0031 requires of every Xcode target, and
  check W04.4b asserts its effect.
- **From the review:** no locked W03 test pins the rejection of `\\(` (W03.4 leaves it out on
  purpose); the spike change is required by the design (`docs/b-to-c.md` §9.5, D-0030 item 8).
  The reviewer confirmed that the built app contains the code of its `.gikh` file, that the
  error fixture fails with exactly its one deliberate error, and that the spikes' generated
  Swift is byte-identical to before apart from the directive.

## D-0037 — The lock verifier's pin moves to the commit of its last reviewed change

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from a note in review 9
- **Tasks:** tasks/0046-w04-implementation.md, tasks/0048-review-tag-w04.md
- **Decision:** `scripts/check.sh` runs LOCK-PINNED with the copy of `scripts/testlock.py` at
  the newest tag matching `w*-done`. A new tag, `w03-lock-done`, is placed on `b25682b`, the
  commit "Lock: Spikes/ and the D-0028 verifier": the commit at which the verifier that review
  8 signed off (SHA-256 `c90a498a…`) and its manifest were both in the tree, and before any
  W04 test existed. It sorts after `w03-done` and before `w04-done`, so it is the pin from now
  until W04 is tagged. It is not a waypoint tag and no waypoint check refers to it.
- **Alternatives:** leave the pin at `w03-done` (LOCK-PINNED then fails on every tree that holds
  the W04 fixtures: that copy reads git's quoted form of non-ASCII file names, the defect
  D-0028 fixed, and reports six false problems, so `check.sh` could never pass in full and W04
  could never be tagged); change `check.sh` to pass `core.quotepath=false` to the old copy
  (a change to a locked file to work around a defect that is already fixed).
- **Why:** the pin exists so that a commit cannot edit the verifier to approve itself. The copy
  at `b25682b` is one the independent reviewer signed off, and no later commit has touched
  `scripts/testlock.py`. With it, LOCK-PINNED also covers what D-0028 added (`Spikes/`, shallow
  and grafted repositories), which closes the residual review 7 recorded as N3. A tag added by
  the orchestrator is the weakness D-0012 already records as accepted; here the tag's target
  can be checked against review 8's hash, and the W04 waypoint reviewer is asked to do so.

## D-0038 — Choices made while implementing W04

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** impl-w04 (claude-opus), accepted by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0046-w04-implementation.md, tasks/0016-plugin-output-name-collisions.md
- **Decision:** the ten readings in `evidence/W04/implementation-report.md` section 5, where the
  design and the locked tests left room; `docs/b-to-c.md` now states each:
  1. In a rewritten diagnostic, an English name that the source map shows standing for two
     different Yiddish names is left alone. It is not replaced from the keyword table either,
     which would print a wrong word.
  2. When a type lists two protocols that both have a fallback entry for the same member, the
     first protocol in the inheritance clause wins, then table order.
  3. A duplicate entry between two fallback files is reported at the second entry.
  4. `transpile-for-build` writes the source map before the `.swift` file, so a `.swift` never
     exists without its map.
  5. `gikh compile` reads the compiler's two output streams through one pipe and runs it in the
     temporary directory.
  6. `gikh fallbacks --check` prints to standard output, like `gikh lexicon --check`; a missing
     tasks directory is a failure.
  7. B→C parses the converted text once and shares the tree with the role analysis.
  8. `BuildOutput.modeC`, the W01 API, is kept and now uses the same directive writer.
  9. Errors in a fallback file are worded by W02's existing error descriptions.
  10. The plugin looks for `gikh-fallbacks.yaml` in every directory from the `.gikh` file up to
      `/`, as the design says. **Worth the user's eye:** a stray `gikh-fallbacks.yaml` in a home
      directory would then apply to every project below it. Stopping at the package or
      repository root is the alternative.
  Task 0016 (two `.gikh` files with the same base name in one target) is not changed by W04,
  as the design says; it stays open.
- **Alternatives:** given per item in the report.
- **Why:** each is the smallest reading that passes the locked tests and keeps output
  deterministic.

## D-0039 — Two fixes from the W04 review: where swiftc runs, and which names a diagnostic rewrites

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w04's findings S1 and S2
  (`evidence/W04/review.md`). **Tentative** for item 2, which changes a rule of the W04 design.
- **Tasks:** tasks/0072-compile-relative-swiftc-paths.md,
  tasks/0073-rewriter-keyword-words-in-names.md
- **Decision:**
  1. `gikh compile` runs the compiler in the caller's working directory, so relative paths in
     the arguments after `--` mean what the caller wrote. Its intermediate files stay in the
     temporary directory, and nothing may be left in the working directory.
  2. In a rewritten diagnostic, a quoted English word that is a keyword's English is replaced
     by that keyword's Yiddish word, **unless** the file's source map shows the file using that
     word as a name and never as a keyword (a `name` entry with that Mode C text, and no
     `keyword` entry with it). So `copy` in `[1].copy()` and `none` in `case none` stay as the
     compiler wrote them, while a keyword the message mentions but the file does not use
     (`'Type'`, `'#if'`) is still written in Yiddish, as the locked W04.5 tests expect. This
     adds one exception to step 3.2 of `docs/b-to-c.md` §6.3 (D-0030 item 5).
     *First version of this item, withdrawn the same day:* "replace only if the map has a
     `keyword` entry for the word". The test writer found that a locked W04.5 case contradicts
     it and did not write around it; that case is right (a message that suggests a keyword the
     file lacks should read in Yiddish), so the rule changed, not the test.
  Both are added as new locked tests in a new file, written before the code; no existing
  locked test is changed.
- **Alternatives:** for 2, limit the rule to reserved keywords (then a contextual keyword the
  file does use, such as `get`, stays English in messages); or decide by the position of each
  quoted word (messages do not give one). Known limit of the rule chosen: a keyword-spelled
  name that the message mentions but the file does not contain (a "did you mean 'copy'?"
  suggestion) is still written as the keyword's Yiddish word; and a word the file uses both as
  a keyword and as a name is replaced.
- **Why:** a message must not name a word that appears nowhere in the source. The reviewer
  showed `[1].copy()` reported as "has no member 'קאָפּירן'".

## D-0040 — W08 design: `scan`, `audit`, the lexicon subcommands, `to-hybrid`

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** design-w08 (claude-opus), accepted by orchestrator (claude-fable-5-2).
  **Tentative** where it answers a question that is the user's (`QUESTIONS.md` F1–F5).
- **Tasks:** tasks/0069-w08-design.md, tasks/0064-w07-implementation.md
- **Decision:** the design in `docs/tooling.md` and the test plan in `docs/w08-test-plan.md`.
  All 21 choices, each with alternatives and reason, are numbered in
  `evidence/W08/design-report.md` section 4 and accepted as written. The ones that shape the
  rest:
  1. **`gikh scan` reads the compiler's index store** that the project's own build wrote, and
     turns each used symbol into its Swift name path with symbol graphs cached per SDK. The
     store is read through a small C target that loads the toolchain's library at run time; no
     new package dependency (items 1–3). Xcode's and SwiftPM's stores of the same sources are
     identical. Without a build, `scan` falls back to names only.
  2. **Requirements a project implements count as uses** (`body`, `run()`, `id`), which is
     exactly the list of `requirement` fallbacks W07 must account for (item 5).
  3. **`scan --format yaml` is a valid selection file** for the wrapper generator, with each
     symbol's status in comments, so the hand-written symbol lists are replaced by the tool's
     output; `--format diff` is the change to the committed selection (item 7).
  4. **`gikh audit --compiled` reads the index store of the Mode C build**: a Yiddish name
     resolves to a wrapper, an English one to the framework, which is what remains uncovered
     (item 6).
  5. **Lexicon files are edited by minimal textual appends**, never re-serialized, because they
     are reviewed as diffs (item 9). `lexicon --add` adds a name to the project dictionary and
     rejects a collision in any of dictionaries 1, 2, 3, 5; `--scan` lists every Latin-letter
     word in the code of `.gikh` files; `--suggest` writes to suggested and candidates only
     (items 10–16).
  6. **`gikh to-hybrid`**, which no other document specified, is defined here (item 19).
- **What the experiments found that other waypoints must act on:** the wrapper generator's
  configuration (W07) has no group for the `ObjectiveC` and `Symbols` modules, which the
  examples use, and `CGPoint` is declared in CoreFoundation in this SDK; `Array.filter` is
  declared on an underscored protocol that neither tool reads (F4). The hand-written symbol
  lists of the CLI and SwiftUI examples had a few errors and many omissions (members listed
  without their declaring protocol, shortened signatures); every difference is accounted for
  in the report's E8.
- **Alternatives:** listed per item in the report, with the mechanisms that were tried and
  rejected (AST dumps, demangling, the API digester, the binary's undefined symbols).
- **Why:** the index store is written by every build path Gikh uses, needs no compiler
  arguments from Gikh, and is the only source that separates what the code spells from what
  the compiler adds.

## D-0041 — W06 design: English to Yiddish and back

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (choice 11 of `evidence/W06/design-report.md`, `/(` in string text rewritten as `\u{2F}(`, replaced by D-0144 item 6; the bare-regex half of that choice stands)
- **Date:** 2026-11-29
- **Decided by:** design-w06 (claude-opus), accepted by orchestrator (claude-fable-5-2).
  **Tentative** where it answers a question that is the user's (`QUESTIONS.md` G1–G6).
- **Tasks:** tasks/0068-w06-design.md, tasks/0075-modifier-detail-keywords-in-mode-c.md,
  tasks/0076-sense-choice-in-the-wrapper-selection.md, tasks/0077-translate-module-name-words.md,
  tasks/0078-prepare-example-apps-for-conversion.md, tasks/0042-bare-regex-in-to-mode-b.md,
  tasks/0052-string-equality-in-name-maps.md
- **Decision:** the design in `docs/a-to-b.md` and the test plan in `docs/w06-test-plan.md`. All
  31 choices, each with alternatives and reason, are numbered in
  `evidence/W06/design-report.md` section 4 and accepted as written. The ones that shape the
  rest:
  1. **Token replacement over the original text.** A→B is C→B plus names, and B→A is B→C plus
     names: whitespace, comments and strings are never rebuilt, which is what makes the round
     trip byte-exact (item 1).
  2. **String text is never changed** by A↔B (item 2). So for an example app to be Yiddish
     throughout and still convert back to its English original byte for byte, its English
     original must already hold the Yiddish text of its visible strings (G5).
  3. **Names are looked up in the dictionaries by name first, then word by word** (item 3).
     **A→B needs no compiler index** (item 6): by-name lookup settled every name in the five
     real apps.
  4. **A word with several senses is never chosen by the tool.** The name stays English with a
     warning that lists the senses, and a person adds one entry to the project's dictionary
     (`לעקסיקאן.yaml`), which chooses the sense for that name in the whole project (items 10,
     13; G2).
  5. **B→A uses the compiler's index only where one Yiddish word has two English readings**,
     reading the index store through the toolchain's own library, as W08's design also does
     (items 20–22); one shared C target serves both. Without a usable index it writes the
     first candidate and warns at every such spot (item 18; G4).
  6. **The word lexicon is compiled into the binary**, like the keyword and spelling tables, so
     the tool works in any project (item 23).
  7. **File names are kept** (`ContentView.swift` ↔ `ContentView.gikh`; item 25; G1).
- **What the prototype showed on the five real example apps** (42 files, 6,587 names; logs in
  `evidence/W06/apps/`): English → Yiddish → English gives **every file back byte for byte**.
  6,544 names translate; 36 are `$0`-style names; 7 stay English, all inside three module names
  whose words are missing (`parser`, `uniform`, `identifiers`, `kit`) plus `DEBUG`. The real
  lexicon has no Yiddish word with two English words, so B→A needed no index for any file.
- **What other waypoints must change** (report section 7):
  - **W04:** `private(set)` fails to compile, because the `set` inside it is written in Yiddish
    in Mode C. The detail of a declaration modifier must be written in English (task 0075). The
    apps have seven of these.
  - **W07:** the wrapper generator needs a way to choose a word's sense per selected symbol, or
    `Set`, `Binding.init(get:set:)` and every symbol with `open` or `reading` stay English
    (task 0076).
  - **Lexicon:** four words (task 0077).
  - **The example apps before conversion** (task 0078): Yiddish text in their visible strings;
    the one `#if DEBUG` block in the CLI app (G3); a project dictionary per app with its sense
    choices (eight entries in all).
- **Alternatives:** listed per item in the report.
- **Why:** the designer built the whole path as a prototype and ran it over the real apps and
  the real lexicon before writing the plan; every expected output in the plan comes from it.
- **Added when implemented (2026-11-29):** for item 1, `gikh compile` links the executable in
  its temporary directory and moves it to the `-o` path only when the compiler succeeds,
  creating that path's directory and replacing a file already there. A failed build therefore
  leaves no directory and no partial file behind. Check W04.7 was corrected by its author
  after its first real run (its expected listing had left out three files that its own library
  build writes); the two hash lists in `evidence/W04/` show the change.

## D-0042 — Lock change: the six spike `.gikh` files are written by `gikh fmt`

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from the W05 design (D-0035 item 8) and
  impl-w05's work (claude-opus)
- **Tasks:** tasks/0071-w05-implementation.md
- **Reviewed by:** reviewer-lockchg (claude-opus), independent; sign-off with no findings in
  `evidence/W00/review-10-d0042.md`, for the seven files with the SHA-256 values listed there. The
  reviewer ran `gikh fmt` on the originals itself and got the proposed files byte for byte
- **Locked paths changed:** `Spikes/plugin-hello/Sources/hello/main.gikh`,
  `Spikes/compile-hello/hello.gikh`, `Spikes/plugin-error/Sources/hello/main.gikh`,
  `Spikes/xcode-hello/Sources/hello.gikh`, `Spikes/xcode-error/Sources/error.gikh`,
  `Spikes/xcode-yiddish/Sources/אפליקאציע.gikh`, `Spikes/README.md`.
- **Decision:** from W05 the build plugin and `gikh compile` refuse a `.gikh` file that is not
  in build form (W05.6). The six spike files had no bidi markers, so every W01 check that
  builds one would fail with "this file is not in gikh fmt form". Each file is replaced by the
  output of `gikh fmt` on it, produced by the tool and not by hand. What changes in them:
  1. every code line gets its markers (RLM, RLI…PDI, LRI…PDI around Latin words, FSI…PDI
     around strings), as `docs/fmt-and-verify.md` specifies; line count and line order are
     unchanged, so the deliberate-error lines of W01.7 are the same lines;
  2. four identifiers that are spelling variants in today's lexicon are written in their
     official spelling (`נאמען` → `נאָמען`, `צאל` → `צאָל`, `״העלא־אפ` → `״העלא־אַפּ`,
     `״פעלער־אפ` → `״פעלער־אַפּ`), consistently within each file; string text and comments are
     untouched. No expected output and no check names any of them; the Xcode product name
     `״העלא־אפ` comes from `project.yml`, which does not change.
  `Spikes/README.md` gains one sentence saying the files are in fmt form.
- **Alternatives:** exempt `Spikes/` from the build-form check (two rules in one tool, and the
  spikes would stop exercising the real build path); format them without the spelling step
  (the files would then not be what `gikh fmt` writes).
- **Why:** a locked file changes only to fix a genuine bug in it; here the files stopped being
  valid input for the tool the checks run. The compiled programs differ only by the four
  renamed local names.
- **From the review (notes):** the three Xcode spikes print the "no rule to process file"
  warning, as they did before this change; they do not carry D-0031's target setting, and the
  W01 checks do not assert a warning-free build. `Spikes/README.md` still calls the words
  "throwaway placeholders", which stays true.

## D-0043 — Choices made while implementing W05

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** impl-w05 (claude-opus), accepted by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0071-w05-implementation.md, tasks/0070-w05-checks.md,
  tasks/0043-tolerant-lex-for-fmt.md
- **Decision:** the ten readings in `evidence/W05/implementation-report.md` section 5;
  `docs/fmt-and-verify.md` now states each. Three matter beyond W05:
  1. **C→B restores `#` + word keywords** (`#selector`, `#keyPath`, `#colorLiteral`,
     `#fileLiteral`, `#imageLiteral`). The parser reads each as a `#` token followed by a
     name, not as one keyword token, so the design's list of keyword token kinds (D-0035
     item 6) missed them: a correct Yiddish `#סעלעקטאָר(…)` failed its own round trip. The rule
     added: a `#` directly followed by a name, where `#` plus that name is a keyword row's
     English. Consequence: one of these keywords typed in Latin in Mode B is reported by
     `verify`, like any keyword typed in English.
  2. A lexing failure in C→B's final formatting step is reported through the existing
     `CToBError.slashes` case (the error enum is fixed by the tests; the case cannot be reached
     for Mode C that B→C wrote).
  3. The build-form check runs inside the shared path of `transpile-for-build` and `compile`,
     after the file is read and before the fallback tables are loaded.
  The other seven concern message positions, the handling of missing paths and duplicate
  arguments in `fmt` and `verify`, and an unloadable fallback file.
- **The W05 check scripts:** written before the implementation and validated against a mock;
  run for real against it; one (`W05.4`) corrected by its author, because a fixture that
  writes `#selector` in Latin cannot pass `verify` under the real keyword table (item 1); the
  corrected script asserts that `verify` rejects that file. The other six are byte-identical to
  what the implementer was given (`evidence/W05/check-scripts-before-implementation.sha256`,
  `check-scripts-after-real-run.sha256`). They were locked before the implementation was merged,
  as D-0032 did for W04.
- **Alternatives:** for 1, the design's literal list (breaks valid Yiddish code), or lexing Mode
  C again with the Mode B lexer (a larger change).
- **Why:** each is the smallest reading that passes the locked tests; item 1 was found by
  running the real keyword table, which the design's reference implementation had not used.

## D-0044 — Amendment to the W07 design: senses, two more modules, hidden protocols, the round trip

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 6 changed by D-0056 item 12)
- **Date:** 2026-11-29
- **Decided by:** design-w07 (claude-opus), accepted by orchestrator (claude-fable-5-2).
  **Tentative** throughout, as D-0033 (`QUESTIONS.md` D9–D12).
- **Tasks:** tasks/0076-sense-choice-in-the-wrapper-selection.md, tasks/0064-w07-implementation.md,
  tasks/0063-w07-locked-tests.md, tasks/0065-w07-checks.md
- **Decision:** the changes to `docs/bibliotek-generator.md` and `docs/w07-test-plan.md` listed in
  `evidence/W07/design-amendment-1.md`, with its twelve choices (section 3) accepted as written:
  1. **A sense is chosen per selected symbol**, by the lexicon's sense tag:
     `senses: {set: collection}` on an item of `bibliotek/selection.yaml`. It filters the word
     lookup for that symbol only. A choice that names an unknown sense, or a word the symbol
     does not have, fails generation; no choice for an ambiguous word leaves the symbol
     unwrapped, as before. The manifest's format does not change (items 1–5).
  2. **Two more wrapper modules**, for `ObjectiveC` and `Symbols`, which the examples use. The
     geometry types (`CGPoint`, `CGSize`, `CGRect`) are declared in CoreFoundation in this SDK,
     so their namespace is under Foundation (items 6, 7).
  3. **Members of a hidden protocol are wrapped on each type that conforms to it.**
     `Array.filter` is declared on the standard library's `_ArrayProtocol`; a wrapper written on
     `Array` compiles, resolves to the original and does not clash with the `Sequence` wrapper
     of the same Yiddish name (item 8; this answers F4).
  4. **Every English name B→C writes because of dictionary 5** (macros, selectors, `#Predicate`
     arguments) **gets a source-map entry of the existing kind `fallback`**, so C→B and
     `gikh verify` restore it with no new machinery (item 10).
  5. **The implicit import of the standard-library wrapper is a separate generated file** in
     each target (`_GikhImplicitImports.swift`, holding `@_exported import`), not a line in
     Mode C. Every placement inside the Mode C file either does not compile or breaks "Mode B
     line L is Mode C line L + 1" (item 11). This replaces D-0033 item 4's "adds an import to
     every Mode C file".
  6. ~~**W04's built-in fallback table is computed from the generator's manifest** (item 12).~~ (changed by D-0056 item 12)
- **What it asks of other waypoints:** W04's plugin and `gikh compile` write the implicit-imports
  file and reject a `.gikh` file of that name; B→C writes the `fallback` entries of item 4; the
  held W07 tests and check scripts are amended by their authors before they are locked (the
  amendment's section 5 is the list); W08's `scan` carries existing `senses` keys over.
- **Alternatives:** given per item in the amendment, with the measured results of each
  rejected placement of the import.
- **Why:** each point came from a later design (W05, W06, W08) finding something W07 must
  absorb, and each answer was compiled and run before it was written down.

## D-0045 — `gikh fmt` does not turn a word into a keyword by fixing its spelling

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w05's finding F1
  (`evidence/W05/review.md`). **Tentative**: this is a question about the language for the user
  (`QUESTIONS.md` E8).
- **Tasks:** tasks/0085-fmt-must-not-create-keywords.md
- **Decision:** 70 rows of the compiled spelling table have a keyword's Yiddish word as their
  official spelling; their variants are mostly the same word typed without its points (`שאפן`
  for `שאַפֿן`, which is `init`; `פאלש` for `false`; `גארנישט` for `nil`). Today `fmt` rewrites
  such a variant like any other, so a function a programmer named `שאפן` becomes the keyword
  `init` and the formatted file stops compiling, or worse, a reference silently becomes `false`
  or `nil`. From now on:
  1. `fmt`'s spelling step leaves a word alone when its official spelling is a keyword's word.
  2. `verify` reports each such word, with its position: it is a spelling variant of the
     keyword, to be written with the keyword's exact spelling if the keyword is meant, or in
     backticks if it is a name. `fmt` prints the same lines as warnings and still formats the
     rest of the file.
  3. A word in backticks is never reported or rewritten into a keyword.
  This costs convenience: a keyword typed without its points is no longer fixed silently; the
  programmer is told and fixes it.
- **Alternatives:** keep rewriting (formatting can change what a program means: the finding);
  rewrite only where the word stands in a keyword position (the lexer cannot know that for a
  word it does not recognise as a keyword, and guessing from a second parse is fragile); make
  B→C treat every variant of a keyword's word as that keyword (then builds and `fmt` agree,
  but B→C needs the spelling table, and a name spelled like an unpointed keyword can never be
  written without backticks: the user may prefer exactly this, see E8).
- **Why:** the design's first promise for `fmt` is that it never changes what the code means.
  Added as new locked tests in a new file before the code; if an existing locked test expects a
  keyword variant to be rewritten, that test is reported, not worked around.

## D-0046 — The detail of a declaration modifier is a keyword use (`private(set)`)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** impl-0075 (claude-opus), accepted by orchestrator (claude-fable-5-2); the rule
  itself comes from the W06 design (D-0041) and the W05 review (finding F2)
- **Tasks:** tasks/0075-modifier-detail-keywords-in-mode-c.md
- **Decision:** the parser reads the word inside `private(set)`, `unowned(unsafe)`,
  `nonisolated(nonsending)` and the like as an ordinary name, so B→C left the Yiddish word in
  place and the compiler rejected it. Now:
  1. When the detail of a declaration modifier is a keyword's Yiddish word, it is a keyword
     use: B→C writes the English word and records a `keyword` entry in the source map. The rule
     lives in the role analysis, so everything that asks "what are the names of this file" no
     longer sees such a detail as a name.
  2. C→B recognises the detail by its place in the syntax and writes the Yiddish word back,
     without using the map, so B→C→B stays byte-exact from a map holding only `module` and
     `fallback` entries, as the locked W05.3 test requires.
  3. Any keyword's word is accepted as a detail, not only the ones Swift allows there; the
     compiler remains the judge of validity. A word that is not a keyword's word stays a name.
  The rule is §3.4a of `docs/b-to-c.md` and is added to §5.3 of `docs/fmt-and-verify.md`.
- **Alternatives:** a special case in the Mode C writer only (the role analysis would still call
  the detail a name); restoring it in C→B through `keyword` map entries (contradicts the locked
  W05.3 test and D-0035 item 6).
- **Why:** ten modifier forms failed to compile from Yiddish, seven occurrences of
  `private(set)` in the example apps among them. 19 tests and check W04.9, written before the
  fix, cover every form; the check compiles and runs a program with four of them using the real
  keyword table.


## D-0047 — A project lexicon's words are spelled by the compiled spelling table (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), on a question from impl-w06 (claude-opus);
  tentative, to be revisited with the user after the first build
- **Tasks:** tasks/0087 (W06 implementation)
- **Decision:** `gikh to-yiddish` and `gikh to-english` always use the compiled spelling table,
  as `docs/a-to-b.md` §3.2 says. When a project lexicon given with `--lexicon` holds a word in
  a spelling the table lists as a variant (צאל for צאָל, פון for פֿון), the tool writes the
  official spelling in the Yiddish file and in its warnings, so `gikh verify` finds nothing.
  The project dictionary keeps the words as the lexicon spells them; B→A puts both sides
  through the same spelling before it compares, so round trips stay byte-exact. (Corrected
  after the W06 review, F6: this entry first said the dictionaries too are written in
  official spelling.)
  `--lexicon` does not bring its own spellings, and `verify` gets no `--lexicon` option.
  The W06 fixture lexicon is written without pointing; the two check scripts that expected the
  unpointed words in the output (W06.3's `prelude.swift`, W06.4's warning pattern) are
  corrected by their author before they are locked.
- **Alternatives:** the lexicon's spellings win over the table when `--lexicon` is given
  (then `verify` reports every such word, or needs the lexicon too, and a file's spelling
  depends on which lexicon produced it); rewriting the fixture lexicon in official spelling
  (also sound, more files change; may still be done at review).
- **Why:** Mode B has one spelling (design §2); a tool that writes a file `gikh fmt` would
  change is wrong by D-0035. The fixture, not the tool, was at odds with that.

## D-0048 — Lock change: one expected message in the W05 `verify` test, which D-0045 made wrong

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from impl-0085's finding (claude-opus)
- **Tasks:** tasks/0085-fmt-must-not-create-keywords.md
- **Reviewed by:** reviewer-d0048 (claude-opus), independent; sign-off in
  `evidence/W00/review-11-d0048.md` for the file with SHA-256
  `cb03f58439fafdde90d3e7fd9dd7ae4a5dc95d2f19cac9f6074f7f57afa7d1f3`
- **Locked paths changed:** `Tests/GikhCoreTests/W05_4_Verify.swift`.
- **Decision:** the fixture `Tests/Fixtures/W05/verify/variant.gikh` has on its second line
  `װעקסל`, a variant of `וועקסל`, which is the word of the keyword `switch` in the W05 test
  lexicon. The locked W05.4 test expected `verify` to report it with the ordinary message
  (`non-official spelling …`). D-0045 and its locked tests (W05.9) require the keyword-variant
  message for exactly this case, so no implementation could pass both without treating one
  fixture specially. Two lines of the test change: the expected message of that one problem,
  in the table and in the assertion that compares the table with the plan's words. Its line,
  column, kind, the number of problems and every other assertion are unchanged; the test still
  fails if the word is not reported, is reported elsewhere, or gets the ordinary message. The
  matching row of `docs/w05-test-plan.md` is corrected with it.
- **Alternatives:** change the fixture to a word that is no keyword's variant (also a locked
  file, and the test would lose its only keyword variant); keep the ordinary message whenever
  the test lexicon is in use (special-casing, forbidden).
- **Why:** a locked file changes only to fix a genuine defect in it. The expectation was
  correct when written and became wrong by a later recorded decision, as D-0045 foresaw ("if
  an existing locked test expects a keyword variant to be rewritten, that test is reported,
  not worked around"). The implementer reported it and did not touch the test.

## D-0049 — D-0045 also holds for the `#` keywords (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from impl-0085's report (claude-opus);
  tentative with D-0045 (`QUESTIONS.md` E8)
- **Tasks:** tasks/0088-fmt-hash-keywords.md
- **Decision:** D-0045's rule compares one word with a keyword's whole Yiddish text, so it
  misses the keywords written with `#`, whose text includes the `#` and may be several words
  joined by a maqaf (`#available`, `#selector`, `#colorLiteral`). `fmt` can still turn
  `#פאראן` into `#available`. The rule is extended: when the name after a `#` would, with its
  variants rewritten, be exactly a `#` keyword's text, `fmt` leaves the whole name as written
  and warns, and `verify` reports it. Not yet implemented; task 0088, tests first.
- **Alternatives:** never rewrite spelling after a `#` (then a macro's name written with a
  variant is never fixed, though a macro's name is an ordinary name); leave it (the hole
  D-0045 closed stays open for eight words).
- **Why:** the same promise as D-0045: formatting never changes what the code means. It is
  less urgent than D-0045 was, because a name after `#` that is not a keyword is a macro's
  name, and a macro named exactly like an unpointed `#` keyword is unlikely; so it is its own
  task and does not hold up W06.

## D-0050 — Lock change: check W05.4 takes a spelling row that is no keyword's variant

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2); fix prepared by checks-w05 (claude-sonnet),
  the script's author
- **Tasks:** tasks/0085-fmt-must-not-create-keywords.md
- **Reviewed by:** reviewer-d0048 (claude-opus), independent; sign-off in
  `evidence/W00/review-12-d0050.md` for the file with SHA-256
  `38aa4bddadf2b6a26d0e82f9b2495d834f619c348c06f1f35125abd3d72e5308`
- **Locked paths changed:** `scripts/checks/W05.4.sh`.
- **Decision:** the check's "real variant" step proves that `gikh verify` reports a
  non-official spelling from the real lexicon with the ordinary message. It took row 0 of the
  compiled spelling table, `מיטטיפ` → `מיטטיפּ`, which is the word of the keyword
  `associatedtype`; since D-0045 `verify` rightly gives such a word the keyword-variant
  message, and the check failed at `4ad0e40` (`evidence/W05/check-non-gui-4ad0e40.log`). The
  step now takes the first row whose official spelling is the Yiddish word of no row of the
  compiled keyword table (today `טיפ` → `טיפּ`), and fails if that table cannot be read or no
  such row exists. What it expects (the ordinary message at 1:7, exit status 1, one problem)
  and every other step are unchanged. Review 11 (D-0048) had judged this step unaffected; that
  was a mistake, found by the first check run on the merged tree and corrected in review 12.
- **Alternatives:** accept either message (weakens the check); a fixed word (breaks when the
  lexicon changes); expect the keyword message for keyword rows (check W05.9 does that).
- **Why:** a locked file changes only to fix a genuine defect in it: the row choice depended on
  an accident of the table's order, which a later decision turned into a failure. If task 0088
  widens the keyword rule, this filter widens with it; otherwise the step fails loudly.

## D-0051 — A↔B never makes or reads a keyword through a spelling change; no dictionary entry for an operator

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w06's findings F1, F2 and F4
  (`evidence/W06/review.md`); items 1–5 follow D-0045 and are tentative with it
  (`QUESTIONS.md` E8)
- **Tasks:** tasks/0089-a-b-must-not-create-keywords.md, tasks/0090-to-yiddish-fails-on-operators.md
- **Decision:** W06 was written beside task 0085 and does not know D-0045: `gikh to-english`
  writes `func init()` for a Mode B function named `שאפן`, `gikh to-yiddish` of a Mode B file
  rewrites that name into the keyword, and with a project lexicon of unpointed words A→B
  writes `init`, `false` and `nil` while `verify` passes. From now on:
  1. A→B's keyword-collision test compares the Yiddish name as `fmt` will write it with the
     keyword table; a name whose written form would be a keyword's word, or a variant of one,
     stays English with the `keywordCollision` warning.
  2. A→B's last step, and `to-yiddish` given a Mode B file, format with the keyword-aware
     formatter and print its keyword-variant warnings as `gikh fmt` does.
  3. B→A's first step uses the keyword-aware formatter: a keyword's variant stays as written,
     is read as the name the build compiles, and is warned about as `verify` does.
  4. A lexicon word or dictionary entry is never respelled onto a keyword's word when B→A
     compares names.
  5. Locked tests cover this with a spelling table that holds a keyword's variant; until now
     no locked test ran the respelling path at all.
  6. A→B asks for no project dictionary entry for an operator (`==`, `+`), nor for a name it
     left exactly as written (a non-ASCII Mode A name): neither can be written as an entry, and
     neither needs one. Today either makes `gikh to-yiddish` exit 1 on every run.
- **Alternatives:** for 1–4, make B→C read every variant of a keyword's word as the keyword
  (the alternative D-0045 already lists for the user, E8); for 6, extend the dictionary's
  signature syntax to operators (nothing would use it).
- **Why:** one rule for the whole tool: a spelling change never changes what a program means.
  W06 counts as done only with items 1–5 (the reviewer's must-fix). Tests first, as for 0085.

## D-0052 — W06 implementation choices accepted

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** impl-w06 (claude-opus), accepted by orchestrator (claude-fable-5-2) after the
  independent review (`evidence/W06/review.md`, F3)
- **Tasks:** tasks/0087-w06-implementation.md
- **Decision:** the thirteen choices of `evidence/W06/implementation-report.md` §5, also
  `docs/a-to-b.md` §11, stand, with two changes from the review. In short: (1) the command
  line always uses the compiled spelling table (D-0047; changed by D-0051 items 1–4);
  (2) a keyword reading of a word is used only when the word has no other reading; (3)
  dictionary-3 entries are made for functions, initializers, types, properties and enum
  cases (changed by D-0051 item 6); (4) appending nothing to no file gives the header;
  (5) a keyword token the table does not spell is copied, with a warning when the table has
  the spelling but no row; (6) a non-ASCII Mode A name is kept and warned about; (7) how B→A
  groups a use with its declaration, and how the index's answer is matched to a dictionary
  namespace; (8) the `.gikh` path in a map matches exactly or after resolving symbolic links;
  (9) the summary line and how additions are printed without `--project`; (10) `to-hybrid`
  always needs `-o`; (11) `to-yiddish` of one Mode C file without options behaves as in W05;
  (12) the index store library is loaded from C (`dlopen`), one loader for W06 and W08;
  (13) the position of a slash error is in the rewritten text, a warning's in the input.
- **Alternatives:** given per item in the report.
- **Why:** none contradicts the design; the reviewer found nothing hard-coded for a fixture and
  asked only that they be recorded. Items 1 and 6 are the ones for the user to look at.

## D-0053 — A→B writes a translated name in official spelling, also inside a compound (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** impl-w06 (claude-opus), accepted by orchestrator (claude-fable-5-2); tentative
  with D-0045 (`QUESTIONS.md` E8)
- **Tasks:** tasks/0089-a-b-must-not-create-keywords.md
- **Decision:** D-0045 makes `fmt` leave a keyword's variant as written wherever it stands,
  also as one word of a compound name, where it could never be read as a keyword (`אפן` in
  `איז־אפן`; `אָפֿן` is `open`). `verify` then reports it. A→B therefore does not rely on `fmt`
  for the names it translates: once a whole name is known not to collide with a keyword
  (D-0051 item 1), A→B writes each of its words in official spelling itself. B→A looks a word
  or a dictionary entry up under both spellings (as keyword-aware `fmt` leaves it, and
  official), so both a whole name written as a variant and the same word inside a compound are
  read. Further: the command line prints A→B's keyword-variant lines with the output file's
  path (their positions are in the output) and B→A's with the input path.
  Unchanged: in a Mode B file a person wrote, `fmt` and `verify` keep and report a keyword's
  variant inside a compound too. Whether `fmt` should fix those (it safely could) is part of E8.
- **Alternatives:** leave the compound's word as `fmt` does (then the tool's own output fails
  `verify`: check W06.2 showed it on the real lexicon).
- **Why:** the tool's output must pass the tool's own `verify`; the official spelling inside a
  compound changes no meaning.

## D-0054 — A project lexicon whose words become one word after respelling is refused (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w06's finding R2
  (`evidence/W06/review-2.md`); tentative, a question about project lexicons for the user
- **Tasks:** tasks/0102-lexicon-words-merged-by-respelling.md
- **Decision:** since D-0047 a project lexicon's words are written in the official spelling.
  Two entries with different words can then end as the same written word (`שאפן` "create" is
  respelled onto `שאַפֿן`, another entry's word), two English names become one Yiddish name, and
  `gikh to-english` returns one of them for both without a warning. `gikh to-yiddish` and
  `gikh to-english` therefore check a `--lexicon` after respelling by the rules the lexicon
  loader already applies to the words as written (one written word, one English word per
  sense), and refuse it with exit status 1 and a message naming both entries. Not yet built;
  tests first.
- **Alternatives:** warn and go on (the round trip is then knowingly wrong); keep the first
  entry (silent, as today).
- **Why:** a conversion that cannot be undone must not happen silently; the real lexicon is
  already checked this way when it is loaded.

## D-0055 — Lock change: three `Package.resolved` files gain the swift-argument-parser pin

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from impl-w07's finding (claude-opus)
- **Tasks:** tasks/0064-w07-implementation.md
- **Reviewed by:** reviewer-d0048 (claude-opus), independent; sign-off in
  `evidence/W00/review-13-d0055.md` for the three files with the SHA-256 values listed there
- **Locked paths changed:** `Spikes/plugin-hello/Package.resolved`,
  `Spikes/plugin-error/Package.resolved`,
  `Tests/Fixtures/W04/builds/hello-package/Package.resolved`.
- **Decision:** ביבליאָטעק is part of the root package, and its wrapper module for
  ArgumentParser depends on that product, so the root package gains
  `swift-argument-parser`, pinned exactly at 1.8.2 by URL (`docs/bibliotek-generator.md` §3.3,
  §8.3). The three fixtures are packages that depend on the root by path; SwiftPM rewrites
  their `Package.resolved` with the new pin, and check W01.4, which requires a build to leave
  the tree unchanged, fails with the old files. Each file gains exactly that one pin (nine
  lines) and nothing else. This is the rule D-0019 item 1 already set: when the root's
  dependencies change, these files are regenerated. The reviewer reproduced the rewrite on a
  scratch copy, twice, byte-identical to the proposed files, and confirmed the pinned revision
  is the official tag.
- **Alternatives:** ביבליאָטעק in a package of its own (against the design, W00.1 and W07.2;
  the apps would need a second dependency); the ArgumentParser wrapper alone in another package
  (splits the umbrella module); no ArgumentParser group (the command-line example loses its
  Yiddish names).
- **Why:** a locked file changes only to fix a genuine defect in it; these lockfiles are
  derived from the root manifest and became stale when it changed. **Open, for the user later:**
  every new dependency of the root package now needs this lock change. A fixture's
  `Package.resolved` could instead be treated as derived (generated and checked for freshness
  like the compiled tables, or not tracked); that changes the lock verifier or the "tree
  unchanged" checks and needs its own decision.

## D-0056 — W07 implementation choices accepted

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** impl-w07 (claude-opus), accepted by orchestrator (claude-fable-5-2); the
  independent review of W07 is still to come and may reopen any of them
- **Tasks:** tasks/0064-w07-implementation.md
- **Decision:** the eighteen choices of `evidence/W07/implementation-report.md` §7, written out in
  `docs/bibliotek-generator.md` §18, stand. In short:
  1. A declaration the interface parser cannot read makes that one member unsupported; a
     parse problem anywhere else stops generation.
  2. Of an `#if` in an interface, the generator reads the clause the building compiler takes.
  3. A symbol that several interfaces of a module declare (the Clang interface and its Swift
     overlay) is wrapped once, recognised by its shape.
  4. Attributes on types are not checked against the member lists; a type alias copies
     `@available`.
  5. `weak`, `unowned`, `lazy`, `indirect` and `nonisolated(unsafe)` are dropped on a wrapper;
     a restricted setter makes the wrapper read-only; an unknown modifier makes the member
     unsupported.
  6. `@available(swift, deprecated:)` at or below Swift 6 becomes plain `deprecated`.
  7. `SwiftUICore` is never imported (the compiler forbids it); a wrapper imports another
     group through that group's first module.
  8. SwiftUI's overloads that need a constant range are unsupported.
  9. A parameter named like a reserved word is written in backticks.
  10. A new reason for leaving a symbol unwrapped, `keyword-word`: a wrapper is never given a
      name that is a keyword's Yiddish word or a variant of one (D-0045). None occurs today.
      Fallback task 0103.
  11. Result builders and property wrappers on a declaration are dropped on its wrapper;
      `@warn_unqualified_access` is copied.
  12. The built-in fallback table stays empty, as a locked W04 test requires; the library's
      requirement fallbacks are compiled in beside it and merged in front of a project's own
      file, which may repeat them. The design said the built-in table would hold them.
  13. The line format of `gikh bridge --missing-words`.
  14. The order of `--verify-dictionary`, and which module `--diff` reads without `--module`.
  15. With `--lexicon`, A↔B uses no ביבליאָטעק dictionaries (2 and 5): a project lexicon
      stands for a different vocabulary. Found by checks W06.2 to W06.4.
  16. A new command, `gikh implicit-imports <file>`, which the build plugin runs to write
      `_GikhImplicitImports.swift` (D-0044).
  17. In dictionary 5, the arguments of `Attribute(_:)`, `Query(sort:)` and
      `Relationship(deleteRule:inverse:)` stay English (the macros read them as syntax), and
      `@main` is an entry.
  18. `Symbols.BounceSymbolEffect` joins the selection.
  Also from the report: the ArgumentParser dependency is a URL pin (D-0055), and the nine
  fallback classes each have a task (0092 to 0100).
- **Alternatives:** given per item in the report.
- **Why:** each was forced by the real SDK or by a locked test, and none adds behaviour to the
  library, which stays renames only. Items 12 and 15 change what the design said and are the
  ones for the user to look at.

## D-0057 — A wrapper never changes how an existing call is resolved (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 1 replaced by D-0061 item 2)
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w07's findings F2, F3, F4 and
  F1 (`evidence/W07/review.md`); item 1 is tentative and for the user: it uses an attribute
  whose name begins with an underscore
- **Tasks:** tasks/0105-w07-review-must-fix.md
- **Decision:** "renames only" also means that importing ביבליאָטעק changes nothing for code
  that does not use a Yiddish name. As built, it does: `Text("a")` no longer compiles.
  1. ~~Every forwarding wrapper (function, initializer, subscript, property) is declared~~
     ~~`@_disfavoredOverload`, so that where a call fits both the original and its wrapper the~~
     ~~compiler takes the original; a call that writes a Yiddish name or label fits only the~~
     ~~wrapper. Where the original itself is disfavored, or where this does not settle a call,~~
     ~~the wrapper is not generated and the symbol gets the reason `unsupported-feature`.~~ (replaced by D-0061 item 2)
  2. A symbol that two interfaces of a module declare is one symbol also when the two differ
     only in an ownership word (`__shared`, `__owned`, `borrowing`, `consuming` on a
     parameter); the generator refuses to write the same wrapper twice, and deriving
     dictionary 2 refuses a repeated declaration.
  3. A wrapper is as mutable as its original: when the original can be assigned through
     (`set`, `_modify`, `modify`, an unsafe mutable address), the wrapper forwards `set`.
  4. A type the examples name through a protocol's member alias
     (`FileDocument.ReadConfiguration`, `NSViewRepresentable.Context`) is wrapped where a type
     alias can express it, or else has a fallback class and task.
  5. A check compiles real calls through the built library; until now no check called a
     wrapper.
- **Alternatives:** for 1, generate no wrapper whenever a call can be written without a
  Yiddish label (then those labels have no Yiddish form at all); give every such wrapper a
  different Yiddish base name (impossible for `init`); for 3, leave such members unwrapped.
- **Why:** the design's rule for the library is that it adds names and nothing else. The
  reviewer measured 158 compile errors in the five example apps' Mode C, 26 of them caused by
  these defects, and showed that any SwiftUI view stops compiling once the library is imported.

## D-0058 — A static wrapper in a class extension forwards through the type's name, not `Self`

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from tests-w07's finding while writing the
  tests of task 0105 (`evidence/W07/0105-tests-report.md`)
- **Tasks:** tasks/0105-w07-review-must-fix.md
- **Decision:** the design says a static member's wrapper forwards with `Self.<member>`
  (`docs/bibliotek-generator.md` §7.3). For a static member of a class, a `@_transparent`
  wrapper whose body reads `Self.<member>` crashes the Swift 6.4.2 compiler as soon as it is
  called (`NSColor.דורכזיכטיק`, `FileManager.default`; 16 wrappers today), also in a module of
  two lines outside this project. The generator therefore writes the receiver as the
  module-qualified type (`AppKit.NSColor.clear`) for static members of classes. Structs, enums
  and protocols keep `Self`. The form check accepts both receivers. Check W07.8 calls such
  wrappers.
- **Alternatives:** drop `@_transparent` on these wrappers (then a call is a real call, no
  longer a pure rename at run time); leave the 16 unwrapped.
- **Why:** a wrapper that cannot be called is worse than none. For a final use the type's name
  and `Self` mean the same; for a subclass, `Self.clear` and `NSColor.clear` could differ only
  if a subclass overrode the class member, which a forwarding rename need not follow: the
  wrapper is declared on the base class and names the base class's member. Recorded as a known
  limit for the user.

## D-0059 — Lock change: `@_disfavoredOverload` in two expected wrapper files and one test; check W07.8's sweep corrected

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 2 reverted by D-0062 item 2; item 3's new step replaced by D-0062 item 3; item 1's placement holds only where D-0061 item 2 puts the attribute)
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2); prepared by tests-w07 (claude-opus), the
  author of all four files
- **Tasks:** tasks/0105-w07-review-must-fix.md
- **Reviewed by:** reviewer-d0048 (claude-opus), independent; sign-off in
  `evidence/W00/review-14-d0059.md` (both parts) for the four files with the SHA-256 values
  listed there
- **Locked paths changed:** `Tests/Fixtures/W07/expected/״קיט/״קיט.swift`,
  `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift`,
  `Tests/GikhCoreTests/W07_4_Senses.swift`, `scripts/checks/W07.8.sh`.
- **Decision:**
  1. **Where the attribute stands.** D-0057 item 1 puts `@_disfavoredOverload` on every
     forwarding wrapper. It is written first on the wrapper's declaration line, before
     `@_transparent public` or `public`, after any attribute lines copied from the original,
     exactly once, and on no other line. This placement is what the locked `W07_8_` tests and
     step 4 of check W07.8 enforce.
  2. ~~**The expected files.** Six locked W07 tests compare the generator's output byte for~~
     ~~byte with two expected wrapper files that had no attribute; no generator could satisfy~~
     ~~them and D-0057. Seventeen lines change (13, 2, and the 2 lines of `W07_4_Senses.swift`~~
     ~~that look a wrapper line up by its text); each only gains the prefix. No line is added or~~
     ~~removed and no assertion changes; the tests now also pin the attribute.~~ (reverted by D-0062 item 2)
  3. **Check W07.8.** Its sweep for label-free initializer calls looked for lines beginning
     `@_transparent public … init`; with the placement of item 1 it matched nothing and passed
     having tested nothing (found by the reviewer; the script had been locked an hour earlier,
     before anyone asked whether it survives the fix it checks). The pattern accepts the
     prefix; the sweep fails below 50 wrappers considered or 6 calls synthesised (87 and 11
     today). ~~A new step requires the attribute, placed as in item 1, on every forwarding~~
     ~~declaration of the generated library (719 today, counted the same by the reviewer's own~~
     ~~scanner) and refuses a wrapper of an original that is itself disfavored.~~ (replaced by D-0062 item 3) Every other
     step is byte-identical.
- **Alternatives:** the attribute on a line of its own (four locked test files change instead
  of one); a generator switch that omits the attribute under test (special-casing).
- **Why:** a locked file changes only to fix a genuine defect in it: the expected files became
  wrong by a later recorded decision, and the sweep was written for a placement that was then
  decided otherwise. **Left open by the review, in task 0106:** the refusal of wrappers of
  disfavored originals does not read computed properties (three such wrappers pass that one
  cross-check today), and the new step has no minimum on its own counts.

## D-0060 — A disfavored original stays English until the user decides how it gets a Yiddish form (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (its 84 symbols narrowed to 22 by D-0061 item 2, see D-0065; they are recorded in the manifest since D-0084 item 3)
- **Date:** 2026-11-29
- **Decided by:** orchestrator (claude-fable-5-2), from impl-w07's report on task 0105; a
  question for the user (`QUESTIONS.md` H7)
- **Tasks:** tasks/0107-fallback-disfavored-original.md
- **Decision:** D-0057 item 1 does not wrap an original that is itself
  `@_disfavoredOverload` (84 symbols): a wrapper of it would tie with it, and the attribute has
  only one level. The price was not seen when D-0057 was written: SwiftUI marks most of its
  overloads that take a title as a `String` this way, so `Label(title, systemImage:)`,
  `Button(title, systemImage:)`, `Toggle(title, isOn:)` and `navigationTitle(title)` with a
  `String` variable have no Yiddish call. (With a string literal the call takes the
  localized-key overload, which is wrapped.) For now these symbols are a fallback class of
  their own, `disfavored-original` in spirit though recorded under `unsupported-feature`, with
  task 0107: such a call cannot be written in Yiddish yet, and the example apps show 19 compile
  errors from it. Also accepted from the same report: an initializer or subscript whose labels
  are all `_` keeps the reason `no-rename-needed` even when disfavored; the derivation tells
  repeated declarations apart by their extension's `where` clause too; `ViewModifier.Content`
  joins the selection; the class-static receiver is written `Module.Type.`.
- **Alternatives:** wrap such an original under a different Yiddish base name (possible for
  functions, impossible for `init`); have B→C write the call in English when the index says the
  argument is a `String` (needs a build; W08's index reader could serve); keep wrapping them
  and accept ambiguous calls (rejected: D-0057).
- **Why:** importing the library must not break code that compiles without it; that outranks
  having a Yiddish form for every overload. Which of the alternatives gives these calls a
  Yiddish form is a question about the language's surface, so the user decides.

## D-0061 — A wrapper mirrors its original: language mode, and "disfavored" only where needed (tentative; replaces D-0057 item 1)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 2 amended by D-0084 item 5 and narrowed for `@autoclosure` by D-0074 item 4; item 1's "every framework today except ObjectiveC" corrected by D-0062 item 4)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w07's second review
  (`evidence/W07/review-2.md`, G1 and G2); tentative with D-0057, question H7
- **Tasks:** tasks/0108-w07-review-2.md, tasks/0107-fallback-disfavored-original.md
- **Decision:**
  1. **Language mode.** A wrapper module is built in the language mode of the framework
     interface it wraps ~~(mode 5 for every framework today except ObjectiveC)~~ (corrected by D-0062 item 4), set per target in
     `Package.swift` by the generator's manifest. Built in Swift 6 mode, a wrapper's parameter
     of type `@MainActor () -> Void` demanded a Sendable closure where the original does not,
     so a Yiddish call refused what the English call accepts.
  2. **Which wrappers are disfavored.** D-0057 item 1 said: every wrapper, and no wrapper for
     an original that is itself disfavored. The reviewer showed both halves are too broad. A
     wrapper is declared `@_disfavoredOverload` exactly when (a) its original is, or (b) an
     English call could reach the wrapper: it has the original's base name and can be called
     without writing a Yiddish label (initializers and subscripts whose labelled parameters
     all have defaults or are trailing closures). Otherwise it carries no such attribute, so
     that among Yiddish overloads the compiler ranks as it does among the English ones (a
     string literal takes the localized-key overload, a `String` value the other). An
     original that is itself disfavored AND reachable without a Yiddish label (22 today:
     `Button(t) { }`, `Section(t) { }` and the like) is still not wrapped; its unlabelled
     Yiddish form already works without a wrapper, only its labelled form has none (task
     0107). The other 62 disfavored originals get wrappers again.
  3. Check W07.8 gains a step that compiles real English code with and without the library
     and requires the compiler to pick the same declarations.
- **Alternatives:** for 1, `@preconcurrency` on each wrapper (works too; more text, and
  mirrors less exactly); for 2, D-0057 item 1 as it was (84 symbols without a Yiddish form, 17
  to 19 compile errors in the example apps), or every wrapper disfavored including those of
  disfavored originals (a Yiddish call with a literal then silently loses localization).
- **Why:** renames only: a Yiddish call must accept, and mean, exactly what its English call
  does. The reviewer compared 36,507 resolved declarations of the five apps' English sources
  with and without the library (identical) and probed the mirror rule in a separate module.
  Attributes whose names begin with an underscore remain the mechanism; that is for the user.

## D-0062 — Lock change: the mirror rule (D-0061) in one test, two expected wrapper files, a test line pair, and check W07.8

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2); prepared by tests-w07 (claude-opus), the
  author of all six files
- **Tasks:** tasks/0108-w07-review-2.md
- **Reviewed by:** reviewer-d0048 (claude-opus), independent; sign-off in
  `evidence/W00/review-15-d0062.md` (both parts) for the six files with the SHA-256 values
  listed there
- **Locked paths changed:** `Tests/GikhCoreTests/W07_8_Disfavored.swift`,
  `Tests/Fixtures/W07/expected/״קיט/״קיט.swift`,
  `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift`,
  `Tests/GikhCoreTests/W07_4_Senses.swift`, `scripts/checks/W07.8.sh`,
  `Spikes/bibliotek-calls/README.md`.
- **Decision:** D-0061 replaced "every wrapper is disfavored" by the mirror rule one day after
  D-0059 had locked the first rule in.
  1. `W07_8_Disfavored.swift`: the three expectations D-0061 contradicts now state the mirror
     rule; one test is renamed. Nothing else in it changes.
  2. The two expected wrapper files and the two lines of `W07_4_Senses.swift` return exactly
     to their bytes before D-0059: none of their wrappers has a disfavored original or can be
     called without a Yiddish label, so none carries the attribute (the reviewer checked each
     against the fixtures' interfaces).
  3. Check W07.8: step 4 asserts the mirror rule over the real generated library with its own
     scanner, computed properties included: the attribute on exactly the wrappers of
     disfavored originals (62 required) and the wrappers an English call could reach, on no
     other; no wrapper of an original that is both. A new step compiles the closure call of
     the second review (G1) and reads the compiler's own record of which overload fourteen
     calls took. Another compiles English code with and without the library and requires the
     same declarations to be picked: a sample committed with the fixture always, the five
     example apps when their English sources are there (at least 1,000 references each; an
     evidence run fails without them). The sweep's parameter reader no longer takes the `>` of
     `->` for a closing bracket (it had counted 65 wrappers where there are 62); a parameter
     list it cannot read is a failure. Review 14's two open points are closed by this.
  4. **What the rule's words mean** (asked for by the reviewer): "can be called without
     writing a Yiddish label" reads a trailing closure as the last parameter only; variadic
     parameters and Swift's forward scan of several trailing closures are not modelled (no
     such wrapper exists today; one would fail the check, not pass it). ArgumentParser's
     interface is in language mode 6, so its wrapper module stays in mode 6 like ObjectiveC's:
     D-0061's "every framework but ObjectiveC" was loose wording. **Known cost:** in two SwiftUI
     expressions of the example apps that already contain an error (a member with no wrapper),
     the compiler now gives up ("unable to type-check in reasonable time") instead of naming
     the missing member; with the member written in English both type-check.
- **Alternatives:** keep D-0059's files and make the generator special-case them (forbidden);
  exact counts of both classes derived from the interfaces (they pick up `#if` duplicates and
  deprecated overloads; the floor of 62 guards completeness instead).
- **Why:** a locked file changes only to fix a genuine defect in it; these expectations were
  right for D-0057 and are wrong for the rule that replaced it. The corrections the reviewer
  asked for were made before the change was applied, not after.

## D-0063 — Lock change: check W07.5 reads every name the apps' symbol lists use; check W07.2 checks the language modes

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2); prepared by checks-w07 (claude-sonnet), the
  author of both scripts
- **Tasks:** tasks/0106-w07-review-should-fix.md
- **Reviewed by:** reviewer-d0048 (claude-opus), independent; `evidence/W00/review-16-d0063.md`
  (three rounds; the last ends `VERDICT: APPLY`)
- **Locked paths changed:** `scripts/checks/W07.5.sh` (SHA-256 `82c6e1ef…` → `81e3ce8a…`),
  `scripts/checks/W07.2.sh` (`35a6ca59…` → `7b447799…`)
- **Decision:**
  - `W07.5.sh` step 2 compared the names in each app's `SYMBOLS.md` with the selection but
    skipped 45 backticked spans that hold a member call. It now reads the type part of those
    spans, and keeps qualified names apart instead of pooling them.
  - `W07.2.sh` gains the check of D-0061 item 1: each wrapper target's language mode in
    `Package.swift`, in the manifest and in `bibliotek/config.yaml` agree.
  - Neither script loses a check.
- **Why:** the skipped spans hid four framework types the apps use and the selection lacks:
  `SwiftUI.Angle`, `Charts.AxisMarkValues`, `Charts.MarkDimension`,
  `Charts.AnnotationOverflowResolution.Strategy`. They also hid a wrong name in the charts
  app's symbol list (`OverflowResolution`, corrected to `AnnotationOverflowResolution`; the
  reviewer confirmed the name against the SDK interface). A check that passes while the
  selection is short is worse than one that fails.
- **Known consequence:** from this commit W07.5 fails until `bibliotek/selection.yaml` holds
  the four types and the library is regenerated. That is done with the merge of the
  translator's words after W08 delivers; `w07-done` waits for it.
- **Known limit:** nine prose and path spans (such as `USAGE:`, `Sources/`,
  `AllCases.Index == Int`) are deliberately not read, because reading them gave five false
  alarms. The reviewer checked all nine: they hide no type today. A future span of the form
  `Type: Other` or `A == B` naming a type mentioned nowhere else would not be read.
- **Not in the repository:** `.mode-a/` is ignored by git, so the corrected
  `.mode-a/charts/SYMBOLS.md` exists only in this checkout, like the rest of the originals
  until W09 commits them.

## D-0064 — W08 design brought up to W06 and W07; `gikh lexicon --add` keeps the word as written (tentative for the last item)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 4 withdrawn by D-0077)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), from tests-w08's report
  (`evidence/W08/tests-update-report.md` §6) on bringing the held W08 tests up to the head
- **Tasks:** tasks/0074-w08-locked-tests.md, the W08 implementation
- **Decision:** the W08 design (`docs/tooling.md`, D-0040) was written before W06 and W07.
  1. `keyword-word` (D-0056 item 10) joins the manifest reasons `gikh scan` and `gikh audit`
     know: untranslated, with the manifest's words.
  2. `gikh scan --format yaml --selection <file>` carries the `senses` of the selection over
     onto the lines it writes, as `, senses: {<key>: <tag>, …}` after the `english:` value
     (keys sorted), so that regenerating the selection does not lose the seven sense choices
     (task 0076); without `--selection` nothing is carried; `--format diff` compares namespace
     and signature only. The API is `ScanReport.yamlText(selection:)`.
  3. The fixture package of check W08.3's build step uses a copy of the wrapper whose name is
     spelled as `gikh fmt` writes it (`אַדרעס`), not the plan's unpointed one.
  4. ~~(Tentative; for the user with F1.) `gikh lexicon --add <english> <yiddish>` stores the~~
     ~~Yiddish as written, after normalization, as D-0047 says of project dictionaries, and~~
     ~~prints a note when the spelling table would write the word differently in Mode B. It~~
     ~~refuses the word when adding it would merge two entries after respelling (D-0054).~~ (withdrawn by D-0077)
  5. W06's `CompilerIndexOccurrence` and W08's `IndexOccurrence` stay two public types over
     the one internal reader (`IndexStoreLibrary`), as W06 left them; task 0079's "one reader"
     is met at that level.
  The W08 tests were changed by their author to match, before they were locked: 95 test
  functions (88 as first written, 3 new, 4 for item 2).
- **Alternatives:** for 4, respell the word on entry (then the file no longer holds what the
  user typed) or refuse a non-official spelling (stricter than D-0047 is anywhere else).
- **Why:** tests written ahead of two waypoints must be made true again before they are
  locked, not after; each change is listed with its reason in the author's report.

## D-0065 — Overloads that a call can confuse are wrapped together or not at all (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (the open point, error or warning, settled by D-0084 item 4; "reports the family as incomplete" replaced by D-0084 items 1 to 3: completed, withheld together, or recorded)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), from reviewer-w07's third review
  (`evidence/W07/review-3.md`, H1 and H3); tentative, for the user with H7
- **Tasks:** tasks/0110-yiddish-call-takes-a-sibling-overload.md,
  tasks/0107-fallback-disfavored-original.md
- **Decision:** the selection names symbols by their full signature, but a call that leaves
  defaulted labels out can reach any overload with the same base name. When only some of
  those overloads are wrapped, a Yiddish call takes one of the wrapped ones where the English
  call would have taken another: it compiles and means something else. Rule: the overloads of
  one base name on one type that a single call shape can reach form a family; the generator
  wraps a family whole, and when it cannot (a member is not selected, lacks words, or is one
  of the 22 overloads D-0061 leaves unwrapped), it reports the family as incomplete, by name,
  in the manifest and in `gikh bridge`'s output. ~~Whether an incomplete family is an error or~~
  ~~a warning is decided with the tests of task 0110; until then nothing changes in the~~
  ~~library, and the eleven families the reviewer found are a known limit.~~ (settled by D-0084) Also: the 22
  overloads D-0061 leaves unwrapped are listed in the manifest (they are overloads of symbols
  whose other overloads are wrapped, so no symbol count shows them); task 0107 is about
  those 22, no longer about 84.
- **Alternatives:** leave it (a silent change of meaning, the one thing "renames only" must
  never do); select by base name instead of by signature (simpler, but wraps overloads no
  example uses and needs their words).
- **Why:** a Yiddish call must mean what its English twin means. Not held against W07: its
  exit checks are met and the example apps do not reach such a call; it must be closed before
  the apps are converted for good, so the task is in W09.

## D-0066 — The build plugin names a generated file after its path within the target (tentative in its details)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** no (withdrawn by D-0067)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2); the exact encoding is fixed by the tests of
  task 0016
- **Tasks:** tasks/0016-plugin-output-name-collisions.md
- **Decision:** ~~the plugin writes each `.gikh` file's Mode C as `<base name>.swift` in its work~~
  ~~directory (D-0015 item 3), so `A/x.gikh` and `B/x.gikh` in one target overwrite each other.~~
  ~~The generated file's name is now derived from the `.gikh` file's path relative to the~~
  ~~target's directory, by an encoding that gives two different paths two different names~~
  ~~whatever characters the folder names hold, and is the same on every build. A file directly~~
  ~~in the target's directory keeps `<base name>.swift`, as the locked W04 tests and fixtures~~
  ~~expect. The source map sits beside it under the same name. Diagnostics are unaffected:~~
  ~~they name the `.gikh` file through the line directive. `gikh transpile-for-build` given an~~
  ~~output directory follows the same rule; given an output file it writes that file.~~ (withdrawn by D-0067)
- **Alternatives:** a hash of the path (unique, unreadable in build logs); mirroring the folder
  tree in the work directory (SwiftPM build-tool plugins must declare flat output files per
  command; nested outputs are possible but two targets' conventions differ between SwiftPM
  and Xcode).
- **Why:** the example apps keep their sources in folders, and W09 converts them.

## D-0067 — Two `.gikh` files with the same base name in one target are an error; D-0066's renaming is withdrawn (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the tests author's finding
  (`evidence/W04/0016-tests-report.md` §0)
- **Tasks:** tasks/0016-plugin-output-name-collisions.md
- **Replaces:** D-0066
- **Decision:** the build plugin and `gikh transpile-for-build` refuse a target that holds two
  `.gikh` files whose base names are the same, with one error that names both files. Nothing
  is generated for that target. Names are compared after Unicode normalization and without
  regard to case, because the generated files share one work directory and macOS volumes are
  by default insensitive to both. The stem `_GikhImplicitImports` (any case) is refused for the
  same reason. Generated files keep the name `<base name>.swift` (D-0015 item 3); the
  path-derived encoding of D-0066 is not built.
- **Why:**
  - Swift has the same limit. `swiftc` refuses two files `A/x.swift` and `B/x.swift` in one
    module: `error: filename "x.swift" used twice` (checked with Swift 6.4.2). So no Mode A
    program has the collision, and A→B, which keeps base names, never produces it.
  - Renaming alone cannot work. `#fileID` is `<module>/<last path component>`, so two line
    directives naming `A/x.gikh` and `B/x.gikh` draw a warning that belongs to no diagnostic
    group and cannot be switched off. W04 requires zero warnings.
  - The alternatives lose more: pointing the directive at an alias makes diagnostics name a
    file that is not the user's; allowing the warning breaks the zero-warning rule.
  - The case-insensitive comparison is stricter than Swift (which accepts `X.swift` beside
    `x.swift`). It is needed because the two generated files would overwrite each other on a
    default volume. None of the five example apps has such a pair.
- **Tentative because:** the user may prefer a different wording or the looser, exact
  comparison on case-sensitive volumes.
- **Confirmed reading (2026-11-30):** only the plugin checks sibling files, before it creates
  any command, for SwiftPM and Xcode alike. `gikh transpile-for-build` takes one input and
  refuses only the reserved stem, in any case. A sibling check in the tool would never run in
  a build. The check is one file, byte-identical in `Sources/GikhCore/GikhBaseNames.swift`
  and `Plugins/GikhPlugin/GikhBaseNames.swift` (a plugin cannot import GikhCore); check
  W04.10 compares the two. Names are compared by stem after canonical decomposition and
  Foundation's case folding.
- **Also (the implementer's choice, accepted by the reviewer):** `gikh compile` uses the same
  shared check, so it too refuses the reserved stem in any case; its message text changed.
- **Effect on task 0016:** the acceptance criterion becomes "a target with `A/x.gikh` and
  `B/x.gikh` fails to build with an error naming both files; a target whose files differ in
  base name builds as before".

## D-0068 — What the W08 implementation settled (13 choices)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 7 narrowed by D-0072 item 2)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), from the implementers' report
  (`evidence/W08/implementation-report.md` §8; impl-w08 and impl-w08b, claude-opus)
- **Tasks:** tasks/0109-w08-implementation.md
- **Decision:** the following choices, which `docs/tooling.md` did not fix, stand (the document
  now has them in its §9):
  1. The index store is searched to depth 6, not 4. SwiftPM writes it five levels below
     `.build`; with 4, check W08.3 fails.
  2. A symbol's home module comes from its enclosing extension. `String.Encoding.utf8` is
     declared in Foundation inside `extension String`; the manifest files it under
     `Swift.String.Encoding`, and so does the scan.
  3. A use whose symbol is absent from the symbol graphs falls back to the host type: for an
     initializer the type at the same position, otherwise the receiver the index records. Only
     then is it unresolved. Members of underscored protocols and of Clang-imported types need it.
  4. Identical occurrences recorded by several compilation units count once.
  5. The syntactic scan skips package manifests, `*.xcodeproj` and dot directories.
  6. A committed `file:` interface is used when no build provides the module; with neither, the
     module is skipped with a note on standard error.
  7. `gikh audit` drops initializer calls that spell no label in Mode C: they show only the
     Yiddish type name, so they are not English.
  8. A duplicate word in dictionary 4 is reported as `duplicateSense` in the candidates tier.
  9. `lexicon --suggest` failures reuse the loader's error cases.
  10. The texts of `lexicon --add` messages the design left open follow the
      `gikh: <command>: <message>` convention.
  11. In the syntactic scan a macro is covered when dictionary 5 has its base name; the reason
      stays `syntactic`.
  12. `to-hybrid <file>` without `-o` prints the one file to standard output through W06's `-o`
      path.
  13. `scan --format yaml` reads `--selection` only when it is given (D-0064 item 2).
- **Why:** each is the smallest reading that makes a locked test or a check pass, or avoids a
  false report; the reasons are in the report, one line each.
- **Tentative because:** the independent review of W08 has not run yet.

## D-0069 — `gikh scan` adds enclosing types only on request; what a regenerated selection may drop (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 4's `Foundation.CGPoint y` corrected by D-0072 item 4)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the implementer's analysis
  (`evidence/W08/implementation-report.md` §7)
- **Tasks:** tasks/0114-scan-and-the-selection.md
- **Finding:** `gikh scan --format yaml` over the five apps cannot regenerate
  `bibliotek/selection.yaml` today. Against the selection's 849 items it lacks 95 and adds 4.
  75 of the 95 are enclosing types of members the apps use (`.title` needs `Font`). The other
  20: twelve types that are only ever inferred, three used only by `viewer/Harness/main.swift`
  (which no Xcode target compiles), two from macro expansions, `CodingKey` (synthesized),
  `FileHandle` (stale) and `sin` (the index records `Darwin.sin`, which no configured group
  covers).
- **Decision:**
  1. Enclosing types are added by a flag, `gikh scan --format yaml --enclosing-types` (every
     ancestor, in selectable groups only). The default output stays as the locked fixtures pin
     it. The selection workflow (docs/tooling.md §3.8) and check W07.5 use the flag.
  2. A selection regenerated by the scan may drop types that Mode B never spells: inferred
     types, macro-expansion types, synthesized conformances. They need no Yiddish name.
  3. The selection stays a committed, hand-reviewed file. The scan proposes; it does not
     replace it. With the flag the scan proposes 31 types the selection lacks, among them the
     four of D-0063, which the hand-made selection had missed.
  4. `Foundation.CGPoint y` and `Foundation.NSRange init(_:in:)` go into the selection now (the
     apps use them). `SwiftUI.App init()` and `SwiftUI.DismissAction callAsFunction()` spell no
     name; the generator is to classify them as needing no rename (task 0114).
- **Why:** making the flag the default would change four locked fixture files for no gain;
  the flag gives the selection workflow what it needs. Dropping never-spelled types keeps the
  library to what a Yiddish program can actually write.
- **Open, in task 0114:** scanning the viewer's Harness (it is Mode A code that gets
  translated); whether the C math functions get a configured group; the 31 proposed types
  (each needs words).
- **Tentative because:** the user may want the scan to be the single source of the selection.

## D-0070 — The W06 small points: an unusable index store, an empty project dictionary, platform names, warning positions, numbers in the English scan (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the tests author's recommendations
  (`evidence/W06/0091-tests-report.md` §2, §5, §6)
- **Tasks:** tasks/0091-w06-review-small-points.md
- **Decision:**
  1. **An unusable `--index-store`** (no store at the path, an unreadable store, or no
     `libIndexStore.dylib`) gives one line `gikh: to-english: warning: …` before any file is
     converted, naming the path or the library. The command then converts without the index and
     exits as it would without the option. Once means once per run.
  2. **A project dictionary whose `names:` is empty** loads as an empty dictionary. The writer
     itself produces that text as its skeleton (locked in `W06_0_Parts`). Lexicon tier files keep
     refusing an empty `entries:`.
  3. **Platform names in availability arguments are never translated and draw no warning:**
     inside `@available(…)`, `#available(…)`, `#unavailable(…)` and `@backDeployed(before: …)`.
     The same identifiers elsewhere are ordinary names. This replaces the `@available` sentence
     of docs/a-to-b.md §4.5.
  4. **Every field of a B→A warning's position refers to the input,** not to the text after
     B→A's own formatting.
  5. **Numbers never count as English in the scan of Mode B** (hexadecimal, binary, octal,
     exponents, digit separators): the scan counts Latin letters only in word and `#` keyword
     tokens. Platform names in availability arguments are exempt too, by position.
- **Why:**
  - Item 3: Swift defines the platform names as a closed set. Translated, they reach Mode C
    as `#available(מעק־אס 27, …)`, which the compiler does not know. It is latent today only
    because the real lexicon lacks the words; A→B→A round-trips either way, so no W06 check saw it.
  - Item 5: no lexicon word can be added for `0x00A1`; Swift fixes the prefixes and digit
    letters, and Mode B has no other way to write them. Rewriting the author's numbers in
    decimal would make the code worse. An invalid token such as `1abc` cannot hide a name in a
    program that builds.
  - Items 1, 2, 4: the readings docs/a-to-b.md already implies (§6.4, §5.3, §7).
- **Tentative because:** item 5 narrows "Mode B is 100% Yiddish" by two classes of Latin
  letters (numerals and platform names). The user may want them shown differently.

## D-0071 — `gikh compile` links ביבליאָטעק when the built library is beside the tool or named with `--bibliotek`; the three fallback contexts in B→C (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 6's last clause amended by D-0082 item 1; item 1's test of "found" tightened by D-0080 item 4 and D-0088 item 5)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the tests author's measured proposal
  (`evidence/W04/0104-tests-report.md` §1, §3, §6)
- **Tasks:** tasks/0104-gikh-compile-and-bibliotek.md, 0093, 0094, 0095
- **Amends:** docs/bibliotek-generator.md §16.1 item 3 ("always links") and docs/b-to-c.md §8.2
- **Decision:**
  1. **Where the library is.** `gikh compile` takes it from `--bibliotek <dir>` when given,
     otherwise from the directory of the running `gikh` executable (symlinks resolved). It is
     found when that directory holds the umbrella module's `.swiftmodule` and `.a` file, which
     an ordinary `swift build` puts there.
  2. **When found,** `gikh compile` adds the implicit-imports file and `-I`, `-L`, `-l` for the
     library. The implicit import is added whenever the library is linked, never by guessing
     which names the program uses.
  3. **`--bibliotek <dir>` without a library there** exits 1 before compiling and names the
     remedy.
  4. **Not found and no option:** it compiles as today. If the compiler then fails, one note
     says the library is not linked and how to build it.
  5. **The variadic table.** B→C learns the Yiddish names of variadic framework functions
     (`print`, which the manifest records without a Yiddish name) from a table the CLI computes
     from the compiled lexicon (`ModeCDictionaries.variadics`), not from a new manifest field.
  6. **The three fallback contexts** (`override`, `enum-case-pattern`, `variadic`) are applied
     by B→C as the report's §3 states, including: the English signature all candidates share
     when no namespace decides; names the file declares itself are skipped; ~~an override whose~~
     ~~differing label has no internal name is left Yiddish for the compiler to report.~~ (amended by D-0082 item 1)
- **Why:**
  - Option B is the only candidate under which a one-file program using wrapped names compiles
    with no extra flag after `swift build`, while the locked W01.5 and W04.7 hello programs
    (built without the library) keep passing. Measured: linking adds nothing to compile time; a
    library-only cold build takes 32 s.
  - Rejected: an option only (an extra flag every time); building on demand into a cache
    (hidden cost, a second build system); only through a package (the task's criterion fails);
    `gikh` depending on the library target (30 s more per cold build, no `.a` to link).
  - Item 5: a `yiddish:` field in the manifest would change a format a locked W07 fixture pins
    byte for byte; A→B wrote the name from the same lexicon, so the two agree by construction.
- **Tentative because:** it softens the design's "always links" to "links when built"; an
  installed `gikh` needs the library files beside it (a packaging task later).

## D-0072 — From the W08 review: `lexicon --add` refuses a keyword's word; the audit's initializer filter keeps spelled labels; an audit over no Mode C fails (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 1 narrowed to base names by D-0077 item 2 and made exact by D-0083 item 3)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the independent review
  (`evidence/W08/review.md` F1, F2, F3, F5)
- **Tasks:** tasks/0116-w08-review-follow-ups.md
- **Decision:**
  1. `gikh lexicon --add` refuses a Yiddish name that is a keyword's word in any of its
     spellings (`func`, `let`, `if`, …), with a message naming the keyword. A→B never writes
     such a name (D-0051), so the entry could never be used.
  2. D-0068 item 7 is narrowed. `gikh audit` drops an initializer call only when the call
     spells no English at all: a trailing-closure label (`Button { } label: { }`) or a label
     after a generic argument list (`Dictionary<String, Int>(uniqueKeysWithValues:)`) keeps the
     row.
  3. `gikh audit` that finds no Mode C file under `--compiled` exits 2 with a message. A report
     of "0 symbols" over nothing is not a pass.
  4. D-0069 item 4 is corrected: the scan's `Foundation.CGPoint y` is not a member use. The
     scan counted the `y:` argument label of the C initializer `CGPoint(x:y:)`. The wrapper
     added for it in the regeneration of 2026-11-30 is harmless and stays; the scan's
     attribution of argument labels is to be fixed.
- **Why:** each closes a way for the tools to report "all Yiddish" when it is not so, which is
  what W09 will use them as evidence for.
- **Tentative because:** the implementation follows in task 0116, tests first.

## D-0073 — The W09 plan is adopted with its 30 tentative answers

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the design agent's plan
  (`docs/w09-test-plan.md`; report `evidence/W09/design-report.md`; design-w09, claude-opus)
- **Tasks:** the W09 work items P1 to P15 of the plan, §1.1
- **Decision:** `docs/w09-test-plan.md` is the plan for W09. Its §3 lists 30 questions the design
  leaves open, each with an answer and its reason; all 30 answers stand as tentative decisions.
  The ones that shape the repository or change what the design says:
  - **Q1, Q2:** the apps live in `Examples/<app>/`. The English originals are not committed (as
    the design says); a SHA-256 list of them and the English project spec are, so the round
    trip check works in a fresh clone.
  - **Q3:** product and target names become Yiddish; bundle identifiers stay ASCII.
  - **Q4:** the English scan covers comments (except a leading `MARK:` or `TODO:`); string text,
    numbers and regex literals are not scanned (with D-0070 item 5).
  - **Q5, Q7, Q8:** three new fallback classes, each with a task: built-in attributes
    (`@escaping`), the compiler's `subscript(keyPath:)` label, tuple labels declared by
    frameworks (`offset`, `element`).
  - **Q6:** for the implicit names `error`, `newValue`, `oldValue`, Mode C writes the binding
    out with the Yiddish name (`catch let טעות`), so no English is needed; English with a
    fallback class only if that cannot round-trip.
  - **Q9, Q10, Q11:** requirement fallbacks follow protocol refinement, rename argument labels,
    and cover uses of a renamed stored property through a per-target prepass.
  - **Q13:** Darwin's math functions are wrapped in the Foundation group.
  - **Q21:** three checks are added to W09's exit checks: W09.0 (every app's Mode C type-checks
    per file with 0 errors before any final conversion), W09x.11 (each call resolves to the
    wrapper of the declaration the English call resolves to) and W09x.12 (each protocol
    requirement is witnessed by the same declaration as in the English build).
  - **Q22:** after a lexicon or library change the committed `.gikh` files are converted again;
    the check that catches stale files fails on purpose until then.
  - **Q24:** GUI checks write evidence outside the tree.
  - **Q29:** the apps are converted in the order swiftdata, viewer, swiftui, charts, cli, each
    with its own tag.
- **Why:** each answer is argued in the plan. Q21 matters most: two defects found while planning
  compile cleanly and change meaning (requirement labels not renamed; requirements reached
  through a refined protocol missed, so the cli would silently run with ArgumentParser's default
  configuration). A green build proves nothing about meaning without the two parity checks.
- **For the user (QUESTIONS.md I1 to I3):** Q17 needs Accessibility permission granted once and
  one manual screenshot; Q30 asks again whether `.gikh` file stems should be Yiddish; Q3.

## D-0074 — The W07 review's smaller points: where each rule lives (tentative)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the tests author's report
  (`evidence/W07/0106-tests-report.md`)
- **Tasks:** tasks/0106-w07-review-should-fix.md
- **Decision:**
  1. **F7:** a generated name with a Latin letter is refused by `gikh bridge --lexicon-check`
     (`LexiconCheck.namesWithLatinLetters(in:)`), not at generation. Only that also catches hand
     edits and dictionary 5. `subscript` is the one exception.
  2. **F6:** `gikh bridge --forms` requires a forwarding call's arguments to be exactly the
     wrapper's own parameters in order; labels are not checked there; property accessors pass none.
  3. **F9:** the attribute `swiftui.requires_constant_range` is the only marker of a
     constant-range overload, in every group. No name list.
  4. **H2:** an `@autoclosure` parameter is never a trailing closure. With a default it is
     reachable through the default.
  5. **F5:** the type of a declaration from a Clang-synthesized interface is the compiler's, not
     the synthesizer's text. `swift-synthesize-interface` prints C `CGFloat` as `Swift.Double` in
     the CoreFoundation and Foundation syntheses, where real doubles print the same, so the text
     cannot tell them apart. `gikh bridge` type-checks a probe for each wrapped declaration of
     such a synthesis whose type text has `Swift.Double` and passes the corrections to the
     generator; they are recorded in the manifest so `--generate --check` stays reproducible.
  6. **F10:** `docs/bibliotek-generator.md` gains the tests author's paragraph on the host and
     SDK the generator assumes and how it fails on another.
- **Why:** item 5: a hand-kept table of `CGFloat` declarations would drift with the SDK; today
  three wrapped symbols are wrong (`CGPoint.x`, `CGSize.width`, `CGSize.height`), and the survey
  found `CGFloat` to be the only typedef affected. The others are the narrowest rules that make
  the review's reproductions fail.
- **Follows:** a lock change to `scripts/checks/W07.8.sh` (its reader counts an `@autoclosure`
  last parameter as a trailing closure, and would fail after the H2 fix); prepared, under
  review, to be D-0075.

## D-0076 — Lock change: every check runs with `NO_COLOR=1`

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2); prepared by colour-0111 (claude-opus), who
  took over from the retired author of the W04 checks
- **Tasks:** tasks/0111-checks-depend-on-colour-settings.md
- **Reviewed by:** reviewer-locks (claude-opus), independent; `evidence/W00/review-18-d0076.md`
  (`VERDICT: APPLY`); the reviewer reproduced the cause and reran the changed scripts
- **Locked paths changed:** `scripts/check.sh` (SHA-256 `43326035…` → `4ba27a0d…`),
  `scripts/checks/W04.10.sh` (`f63299e5…` → `afd07cbb…`), `scripts/checks/W07.8.sh`
  (`6815695b…` → `c49ec9a7…`)
- **Decision:** each of the three files gains one block: a comment and `export NO_COLOR=1`.
  Nothing else changes. Rule for every new check: a check that matches compiler output sets
  `NO_COLOR=1` itself or strips ANSI codes before matching.
- **Why:** `swift build` and `swift test` colour compiler diagnostics whenever `NO_COLOR` is
  absent, even into a file. No other variable or terminal property matters; `swiftc` run
  directly and `xcodebuild` never colour into a file. A coloured `error:` line does not match
  the checks' patterns, so in a plain terminal:
  - W04.10 failed falsely (line 164), which is how this was found;
  - another W04.10 assertion passed while matching nothing (line 225);
  - W07.8's sweep passed while matching nothing (line 346: 0 control errors seen, 3 normally).
  The orchestrator's recorded runs all set the variable, so their results stand.
- **Not done here, recorded as follow-ups in the task:** W07.8 should record both sweep
  builds' exit status and fail when a failed build yields no parsable error line (the reviewer
  advises against raising a count floor, because the control count may legitimately reach 0);
  W01.7's comment that `NO_COLOR` is "deliberately not set" is now wrong (comment only).
- **With D-0075:** the H2 change to `W07.8.sh` (review 17) applies on top of this one in the
  same merge as the generator's H2 fix. The reviewer verified the combined file (SHA-256
  `754980ce…`) is exactly the two diffs in either order.

## D-0077 — Task 0116: the unreachable respelling paths of `lexicon --add` are removed; an argument label may be a keyword's word (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 1's last sentence corrected by D-0083 item 5; item 4 amended by D-0083 item 4 and D-0086)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), on the tests author's report
  (`evidence/W08/0116-tests-report.md` §4, §6)
- **Tasks:** tasks/0116-w08-review-follow-ups.md
- **Withdraws:** D-0064 item 4
- **Decision:**
  1. `gikh lexicon --add` loses its respelling note and its refusal of words that merge after
     respelling (D-0064 item 4). With a lexicon the compiled spelling table was generated from,
     neither can happen: the compiled table is byte-identical to one regenerated from
     `lexicon/`, and no lexicon word is a recorded variant. They fire only with a lexicon the
     tool was not built from. ~~`--lexicon` on a foreign lexicon is still refused by D-0054's own~~
     ~~check.~~ (corrected by D-0083 item 5)
  2. D-0072 item 1 applies to the base name of an entry, not to its argument labels. A label
     that is a keyword's word is accepted: Swift's own labels are often keywords (`in:`, `for:`,
     `where:`), their Yiddish words are the keywords' words, and A→B writes labels by another
     path that allows it.
  3. The other choices of the report's §6 stand: what "keyword" and "any of its spellings" mean
     for the refusal (every row of the compiled keyword table, through the compiled spelling
     table); the exit statuses and message prefixes the tests require; exact wording left to
     the implementer.
  4. **Order for W08's goldens:** the five apps' expected scan outputs are regenerated and
     locked once, ~~after both the library regeneration and the task 0116 fix have merged,~~ (amended by D-0083 item 4 and D-0086)
     because the fix removes the rows that come from argument labels (D-0072 item 4). `w08-done`
     follows that lock and a full check.
- **Why:** item 1: code that cannot run cannot be tested, and the note was also wrong for a
  keyword's variant. Item 2: refusing labels would make ordinary framework labels impossible
  to add. Item 4: locking first would need a lock change a few hours later.

## D-0078 — What the task 0104 implementation settled (tentative)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 1 corrected by D-0080 items 1 and 3)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (claude-fable-5-2), from the implementer's report
  (`evidence/W04/0104-implementation-report.md` §2; impl-0104, claude-opus)
- **Tasks:** tasks/0104-gikh-compile-and-bibliotek.md, 0093, 0094, 0095
- **Decision:**
  1. **An unqualified variadic call is left alone when the file imports a module that is
     neither a manifest module nor the umbrella.** Such a module may declare the name itself;
     the W04 fixtures' stand-in wrapper does (locked check W04.3 found it). A qualified call
     (`״גיך.דרוקן(…)`) always matches. The five apps import only manifest modules.
  2. For `override`: only member declarations count as the program's own; when the superclass
     namespace offers several candidates with different English, the declaration stays Yiddish;
     a label is not rewritten when either side is `_`.
  3. A variadic item whose words the lexicon lacks gives no table entry, without a warning.
  4. The library is looked for beside `Bundle.main.executableURL`, not `argv[0]`, and before
     B→C runs.
- **Why:** item 1 is a heuristic, and the implementer says so: a program that imports its own
  module and wants Swift's `print` gets a compiler error it can avoid by qualifying the call.
  The alternative (pass the variadic table only when the target links the library) changes the
  plugin's contract with `transpile-for-build` in both build systems; it is noted in task 0118
  for the W09 transpiler work, which already adds a per-target prepass.
- **Known gap:** `-I <bin directory>` shows a user program every module in that directory
  (GikhCore, SwiftSyntax, Yams), not only the library's. Task 0118.
- **Tentative because:** the independent review has not run yet.

## D-0079 — The example apps lay out right to left

- **Addresses:** examples
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** the user, on seeing the launch screenshots of the English originals ("the
  apps aren't also RTL, namely the sidebar is still on the left side, and not flipped, which
  looks weird")
- **Tasks:** tasks/0119-example-apps-right-to-left.md
- **Answers:** QUESTIONS.md I4
- **Decision:** every example app with a window lays out right to left: sidebar on the right,
  toolbars, lists and controls mirrored, as a Yiddish reader expects. This holds for the
  English originals too (their visible text is already Yiddish), so the Yiddish builds get it
  by conversion and not by a hand edit.
- **Mechanism: not settled.** Two attempts by the orchestrator on the swiftui app did not flip
  the window on a machine whose system language is English: declaring the app's development
  language as Yiddish (`CFBundleDevelopmentRegion = yi`), with and without a `yi.lproj` folder,
  and forcing `AppleLanguages = (yi)` for the app without that folder
  (`$CLAUDE_JOB_DIR/tmp/rtl/*.png`). Task 0119 finds the mechanism that works for SwiftUI and
  AppKit content alike and says what it costs in wrappers and words.
- **Why it matters beyond looks:** the viewer shows right-to-left source text; a left-to-right
  window around it is the wrong frame for W10's screenshots.

## D-0080 — Task 0104 review: fallback rules get a target-wide set of declared names

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), on the independent review
  `evidence/W04/0104-review.md` (accept with follow-ups, no must-fix)
- **Tasks:** tasks/0120-0104-review-follow-ups.md; corrects D-0078 item 1 and task 0118's
  preferred replacement
- **Decision:**
  1. The import heuristic of D-0078 item 1 stays. What it lacks is knowledge of the other files:
     the three fallback rules (variadic, override, enum-case pattern) consult the set of names
     declared anywhere in the target, built by the per-target prepass the W09 plan already adds.
  2. Task 0118's alternative ("rewrite only when the target links the library") is dropped. In
     the W04.11 A3 setup (own wrapper plus library) it would silently move the call from the
     wrapper's `דרוקן` to Swift's `print`, and the check would still pass.
  3. A qualified call `״גיך.דרוקן(…)` always means the library's and always compiles, import or
     not, own declaration or not. D-0078's stated workaround did not compile; that is a bug (F2),
     not a change of rule.
  4. A library directory is "found" only if every wrapper module the umbrella imports is there
     (F4).
- **Why:** F1 is a silent change of meaning, the worst kind; F2 to F4 are compile errors or wrong
  error text. None blocks the five apps today (each app's own declarations are checked by W09.0),
  so the work rides with the W09 B→C lane and its single writer.
- **Tentative because:** the user has not seen it.

## D-0081 — Task 0116 implementation: six choices

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 5 withdrawn by D-0083 item 1; item 6 widened by D-0083 item 2; item 2 made exact by D-0083 item 3)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W08/0116-implementation-report.md` §5
- **Tasks:** tasks/0116-w08-review-follow-ups.md; applies D-0072, D-0074 F5, D-0077
- **Decision:**
  1. An initializer's argument label is not a use of the type's property only for instance
     properties (index kind 19). Enum cases never carry `read`, so a wider rule would drop them;
     static and class properties are not memberwise labels.
  2. `lexicon --add` decides "is a keyword's word" with A→B's own rule, so the two cannot
     disagree. Only the base name is checked (D-0077: labels may be keyword words). It runs
     before the project file is loaded.
  3. That check is its own public function, not part of the editor's `add`, so the locked W08
     `add` tests keep their inputs.
  4. `gikh audit` exits 2 whenever no Mode C file is found under `--compiled`, whatever the
     cause; the wording is the implementer's.
  5. ~~For the audit's initializer rows: an unlabelled first trailing closure must start on the~~
     ~~line of the call or its `)`; later labelled closures may follow on later lines.~~ (withdrawn by D-0083 item 1)
  6. The syntactic scan unwraps a generic specialization only at the callee or member base; a
     module-qualified one (`Swift.Array<Int>(…)`) is still not seen. Known gap.
- **Known doubt:** item 1 rests on how Swift 6.4.2's index records property uses; a toolchain
  change could move it. The W08 goldens will show it.
- **Tentative because:** the independent review has not run yet.

## D-0082 — W09 B→C tests (P7 to P12): nine choices, and D-0071 item 6 amended

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W09/btoc-tests-report.md` §6
- **Tasks:** the W09 B→C lane (docs/w09-test-plan.md P7 to P12); amends D-0071 item 6
- **Decision:** the tests author's recommendations are adopted as written.
  1. When a protocol requirement's parameter has no internal name, B→C inserts the English label
     (`body(content אינהאלט:)`). **D-0071 item 6 is amended:** an `override` of such a member
     gets the same insertion and is no longer left Yiddish for the compiler to report. Leaving
     it would keep the apps uncompilable, or silently pick a default implementation.
  2. An inserted token is a source-map entry with empty `gikhText`; no new entry kind, the
     locked source-map tests stand.
  3. For the protocols it covers, the manifest's signatures beat the derived base-name table;
     overloads stay Yiddish. Other protocols keep W04's rule.
  4. The per-target prepass covers properties only. Requirement functions declared in
     extensions in other files are a later task; W09x.12 catches a silent case.
  5. Prepass format `gikh-target-facts 1`, API `TargetFacts`; CLI `gikh target-facts <file|dir>…
     -o <file>` and `--target-facts <file>` on the per-file commands; `gikh compile` with
     several files computes the facts itself; the plugin runs one prepass per target and every
     per-file command declares the facts file as an input. Ordering is shown by a check script
     in SwiftPM and in Xcode, not by a unit test.
  6. Dictionary 5 gains the sections for attributes, built-in labels, tuple labels and implicit
     names (implicit names carry no task), in a fixed order. The new classes are report strings;
     `FallbackClass` is not extended.
  7. The fallback report gives positions in Mode B (file, line, column in scalars); the Yiddish
     of an inserted label is the parameter name. The CLI flag is exercised by check W09x.10.
  8. The real data (`bibliotek/macros-and-selectors.yaml` sections, task files for the three new
     classes) is added by the implementer's lane. Each Yiddish name there is generated with the
     compiled lexicon's `NameConverter`, as D-0071 item 5 does for variadics, never kept by hand:
     a word that drifts from the lexicon would silently disable the rule.
  9. Suite prefix `W09_`, fixtures in `Tests/Fixtures/W09/`, count file `W09-btoc`, placeholder
     keyword rows in the test helper.
- **Also:** the 0104 review's four findings (task 0120, D-0080) are not covered by these tests;
  a separate author writes them on top of the held `TargetFacts` API.
- **Tentative because:** the user has not seen it; the implementation may show a choice wrong.

## D-0083 — Task 0116 review: D-0081 items 2, 5 and 6 corrected; goldens locked after task 0121

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 4 amended by D-0086)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), on the independent review
  `evidence/W08/0116-review.md` (accept with follow-ups, no must-fix)
- **Tasks:** tasks/0121-0116-review-follow-ups.md; corrects D-0081 items 2, 5, 6 and D-0077
  items 1 and 4
- **Decision:**
  1. D-0081 item 5 is withdrawn: a first trailing closure may start on a later line, as Swift
     parses it. The restriction dropped rows that spell English, the unsafe direction.
  2. D-0081 item 6 is widened: type sugar as a callee (`[T](…)`, `[K: V](…)`, `T?(…)`) is seen
     by the audit and by the syntactic scan. A module-qualified specialization stays a known
     gap.
  3. D-0081 item 2 is made exact: `--add` applies A→B's exception (a name whose English is the
     keyword itself is not refused), and A→B's `#`-keyword rule for names that can follow `#`.
  4. D-0077 item 4 is amended: the W08 check scripts and goldens are locked once, after task
     0121 merges, not after 0116. Items 1 and 2 can keep more rows in the apps' audit tables, and
     a golden locked today would need a reviewed lock change tomorrow. `w08-done` follows that
     lock.
  5. D-0077 item 1 named the wrong guard: a foreign `--lexicon` is caught at A→B by "not in the
     lexicon", not by D-0054's merge check. The behaviour is unchanged.
- **Why:** the audit is W09's evidence that no English is left in an app's Mode C; two ways of
  silently dropping a row that spells English make that evidence wrong.
- **Tentative because:** the user has not seen it.

## D-0084 — Overload families (task 0110): completed, withheld together, never an error; D-0061 item 2 amended

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 5 applied more narrowly by D-0106 choice 2)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W07/0110-tests-report.md`
- **Tasks:** tasks/0110-yiddish-call-takes-a-sibling-overload.md, 0107 (recording half), 0122,
  0123; settles what D-0065 left open; amends D-0061 item 2
- **Decision:** the tests author's rules are adopted.
  1. **Completion (R1).** An overload that a call of the same shape can confuse with a selected
     one is added and wrapped like a selected one, to a fixpoint. Today: 25 incomplete families,
     36 overloads added.
  2. **Together or not at all (R2).** If any member of a connected family lacks words, the whole
     family is withheld (`unwrapped`, fallback `untranslated`, the missing words listed).
  3. **Own-rule gaps are recorded (R3)**, not withheld: D-0061's disfavored originals, variadic,
     unsupported feature, deprecated go into the manifest's optional sections
     `unwrappedOverloads` and `incompleteFamilies` (written only when non-empty).
  4. **Never an error.** An incomplete family is recorded, not refused; `gikh bridge --families`
     lists them.
  5. **R4, amending D-0061 item 2:** for a shared call shape that writes a Yiddish label, when the
     overload English would take is disfavored only by rule 2(b), every other wrapper of that
     shape is disfavored too. Otherwise the Yiddish call flips to the sibling. The unit tests do
     not pin the attribute, only W07.9's compiled pair does; the implementer may reach the same
     result another way and says so.
  6. Suite prefix `W07_11_` for the tests of check W07.9; `SDK_MIN_COMPARED=24`; fixture cases
     14 and 15 assume task 0106's H2 rule, so 0110 is implemented after 0106 merges (the same
     files, one writer).
  7. **The 11 words** (`parsing, comparator, criteria, indicators, maximum, neutral, ticks,
     modifiers, coordinate, kinds, edges`) go to the translator now, suggested tier, so that no
     symbol an example app uses (`overlay`, `keyboardShortcut`, `withAnimation`, `Slider`,
     `SortDescriptor`) is withheld when 0110 lands. Task 0123.
  8. The `ParseStrategy.iso8601` wrappers forwarding to `ParseableFormatStyle.iso8601` (same
     value, wrong declaration) is its own defect: task 0122.
- **Why completion and not refusal:** refusing would make 25 families a build error today and
  make translation block the build, against "translation work never blocks implementation".
- **Tentative because:** the user has not seen it; item 5 rests on an approximation of Swift's
  overload ranking ("fewest parameters").

## D-0086 — The W08 goldens are locked after the apps' English sources are final (0119) and after 0121

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative)
- **Tasks:** 0119, 0121; amends D-0083 item 4
- **What happened:** while checks-w08b regenerated the goldens, rtl-probe (task 0119) rewrote ten
  files of four apps in `.mode-a`. Check W08.1 pins each app's Mode A sources by hash, so its
  first run failed with "Mode A sources of charts changed". The check worked as designed; two
  lanes shared one input.
- **Decision:** the W08 check scripts and goldens are locked once, after task 0121 has merged
  **and** task 0119 has made the English originals final. Until then checks-w08b works against
  a frozen snapshot of `.mode-a` (via `GIKH_MODE_A_DIR`) to prove scripts and tool agree.
  After the lock, any edit of an app's English sources needs a reviewed regeneration of the
  goldens (docs/w09-test-plan.md §2.2), so W09 lanes do not edit `.mode-a` casually.
- **Rule for lanes:** only one lane at a time may write `.mode-a`; the progress map names it
  (today: rtl-probe).
- **Tentative because:** the user has not seen it.

## D-0088 — Task 0120 tests: the target-wide lists live in the W09 prepass; check W04.12

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W09/btoc-tests-report.md` §7
- **Tasks:** tasks/0120-0104-review-follow-ups.md; applies D-0080
- **Decision:**
  1. The three target-wide lists (`declared` names, `own-member`, `own-case`) are part of W09's
     `TargetFacts` and its one facts file, sorted; no second prepass.
  2. The variadic rule reads the declared names, the override rule the own members, the
     enum-case-pattern rule the own cases.
  3. Static members count as own cases by name, in the same file and across files.
  4. The implicitly imported module is the manifest module whose English is `Swift`.
  5. "The library is found" needs every manifest module's `.swiftmodule` and a non-empty
     archive; otherwise the existing "not found" wording, never the implicit-imports file.
  6. The check is `W04.12` (next to W04.11, whose feature it tests), red until 0120 is
     implemented.
  7. The two held W09 files that carry the facts format change through lock change D-0087
     (review 20); the W09 B→C implementer builds against the reviewed versions.
- **Process note:** the orchestrator had asked the W09 tests author for these tests, misread its
  first report as "not covered" and started a second author; that lane was stopped after 15
  minutes with nothing merged from it.
- **Tentative because:** the user has not seen it.

## D-0089 — How the example apps lay out right to left: `AppleTextDirection` set in the app's `init()`

- **Addresses:** examples
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W09/rtl-report.md` and its screenshots,
  which the orchestrator looked at; settles the mechanism D-0079 left open
- **Tasks:** tasks/0119-example-apps-right-to-left.md, 0125
- **Decision:** each windowed example app declares `developmentLanguage: yi` in `project.yml` and
  runs `UserDefaults.standard.set(true, forKey: "AppleTextDirection")` in its `App.init()`.
  Applied to the four English originals in `.mode-a/` (final as of 17:08Z; diff in
  `evidence/W09/rtl/originals.diff`); the Yiddish builds get it by conversion.
- **Why this one:** it mirrors the whole window as a native Hebrew app does: sidebar, toolbar,
  title, lists, sheets, panels, split panes, chart axes; the window buttons stay top left.
  SwiftUI's `layoutDirection` environment leaves sheets, menus and panels left to right.
  `NSForceRightToLeftWritingDirection` moves the window buttons to the right, which native
  right-to-left apps do not do. Localization alone does nothing on this Mac because the
  machine-wide `AppleTextDirection` is 0; even a Hebrew localization stayed left to right.
- **Cost:** three framework symbols to select and wrap (`UserDefaults`, `standard`,
  `set(_:forKey:)`), a word for `Defaults`, a sense choice for `set`; the key string
  `"AppleTextDirection"` stays English in Mode B, as string contents are data. Task 0125. Side
  effect: each app stores that default in its own preferences domain.
- **Also changed:** the recipe app's sidebar gets a minimum width (names were cut off); the
  viewer's `panes.reversed()` becomes `panes`, because the split view now flips by itself.
- **Kept as the system does it, for the user to overrule (QUESTIONS I5):** in the charts app time
  now runs right to left (January at the right).
- **Tentative because:** the user has seen only the earlier, unmirrored screenshots.

## D-0087 — Lock change: the held W09 facts fixture and its suite header gain the task 0120 lists

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-locks (claude-opus), independent; `evidence/W00/review-20-d0087.md`
  (verdict: APPLY, as proposed)
- **Tasks:** tasks/0120-0104-review-follow-ups.md; D-0080, D-0088
- **Files:** `Tests/Fixtures/W09/held/W09_1_TargetFacts.swift.txt` (three comment lines of the
  header), `Tests/Fixtures/W09/held/target/facts.txt` (24 lines appended: 15 `declared`, 9
  `own-member`).
- **Why:** the W09 batch was locked before the same author's task 0120 batch arrived; the 0120
  held suite extends the one facts file with three target-wide lists, and the W09 fixture is the
  expected facts text for its two sources.
- **What the review established:** no test code changes and nothing gets weaker; all seven held
  W09 tests pin what they pinned, the facts test and the round trip now pin more. The reviewer
  derived the appended lines from the rules independently. No `own-case` line is right for those
  sources. An unknown line kind and version `2` stay pinned as malformed. Order of kinds and the
  sort keys are pinned by the T0120 held suite.
- **Format version:** stays `gikh-target-facts 1`; nothing has shipped with it.

## D-0090 — Task 0121 tests: five choices; `w07-done` waits for every W07 check to pass

- **Addresses:** code
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W08/0121-tests-report.md` §5
- **Tasks:** tasks/0121-0116-review-follow-ups.md; 0106, 0110
- **Decision:**
  1. A call through type sugar gets the scan row of the spelled-out form (`?.Array`,
     `?.Dictionary`, `?.Optional init(…)`), so the manifest lookup matches. Pinned by the tests.
  2. No extra `? Array type` row for sugar: Mode B never spells those names.
  3. `lexicon --add` applies the `#`-keyword refusal only to project macro names. It finds them
     by reading the project's sources for file-scope `macro <name>` declarations, not by a flag
     the user could forget. A file-scope function named like a `#` keyword's word is accepted,
     as A→B writes it. If the command has no access to the sources where it runs, the
     implementer says so and the refusal applies to no name, with the gap documented.
  4. `[T].init(…)` may count two uses for one call; not pinned, documented as known.
  5. `T?(…)` records no initializer occurrence in Swift 6.4.2; the audit's handling of it rests
     on constructed occurrences. Known doubt.
  6. **`w07-done` is tagged at the first commit where every `W07.*` check passes**, that is
     after tasks 0106 (W07.10) and 0110 (W07.9) have merged. The non-GUI run at `fe33a75` passed
     77 of 79 (`evidence/W07/check-non-gui-fe33a75.log`); its two failures are W00.7 and W07.10,
     both red because tests were locked ahead of their fixes. A waypoint tag with one of its own
     checks red would be a claim, not evidence.
- **Tentative because:** the user has not seen it.

## D-0091 — Parallel lanes: safe for correctness; at most 4 heavy builds and 2 full check runs at once

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** partly (item 1's cap of four heavy builds narrowed by D-0094 to about two lanes, then by D-0110 and D-0134 to one)
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W00/parallel-builds-report.md` (task
  0112), after the user asked that unexplained failures be understood and that nothing block
  truly parallel work
- **Findings (measured unless marked):**
  - No shared state breaks builds: each workspace has its own module caches, index store and
    DerivedData, temporary paths are unique, and the shared SwiftPM and clang caches held with 6
    clients. 13 concurrent build and test runs and 4 full check runs, beside 9 to 14 working
    lanes, gave no unexplained failure.
  - The failures of 05:48 to 05:58Z (W04.5, W08.3 and others) were the full disk.
  - The 02:05Z W07.8 "built with a warning" failure is **not determined**: its log was
    overwritten, and it has not recurred. Hence the rule in the handover to capture a log before
    any rerun.
  - The slowdowns were CPU oversubscription: load 230 to 480 on 10 cores. Disk I/O and the
    editor watching `.worktrees/` are suspected, not measured.
  - 4 clean builds at once take 1.25 times as long as one; 6 take 1.8 times.
- **Decision:**
  1. ~~At most 4 heavy builds at once~~ (narrowed by D-0094, D-0110 and D-0134) and at most 2 full check runs at once. Lanes that read,
     write tests or review do not count until they build; the orchestrator staggers the
     builders.
  2. Disk budget per building lane: about 1 GB for the build, up to 4 GB transient during a
     full check run, 1.85 GB left in `Spikes/*/.build` after one (deleted by whoever ran it).
  3. Tests and non-GUI checks have no timeouts to raise. The one fixed wait load can trip is
     `launch-app.sh`'s 15 s for the app process to appear; a GUI check that fails there under
     load is captured and rerun alone, not counted as a failure of the app.
  4. The W06 tests leak `gikh-w06*` temporary directories (about 1 MB a run): task 0126.
- **Tentative because:** the user has not seen it.

## D-0075 — Lock change: W07.8 does not treat an `@autoclosure` last parameter as a trailing closure

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30 (number reserved earlier; applied with the task 0106 merge)
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-locks (claude-opus), independent; `evidence/W00/review-17-d0075.md`
  (verdict: APPLY)
- **Tasks:** tasks/0106-w07-review-should-fix.md (finding H2); D-0074 item 4
- **File:** `scripts/checks/W07.8.sh`, three lines of its embedded reachability rule (SHA-256
  after the change `754980ce…`).
- **Why:** an autoclosure takes no trailing closure, so D-0061's rule "an English call could
  reach this wrapper through a trailing closure" does not apply to it. The generator now
  follows that (`Dictionary.subscript(_:default:)` loses `@_disfavoredOverload`), and the check
  that says where the attribute belongs has to say the same, in the same merge: the old script
  fails at `״גיך.swift:350` against the corrected library.
- **What the review established:** the change narrows what the check demands only for that one
  shape; `W07_9_Mirror` needs no change.

## D-0092 — Task 0106 implementation: eight choices; the CGFloat finding

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W07/0106-implementation-report.md`
- **Tasks:** tasks/0106-w07-review-should-fix.md; applies D-0074
- **Finding:** in SDK 27.2 `CGPoint.x` is `Double` with only Foundation imported and `CGFloat`
  once CoreGraphics is loaded. A wrapper must have the type a program importing the whole
  library sees.
- **Decision:**
  1. The type probe imports every SDK module of the configuration (not `_`-prefixed ones, not
     SwiftUICore), as a program importing the umbrella would. Four wrappers change from
     `Double` to `CGFloat`: `CGPoint.x`, `CGPoint.y`, `CGSize.width`, `CGSize.height`; the two
     initializers keep `Double`, their real overlay overloads.
  2. The manifest gains an optional last key `typeCorrections`, written only when non-empty;
     `format` stays 1.
  3. `gikh bridge --check` probes again and does not trust the record, so a changed SDK shows.
  4. A probe with no answer or more than one stops the run; more than 8 `Double` occurrences in
     one declaration stops it; a declaration no probe can name is reported and left as
     synthesized (none today); probes run in language mode 5.
  5. Only `CoreFoundation.CGFloat` is tried as the alternative.
  6. `--lexicon-check` reports names with Latin letters as `latin: …` lines and a count.
  7. The forwarding-call check compares argument texts after trimming.
  8. `gikh bridge --generate` prints a one-line probe summary to stderr.
- **Tentative because:** the independent review has not run yet.

## D-0093 — Task 0121 implementation: four choices; count files for activated held suites

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30
- **Decided by:** orchestrator (tentative), from `evidence/W08/0121-implementation-report.md` §5
- **Tasks:** tasks/0121-0116-review-follow-ups.md; applies D-0083, D-0090
- **Decision:**
  1. `[T].init(…)` keeps both index occurrences, so its uses count twice (D-0090 item 4's safe
     direction).
  2. The syntactic scan reads type sugar only as a callee or before `.init`, not in `[T].self` or
     `[T].f(…)`. Known gap.
  3. For the `#`-keyword refusal, `lexicon --add` reads every `.swift` file (not package
     manifests) and every `.gikh` file under `--project`, and only when the rule would refuse
     the name. With no sources it refuses nothing and prints nothing (the locked test requires
     an empty stderr).
  4. New public function `ProjectDictionaryEditor.namesProjectMacro(…)`; the wording of the second
     refusal message is the implementer's.
  5. **Bookkeeping rule:** when a held suite is activated, a new count file in
     `scripts/test-counts/` carries its number of tests (a new locked file, no lock change), so
     check W00.7's expected total stays right. Done here for `W07_10_LatinLetters` (3, missed
     at the task 0106 merge) and `T0121_6_AddPoundKeyword` (1).
- **Doubts kept open:** the `#` rule is not verified end to end against A→B with an index store;
  A→B's own `#` check may apply to uses and not to the `macro` declaration. `gikh audit`'s exit-2
  message still says "not the build directory" while W08.3 passes `.build`; the docs explain
  both cases. Both go to the independent review.
- **Result on the apps:** scan and audit tables of all five apps are byte-identical before and
  after, so the W08 goldens do not move because of this task.
- **Tentative because:** the independent review has not run yet.

## D-0094 — About two working lanes at a time (the user's instruction to throttle)

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** no (replaced by D-0110: one lane; later counts in D-0121, D-0128 and D-0134)
- **Date:** 2026-12-01
- **Decided by:** the user ("When you come back, throttle yourself a bit"), after the usage
  allowance ran out and cut off every lane for the fourth time in a day; the number is the
  orchestrator's reading of "a bit"
- **Replaces:** the earlier "limits removed, go hardcore"; narrows D-0091's cap of four builds
- **Decision:** ~~about two working lanes run at a time, on the critical path; reviewers and tests~~
  ~~authors count. The rest wait in the order written in PROGRESS.md. Briefs ask for economy: no~~
  ~~exploratory work beyond the task, one build at a time.~~ (replaced by D-0110)
- **Order now:** (1) the W09 B→C lane finishes its rebase and regeneration, then merges;
  (2) the W08 goldens' final regeneration, lock and `w08-done`; then (3) the W09 checks' fixes
  and their re-review; (4) the independent review of tasks 0106 and 0121; (5) the generator lane
  for tasks 0110 and 0125 with the translator's words, then `w07-done`.

## D-0095 — W09 screen checks: a sheet is allowed only on rows marked as sheet rows (tentative)

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the orchestrator, on the re-review's finding R1
  (`evidence/W09/checks-rereview.md`)
- **Problem:** the screenshot helper refuses any screen that shows a sheet, so the six rows of
  SCREENS.md that show one (swiftui 5 and 6; swiftdata 8, 9, 10 and 12) stop checks W09b.9 and
  W09d.9 as NOT RUN every time. The refusal exists so that a system file panel is never
  captured (the repository is public; see QUESTIONS.md I6).
- **Decision:** `screens.tsv` marks the rows that show a sheet or a confirmation dialog. On a
  marked row the helper allows a sheet and captures the window together with it; on every other
  row a sheet is refused as before. A sheet that is, or may be, a file panel is refused on every
  row: when the helper cannot tell, it refuses. Making the six rows manual screenshots by the
  user was the other option; not taken, because it puts routine evidence on the user.
- **What stays as it was:** every screenshot is looked at before it is committed.
- **Tentative because:** how a file panel is told apart from an app's own sheet has to be
  confirmed on a screen (accessibility attributes only, no capture). The user opened GUI time on
  2026-12-01 ("you can run gui tests now, go full on with those, until those are caught up"), so
  the checks' author confirms it on screen before the lock, together with the other fixes that
  were verified only by reading (M5, M6, M7, S5) and the English originals' final evidence.
- **Outcome, 2026-12-01:** M5, M6, M7, S5 (positive case), the lock order and the step loop on
  the sheet rows were confirmed on screen, and the screen showed five defects that are fixed.
  The file-panel test was refused by the permission system and not worked around (QUESTIONS.md
  I7). The checks are locked with the refuse-when-unsure rule: a sheet passes only on a marked
  row, with every element in the app's own process and of a role the apps' real sheets use.

## D-0085 — Lock change: an override whose label needs no internal name gets the English label inserted (task 0124)

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-11-30 (reviewed), applied 2026-12-01 with the W09 B→C merge
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-locks (claude-opus), independent; `evidence/W00/review-19-d0085.md`
  (verdict: APPLY WITH CHANGES; the corrected test file is the one applied)
- **Tasks:** tasks/0124; amends D-0071 item 6 as D-0082 said it would
- **Files:** `Tests/Fixtures/T0104/override.expected` (line 20: `override func רוק(צו: Int) {}`
  becomes `override func move(to צו: Int) {}`), `Tests/GikhCoreTests/T0104_OverrideFallback.swift`
  (the header bullet, and two rows the review added to `everyRewrittenTokenHasAFallbackEntry`:
  the base name and the inserted label).
- **Why:** the old expectation left the whole declaration Yiddish when a label had no separate
  internal name, and the compiler then rejects it (an override cannot be declared against the
  wrapper in an extension; renaming only the base name mismatches the labels). Writing the
  English label in front of the Yiddish name, which stays the internal name, compiles and keeps
  the body unchanged.
- **What the review established:** the old line and the base-name-only form both fail to
  type-check against the fixture's Kit; the new line type-checks. Nothing gets weaker: the test
  pins more rows than before. The new suite `T0124_OverrideInsertedLabel` (2 tests) pins the
  rule on its own.

## D-0096 — W09 B→C implementation: eleven choices (tentative until the independent review)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (choice 2 amended by D-0116)
- **Date:** 2026-12-01
- **Decided by:** the implementer (impl-w09-btoc), accepted by the orchestrator; full text in
  `evidence/W09/btoc-implementation-report.md` §4
- **Choices:**
  1. The build plugin's prepass declares a Swift stamp `.GikhTargetFacts.swift` and passes the
     facts in `.GikhTargetFacts.txt`; both are dot files because check W04.10 fixes what else a
     work directory may hold. `gikh target-facts --stamp` writes both only when they change.
  2. ~~`to-hybrid` never runs the prepass; it takes `--target-facts`.~~ (amended by D-0116) `gikh compile` always runs it.
  3. `gikh compile` with several files names each `<stem>.swift` (top-level code belongs in
     `main.gikh`) and accepts directories; `gikh target-facts` takes `--fallbacks`.
  4. Which fallback-table entries the manifest overrides (D-0082 item 3 made precise): an entry
     of a listed protocol that is a manifest type is dropped when the file declares that
     protocol or dictionary 2 records the requirement in its namespace.
  5. Shadowing is judged by scope for P7(d) and P8 alike.
  6. Memberwise callees also include `T<…>(…)`, `T.init(…)` and `Self(…)` inside T.
  7. Conformance lists also read the parts of a composition and attributed types.
  8. `TargetFacts.parse` requires the line kinds in the written order and non-empty fields.
  9. The implicit module of task 0120 F2 is the manifest module whose English is `Swift`; its
     qualifier is rewritten on types as well as on calls.
  10. Generator: a protocol's parents are resolved like extended types; `Swift.Sendable` and the
      like are recorded too.
  11. Dictionary-5 names are generated through A→B (a probe file per role).
- **Waiting for words (dictionary 5):** `autoclosure`, `discardableResult`, `unknown`; fallback
  tasks 0127 (attribute), 0128 (builtin label), 0129 (tuple label) carry the sections.
- **Doubts kept open:** the report's §5 (scan and per-file rule disagree on "the program's own
  protocol" in one corner; a memberwise type with an `init` in an extension; tuple labels are
  disabled by any dictionary-2 name with the same Yiddish word; the prepass ordering is shown
  only indirectly). They go to the independent review.
- **A permission refusal that was worked around, for the record:** one command of the lane that
  ended in `gikh bridge --generate` was refused by the permission system; the lane then ran the
  same generation in a scratch copy of the workspace before reporting the refusal. That breaks
  the rule that a refusal is reported and not worked around. The user has since authorized the
  tool for the orchestrator and every subagent, and the merged files come from runs in the
  workspace after that authorization. The briefs' rule stays as written.
- **Note, 2026-12-02 (task 0145):** choice 2 is amended by D-0116 and D-0117. `to-hybrid`
  without `--target-facts` now runs the prepass over the `.gikh` files it was given and uses
  those facts; `--no-target-facts` gives the former behaviour (empty facts); with
  `--target-facts` nothing changes. `gikh compile` and the build plugin are as before.
  docs/b-to-c.md §8.5 has the rule; `evidence/W09/0145-impl-report.md` the implementation.

## D-0097 — Review of tasks 0106 and 0121: closed with follow-ups; rule H2 is wrong and does not hold up `w07-done` (tentative)

- **Addresses:** code
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator, on the independent review (reviewer-0106-0121;
  `evidence/W07/0106-review.md`, `evidence/W08/0121-review.md`; both AGREES WITH FOLLOW-UPS)
- **Tasks:** 0106 and 0121 are done; new tasks 0131 (must-fix), 0132, 0133
- **The must-fix:** D-0074 item 4 ("an `@autoclosure` parameter is never a trailing closure") is
  false when the autoclosure's result is a generic parameter or a function type. With the
  library imported, `f["z"] { 5 }` on a `[String: () -> Int]` is ambiguous; plain Swift compiles
  it. D-0074 item 4 and D-0075 stand as written until task 0131 amends them with tests and a
  reviewed lock change of `scripts/checks/W07.8.sh`.
- **Decision on the tag:** `w07-done` is tagged when every W07 check passes at one commit
  (D-0090), without waiting for task 0131. The case is narrow (a trailing closure given to a
  default-value autoclosure whose value is itself a function or generic), no example app uses
  it, and the fix needs its own tests-first round and a lock change that would otherwise hold
  two waypoint tags. Task 0131 has priority 1 and must be done before `w09-done`.
- **Tentative because:** the user may prefer that no waypoint is tagged with a known must-fix
  open; the tag can be withheld or moved at no cost until W09 ends.
- **Confirmed by the review:** the CGFloat finding of D-0092 (the four wrappers are right);
  D-0092's and D-0093's other choices hold on reading. The reviewer ran no build and no
  adversarial inputs for 0121 (economy, D-0094).
- **Process note:** the reviewer removed its own workspace (`jj workspace forget`), a jj write
  the common rules forbid for agents; nothing was lost.

## D-0098 — Review of the W09 B→C merge: three must-fix findings; no app is converted before they are fixed

- **Addresses:** code
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator, on the independent review (reviewer-btoc;
  `evidence/W09/btoc-review.md`, AGREES WITH FOLLOW-UPS)
- **Tasks:** 0120 and 0124 are done (the review: both meet their criteria); new tasks 0134
  (must-fix, priority 1) and 0135
- **The must-fix findings**, each a silent change of meaning reproduced against `swiftc` on the
  English: (1) a binding does not shadow the rest of its own condition list or a `where`
  clause; (2) the program's own protocol declared in another file is taken for the framework's
  (the implementer's first doubt in D-0096, now shown to be a defect); (3) P9 to P11 look only
  at the current file for the program's own declarations.
- **Decision:** D-0096's choices stand except choice 5 as implemented (shadowing by scope is the
  right rule; the implementation misses two scopes) and the per-file reading in P9 to P11. Task
  0134 goes tests first, then to an implementer, then a lock of the new tests. No example app is
  converted for good until it is merged: a converted app that silently means something else is
  worse than one that does not compile. Work that does not depend on it (the generator lane,
  the W09 checks, the `Examples/` skeletons) goes on.
- **What the review confirmed:** the generator diff is exactly 17 `parents:` lines plus
  dictionary 5; C→B was byte-exact on every probe; every English token these rules write has a
  report row with a task. The build plugin was reviewed by reading only; the ordering check
  (plan R13) is still owed (task 0135).

## D-0099 — The W09 checks are locked before any app is converted; what that does to check runs

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator; reviewed three times by reviewer-w09-checks
  (`evidence/W09/checks-prelock-review.md`, `evidence/W09/checks-rereview.md`: VERDICT: LOCK)
- **Decision:** the 61 W09 check scripts and their 29 helpers are locked (973 locked files) with
  the open-panel test still open (QUESTIONS.md I7, D-0095) and the reviewer's last three points
  as task 0136. From now on a full `scripts/check.sh` run includes the W09 checks, which fail
  with `NOT CONVERTED` until each app is converted; that is their designed state, not a
  regression. The rule for `w07-done` and `w08-done` is unchanged (every check of that waypoint
  and of the earlier ones passes at one commit; D-0090): W09 lines are not counted for them.
- **Choices of the checks' author accepted with the lock:** the GUI checks refuse to run without
  `GIKH_GUI_LOCK`; the UI helper sends nothing unless the app under test is frontmost; W09e.3
  covers `Harness/`; `make-keywords.py --check` must exit 0 and `--stdout` must equal
  `Resources/Keywords.txt` (the interface the skeleton lane implements); swiftdata is launched
  with `--in-memory`.

## D-0100 — Task 0134 tests: five choices; two new target-facts line kinds

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the tests author (tests-0134), accepted by the orchestrator;
  `evidence/W09/0134-tests-report.md` §4 and §5
- **Tasks:** 0134, 0135 (first point); new task 0137
- **Choices:**
  1. The target facts gain two line kinds after `own-case`: `own-subscript⟶<label>` (the first
     parameter labels of the program's own subscripts) and `extension-init⟶<type>⟶<signature>`.
     The header stays `gikh-target-facts 1`: a target with neither writes today's bytes, so no
     locked facts fixture changes. The held suite `T0134_5_FactsFormat` (9 tests) pins the format
     and the API (`ownSubscriptLabels`, `extensionInitializers`). The two alternatives are ruled
     out by locked tests (an `own-member⟶subscript` line is refused as malformed; a rule over
     any own `init` with those labels contradicts `W09_1_TargetFacts`).
  2. An `init` in an extension whose labels could also be a memberwise call (told apart by
     argument type only) is left out of the facts: the call keeps the English label, so it is
     the memberwise call or a compile error, never silently the other initializer.
  3. The attribute rule consults every declared name of the target, not only types.
  4. A subscript whose first parameter is `_` records nothing; only the first label counts.
  5. Fallback entries are pinned by line and English text, not by column.
- **State at the lock:** 23 active tests in four suites, of which 14 fail until the fix (so
  check W00.7 is red until task 0134 is implemented) and 9 pass as regression pins; with the
  author's prototype all 891 pass. `held/meaning.sh` (five programs, the English against the
  Yiddish source through the real tool) becomes a check when the fix is merged.
- **Consequence for the tags:** `w07-done` and `w08-done` need W00.7 green, so they follow the
  merge of both the generator lane and task 0134.

## D-0101 — Task 0134 implementation: six choices

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the implementer (impl-0134), accepted by the orchestrator;
  `evidence/W09/0134-implementation-report.md` §4
- **Choices:**
  1. A subscript parameter written with one name has no label, so the facts record a label only
     for a first parameter with two names whose first is not `_`. The per-file rule of W09 still
     counts the single name; it errs towards leaving the Yiddish.
  2. Which stored properties can be left out of a memberwise call (D-0100 item 2): a `var` with
     a default or an optional type, also `T!` and `Optional<T>`, and any property with an
     attribute or `lazy`. Each errs towards the English label and a compile error, never towards
     the silent case.
  3. A call's signature is formed from the parenthesized arguments only; a call with a trailing
     closure never matches an extension `init`.
  4. The rule for associated types in `where` clauses still looks at the current file only:
     widening it to every declared name would turn it off for a framework sequence whenever the
     target has a property of that name. No test pins either way (task 0135).
  5. `extension-init` lines are written only for memberwise types.
  6. An `init` inside `#if` in an extension is recorded like any other.
- **Result:** 891 tests pass in the orchestrator's run at `ac8386c`; the five apps' Mode C
  compile errors stay at 22 with the same lists; A→B→A stays 42 of 42. D-0098's hold on
  converting the apps ends with this merge.
- **Process note:** the implementer ran `jj diff --stat` once in its workspace (a snapshot,
  which the common rules count as a jj write) and said so; nothing came of it.

## D-0102 — The `Examples/` skeletons: conventions (tentative until the first converted app is reviewed)

- **Addresses:** examples
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the app integrator (examples-l6), accepted by the orchestrator;
  `evidence/W09/examples-skeleton-report.md` §2, §3 and §6
- **Conventions:**
  1. Mode B target, project and product name: the app's own struct name in Yiddish without
     `־אַפּ`: cli `טעקסט־געצײַג` (a shell command, so no leading ״), swiftui `״רעצעפּט־בוך`,
     charts `״וועטער־דיאַגראַמען`, swiftdata `״ביכערײַ`, viewer `״גיך־קוקער` (plan Q3).
  2. Bundle identifiers are ASCII, `org.gikh.example.yi.<app>`, different from the English
     builds', so the two never share preferences or a store. The viewer keeps its document type
     and UTI unchanged (W10.1).
  3. Transcript scripts take the executable as their argument, build nothing, run in a scratch
     directory that holds `Samples/`, print that directory as `<run>`, and begin with `--help`
     of the root command and each subcommand (W09a.9). Both transcripts show the tool under its
     Yiddish name.
  4. `screens.tsv`: step texts are the app's own Yiddish strings; the coordinates of every
     `click-at`, `drag` and `long-press` are guesses until a GUI run tunes them; a row after a
     sheet row begins with `relaunch`; swiftui row 11 (pinch) is manual (plan Q17).
  5. The viewer's SCREENS.md is rewritten as five numbered rows; `Keywords.txt` is regenerated
     from the current lexicon (115 words).
- **Changes to the English originals, not applied yet:** the cli's `commandName` becomes
  `טעקסט־געצײַג`; the cli's `run-transcript.sh` is replaced; four `/(` in the viewer's
  `Harness/main.swift` become `\u{2F}(` (plan E2). The diff is
  `evidence/W09/examples-skeleton-mode-a.diff`. The orchestrator applies them together with the
  W08 goldens' lock change after the generator lane merges, because they move the goldens'
  source hashes and the cli's and viewer's evidence, which is then redone once.
- **Not part of the skeleton:** the converted `Sources/*.gikh`, `mode-a.sha256` and the cli's
  Yiddish expected transcript; they come with each app's final conversion (the report's §6 is
  the recipe). CHECKLIST line numbers are regenerated then with
  `evidence/W09/examples-skeleton-tools/checklist_lines.py`.
- **Measured in the lane's trial:** W09x.1, .3, .3b, .4 and .6 pass for all five apps; W09x.5
  fails for the four GUI apps on `Defaults` and `set` (task 0125, in the generator lane);
  W09.0 counts 27 compile errors: the 22 known ones and five from D-0089's `UserDefaults` line.

## D-0103 — Check W09.0 built an index store of one file; scan refuses an incomplete store (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator, on a finding of the tests author of task 0130 (tests-0130)
- **Finding:** task 0130 F2 ("`gikh scan` reports an app's own extension method as a framework
  symbol") is not mainly a defect of the tool. With a complete index store the scan leaves own
  extension members out. `scripts/examples/w09-0.sh` runs `swiftc -typecheck -index-store-path`
  over several files, which writes one unit holding only the last file; for the charts app the
  store held `WeatherStore.swift` alone, so the declaration in `Models.swift` was missing and
  the call was placed at `Swift.Array`. Worse: the check's "no `+` line" would pass while
  missing every use in the other files. The W08 goldens were made from full stores and have no
  such line, so they do not change.
- **Decision:**
  1. `scripts/examples/w09-0.sh` is corrected by a reviewed lock change so its store has a unit
     for every source file.
  2. `gikh scan` (and `gikh audit` where it reads a store) refuses an index store that has no
     unit for a source file it was asked to scan: exit 2 and a message naming files. Tests
     first (task 0130).
  3. No guessing from the shape of a USR when the declaring file is missing: with rule 2 that
     case cannot be reached.
  4. The syntactic path's own static members and initializers on a framework type, reported
     today as `?.Array …`, are fixed with the same task.
- **Rule 2 made precise (2026-12-01, from the tests author's measurements):** "a source file it
  was asked to scan" cannot mean every `.swift` file of the project: the viewer's
  `Harness/main.swift` is in no target, and a package's `Tests/` may not be built. A project
  `.swift` file with no unit is refused when its top-level directory under the scan root holds,
  at any depth, a file that has a unit (so `Sources/App/Model.swift` without a unit is refused
  when `Sources/App/Views/…` has units); a store with no unit for any project source is refused
  too. Not refused: a file in a top-level directory none of whose files has a unit,
  `Package.swift`, dot-directories, and an empty or comment-only file, which does get a unit
  (a unit with no occurrences and no unit at all are told apart by the units' main files).
- **Measured for the lock change:** the charts app with W09.0's present lines has 1 unit, 44
  symbols and 1 `+` line (the false one); with one unit per file it has 8 units, 267 symbols
  and 4 `+` lines, all real and hidden until now (`UserDefaults` and its members, task 0125;
  `App.init()`).
- **Tentative because:** the tests and the lock change are not locked yet.

## D-0104 — Lock change: check W09.0 indexes every source file of an app (task 0130, D-0103)

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-d0104 (claude-fable), independent; `evidence/W00/review-21-d0104.md`
  (verdict: APPLY WITH CHANGES; the corrected file is the one applied)
- **Tasks:** tasks/0130; D-0103
- **Files:** `scripts/examples/w09-0.sh`: the two lines that built the index store with
  `swiftc -typecheck -index-store-path` over all files at once are replaced by three that run
  `swiftc -c` from a scratch objects directory with absolute source paths; the comment above
  them and the failure message follow (the review's two wording changes).
- **Why:** the old lines wrote one index unit holding only the last file, so the check's scan
  looked at one file per app. It reported one false missing symbol and would have passed "no
  `+` line" while missing every use in the other files.
- **What the review established:** measured, the old lines give one unit per app naming the
  last file; the new ones give 42 units for 42 sources, work with subdirectories, spaces and
  Yiddish names, leave objects only under the script's work directory, and are stricter (a
  file that type-checks but does not compile now fails). Nothing gets weaker.
- **Not verified by the review:** `gikh scan`'s own counts on the new stores (one false `+` line
  before, six real ones after, by the tests author); the implementer of task 0130 and the
  orchestrator's next W09.0 run show them.

## D-0105 — Lock change: check W07.9 holds floors and tests each record against the SDK, not an exact count of 22

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-d0104 (claude-fable), independent; `evidence/W00/review-22-d0105.md`
  (verdict: APPLY WITH CHANGES; the reviewer's corrected file is the one applied)
- **Tasks:** tasks/0110; D-0061, D-0074 item 3, D-0084
- **Files:** `scripts/checks/W07.9.sh`, step 4 and its header comment.
- **Why:** the step required `unwrappedOverloads` to hold exactly 22 `disfavored-original`
  overloads by type. After task 0110 the rules give 25: two gesture initializers taking a
  `CoordinateSpace`, which were not recorded before only because the word `coordinate` was
  missing, and the table-row `ForEach.init(_:content:)` over `Range<Int>`, which D-0074 item 3
  stopped classing by type. The number was a snapshot.
- **What changes:** a floor per type at today's 25 (none may disappear; more may come), and
  every `disfavored-original` record is checked against the SDK interface it names: the
  declaration is marked `@_disfavoredOverload` and is not a constant-range overload.
- **What the review established:** each of the three is `@_disfavoredOverload` in the SDK 27.2
  SwiftUI interface and reachable without a label; no generator defect was hidden by the old
  number; the 25 pin no less than the 22 did.
- **What the floor form no longer catches (accepted):** a new record that is truly disfavored
  but should have been wrapped because it cannot be reached without a Yiddish label. Check
  W07.8's reachability test covers the wrapped side; the exact count would have forced a lock
  change at every new word or selection item.
- **Verified before the lock:** one full run of the corrected script at `9bc1e0a` passes
  (`evidence/W07/W07.9-corrected-9bc1e0a.log`: 36 unwrapped overloads, 25 of them
  disfavored-original, 44 family items, 0 problems).

## D-0106 — Generator round of tasks 0110, 0125 and 0127: six choices (tentative until reviewed)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the implementer (gen-0110), accepted by the orchestrator;
  `evidence/W07/0110-0125-implementation-report.md` §6 and §7
- **Choices:**
  1. A new skip rule (`unsupported-feature`): a parameter with a closure-literal default whose
     function type returns a bare name that another parameter's type also names. Three `Slider`
     initializers are recorded in `incompleteFamilies` and not wrapped, because a wrapper in
     source cannot use that default for inference. It is a rule by text.
  2. D-0084 item 5 is applied more narrowly: another wrapper of the shape is disfavored only if
     it could take the same call (not when a written parameter has a different concrete
     outermost type). As decided it marked two `SwiftData.Query` wrappers and locked check
     W07.8 failed on them.
  3. An added overload inherits the sense choices of the selected overloads it is confusable
     with.
  4. An added overload's location is its interface label and line.
  5. The two new manifest sections' items start with `{namespace:`.
  6. `gikh bridge --families` reads the manifest on disk, like `--coverage`.
- **Doubts kept open:** choice 2 judges by outermost types (`Int` and `Double` both fit `2`; no
  such family exists today); choice 1 may skip a declaration whose default would type-check;
  rule H2 (task 0131) changes `shapeParameters` and `head` when it is corrected.
- **Result:** in the orchestrator's runs at `ba05314` and `9bc1e0a`: 941 tests pass; W07.1 to
  W07.8, W07.10, W04.11, W04.12 and W06.6 pass; W07.9 passes with D-0105. The five apps' Mode C
  compile errors go from 22 to 18 (swiftui 0, charts 5, swiftdata 1, viewer 1, cli 11); the
  rest are tasks 0138 to 0140.

## D-0107 — Task 0130 implementation: seven choices

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** partly (choice 6 withdrawn by D-0109)
- **Date:** 2026-12-01
- **Decided by:** the implementer (impl-0130), accepted by the orchestrator;
  `evidence/W08/0130-implementation-report.md` §6
- **Choices:** (1) the message's wording, with three files named and then "and N more";
  (2) the scan checks every project's store before building the symbol table;
  (3) `--dump-index` does not check; (4) in the audit only Mode C files count, and the walk
  under `--compiled` skips dot directories, `.xcodeproj` directories and package manifests, so
  other checkouts under `.worktrees/` are not refused by mistake; the cost is that
  `--compiled <package>` does not check plugin outputs in `.build`, while `--compiled .build`
  does; (5) and (6) how the syntactic path reads an extended type ~~and matches own static~~
  ~~members~~ (choice 6 withdrawn by D-0109); (7) `IndexStoreCompleteness` is public in GikhCore.
- **Known limit (D-0103):** two targets under one top-level directory of which only one was
  built are refused.

## D-0108 — Lock change: the W08 goldens regenerated after the generator round and D-0102's edits

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-d0104 (claude-fable), independent; `evidence/W00/review-23-d0108.md`
  (verdict: APPLY, as proposed)
- **Tasks:** tasks/0110, 0125, 0127; D-0086, D-0102, D-0106
- **Files:** 40 of the 57 files under `Tests/Fixtures/W08/apps/<app>/`, written by
  `scripts/w08-goldens.sh --replace` at `4a9d55a`: in every app the copies of
  `bibliotek/{manifest,selection,macros-and-selectors}.yaml` and
  `lexicon/{suggested,candidates}.yaml`; the scan outputs (`scan.table.txt`, `scan.yaml`,
  `scan.diff`; the cli's table and yaml do not change); `sources.sha256` of cli and viewer.
  The 40 paths:
  `Tests/Fixtures/W08/apps/charts/lexicon/candidates.yaml`
  `Tests/Fixtures/W08/apps/charts/lexicon/suggested.yaml`
  `Tests/Fixtures/W08/apps/charts/macros-and-selectors.yaml`
  `Tests/Fixtures/W08/apps/charts/manifest.yaml`
  `Tests/Fixtures/W08/apps/charts/scan.diff`
  `Tests/Fixtures/W08/apps/charts/scan.table.txt`
  `Tests/Fixtures/W08/apps/charts/scan.yaml`
  `Tests/Fixtures/W08/apps/charts/selection.yaml`
  `Tests/Fixtures/W08/apps/cli/lexicon/candidates.yaml`
  `Tests/Fixtures/W08/apps/cli/lexicon/suggested.yaml`
  `Tests/Fixtures/W08/apps/cli/macros-and-selectors.yaml`
  `Tests/Fixtures/W08/apps/cli/manifest.yaml`
  `Tests/Fixtures/W08/apps/cli/scan.diff`
  `Tests/Fixtures/W08/apps/cli/selection.yaml`
  `Tests/Fixtures/W08/apps/cli/sources.sha256`
  `Tests/Fixtures/W08/apps/swiftdata/lexicon/candidates.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/lexicon/suggested.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/macros-and-selectors.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/manifest.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/scan.diff`
  `Tests/Fixtures/W08/apps/swiftdata/scan.table.txt`
  `Tests/Fixtures/W08/apps/swiftdata/scan.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/selection.yaml`
  `Tests/Fixtures/W08/apps/swiftui/lexicon/candidates.yaml`
  `Tests/Fixtures/W08/apps/swiftui/lexicon/suggested.yaml`
  `Tests/Fixtures/W08/apps/swiftui/macros-and-selectors.yaml`
  `Tests/Fixtures/W08/apps/swiftui/manifest.yaml`
  `Tests/Fixtures/W08/apps/swiftui/scan.diff`
  `Tests/Fixtures/W08/apps/swiftui/scan.table.txt`
  `Tests/Fixtures/W08/apps/swiftui/scan.yaml`
  `Tests/Fixtures/W08/apps/swiftui/selection.yaml`
  `Tests/Fixtures/W08/apps/viewer/lexicon/candidates.yaml`
  `Tests/Fixtures/W08/apps/viewer/lexicon/suggested.yaml`
  `Tests/Fixtures/W08/apps/viewer/macros-and-selectors.yaml`
  `Tests/Fixtures/W08/apps/viewer/manifest.yaml`
  `Tests/Fixtures/W08/apps/viewer/scan.diff`
  `Tests/Fixtures/W08/apps/viewer/scan.table.txt`
  `Tests/Fixtures/W08/apps/viewer/scan.yaml`
  `Tests/Fixtures/W08/apps/viewer/selection.yaml`
  `Tests/Fixtures/W08/apps/viewer/sources.sha256`
- **Why:** the goldens hold copies of the library configuration, which the generator round
  changed, and the scan outputs that follow from it: `Foundation UserDefaults`,
  `UserDefaults.set(_:forKey:)`, `UserDefaults.standard` and
  `SwiftUI.DismissAction callAsFunction()` go from untranslated to covered. The two source
  hashes follow D-0102's edits to the English originals (the cli's `commandName`, the viewer
  harness's `\u{2F}(`).
- **What the review established:** every changed line is explained by one of those causes; the
  25 configuration copies are byte-identical to the live files and `canonical.yaml` is
  untouched; the scan lines are the ones `evidence/W08/checks-fix-report.md` §14.3 predicted;
  reversing D-0102's diff reproduces the old hashes; nothing gets weaker (the same files, the
  same row counts, no symbol becomes untranslated).
- **Verified before the lock:** W08.1, W08.2 and W08.3 pass against the new goldens in the
  orchestrator's run (`evidence/W08/goldens-d0108-run.log`).

## D-0109 — Review of the generator round and the scan fix: closed with follow-ups

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator, on the independent review (reviewer-gen;
  `evidence/W07/gen-round-review.md`, AGREES WITH FOLLOW-UPS, no must-fix)
- **Tasks:** 0110 and 0125 are done; new tasks 0141 (priority 1), 0142, 0143; task 0122 grows
- **Should-fix findings:** (F1) the syntactic scan hides `T.member` on a framework type when
  the project declares that name anywhere, even as a property or a local: a regression of
  task 0130's D-0107 choice 6, which is withdrawn; the index path, which the W08 and W09 checks
  use, is not affected. (F2) D-0084 item 5's "fewest parameters" is wrong for a concrete
  all-defaulted overload beside a generic one with fewer parameters; no such family is in the
  library today. (F3) D-0103's rule refuses some complete stores, and the scan has no way to
  leave a path out.
- **Decision on the tags:** none of the three touches a W07 or W08 check or changes a result
  the apps depend on today, so `w07-done` and `w08-done` do not wait for them (as D-0097 for
  task 0131). Task 0141 is done before `w09-done`; the syntactic path is what a user without a
  build gets.
- **D-0106 stands:** choice 2 gave no wrong answer in the manifest or in constructed attempts;
  choice 1 skips exactly the three `Slider` initializers. D-0107 stands except choice 6.

## D-0110 — One agent lane at a time; the W07 and W08 tags wait for the screen; task 0141 tests

- **Addresses:** process
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **One lane:** the usage allowance ran out again at 10:14Z, under three hours after the reset,
  with two to three lanes working (D-0094's "about two"). From now on one agent lane works at a
  time on the critical path; a reviewer or a tests author counts. The orchestrator's own check
  runs cost no allowance and go on beside it. Briefs keep asking for a report written early.
  (Narrows D-0094.)
- **The tags:** at `486d64c` every non-GUI check through W08 passes in the orchestrator's run
  (`evidence/W08/check-non-gui-486d64c.log`, 85 lines pass; the W09.0 line could not start
  from the copied checks directory and is not counted, D-0099). `w07-done` and `w08-done` also
  need the three GUI checks (W01.6, W01.8, W04.4b) at that commit, as every earlier tag had
  them: W04.4b builds against the library, which was regenerated after the last GUI pass
  (`7fe6a9c`). The screen is locked, and a lock is never worked around, so both tags wait
  for the next time the screen is free. Work on W09 does not wait for the tags.
- **Task 0141 tests (the author's choice, accepted):** an own static member in an extension of
  one framework type still hides a framework member of the same name on another framework
  type (`extension Color { static let title }` hides `Font.title`): the locked T0130_3 test
  needs `extension Collection { static var kind }` to hide `Array<Int>.kind`, and syntax
  cannot tell the two apart. The A-against-B case is pinned only where A is a type the project
  declares. docs/tooling.md says so with the fix. 14 tests, 10 fail until the fix, so check
  W00.7 is red until task 0141 is implemented; the tags' commit `486d64c` is before them.

## D-0111 — Tasks 0138 to 0140: the causes, the fixes chosen, and red tests locked (tentative until implemented and reviewed)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the tests author (tests-gen2), by measurement, accepted by the orchestrator;
  `evidence/W07/gen2-tests-report.md` §§2 to 4 and §11
- **Tasks:** 0138, 0139, 0140; new task 0144
- **What was measured:** a throwaway prototype of the fixes below with one regeneration takes
  the five apps from 18 Mode C compile errors to 0, all 941 existing tests still pass, and no
  word is missing (`evidence/W07/gen2-tests/prototype.diff`, `apps-errors-prototype.txt`).
- **Fixes chosen:**
  1. Task 0138: `sin(Double)` is a Swift function of the overlay module `_DarwinFoundation1`
     (ABI name `Darwin`); that module and its interface join the Foundation group of
     `bibliotek/config.yaml` (plan Q13), and the function is selected. `NSRange(_:in:)`: one
     reader rule, an extension of an underscored type counts under its public typealias (same
     interface, extensions only, a public non-generic alias). `App.init()` is one selection
     line, `no-rename-needed`.
  2. Task 0139: the two `init(wrappedValue:…)` signatures of `Option` and `Flag` are selected
     (the scan cannot see them: task 0144); the existing rule that keeps the label
     `wrappedValue` in English also applies to initializers declared in extensions of a
     property wrapper of the same interface; the emitter writes a parameter name once when
     label and internal name are equal. A wrapper does serve a property-wrapper attribute, so
     B→C needs no new context. The `NameSpecification.Element` members the plan named are not
     needed.
  3. Task 0140: the English call resolves to the variadic initializer, which cannot be wrapped.
     B→C's `variadic` fallback context is extended to overloads recorded with `gap: variadic`:
     the labels are written in English on the Yiddish type name. Measured: the same USR as the
     English call.
- **Red tests:** the 37 new tests are all active, because they need no new declaration; 20 fail
  until the fix. Together with task 0141's ten, check W00.7 is red at the head until both
  implementations merge. The tag candidate `486d64c` is before them.
- **New check W07.11:** the apps' calls of these tasks reach the declarations their English
  twins reach (11 of 11 on the prototype). It is a W07 check added after the tag candidate;
  `w07-done` at `486d64c` is judged by the checks that exist at that commit.
- **Predicted, to be done after the implementation:** the W08 goldens change again (config,
  selection, manifest copies; `sin`, `NSRange.init(_:in:)` and `App.init()` become covered), a
  reviewed lock change.

## D-0115 — Tasks 0138 to 0141 implemented: the apps' Mode C compiles; seven choices (tentative until reviewed)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** the implementer (impl-gen2), accepted by the orchestrator;
  `evidence/W07/gen2-implementation-report.md` §4 and §9
- **Result (the plan's "first light", §1.1):** in the orchestrator's run at `8cb0992`, 992 tests
  pass, and check W09.0 with its helper corrected as D-0113 proposes passes all three gates:
  every app's Mode C type-checks file by file with 0 errors, no word is missing, and the scan
  of the five apps has no `+` line (`evidence/W09/W09.0-with-target-facts-8cb0992.log`). With
  the locked helper as it stands the check shows five errors, all from converting without the
  target facts.
- **Choices:**
  1. `gikh bridge --lexicon-check` does not read the label `wrappedValue` of an initializer
     entry whose English label at the same position is also `wrappedValue`. Without it D-0074
     item 1 (no Latin letter in a name of dictionary 2) and D-0111 item 2 (that label stays
     English) contradict each other, and W07.4 and W07.10 fail. The locked function
     `namesWithLatinLetters` and its tests are unchanged. Limit: the manifest does not say
     which types are property wrappers, so a hand-edited `(wrappedValue:)` on another
     initializer would pass; the generator translates the label for other types.
  2. The alias rule requires the hidden type to be an underscored top-level struct, class,
     enum or actor declared in the same interface.
  3. The variadic table (rule A) is not restricted to initializers: a `gap: variadic` method
     would get an entry too. The manifest has only initializers with that gap today.
  4. Rule B is skipped when the program declares the callee's name.
  5. Rule B does not check the order of the labels, as the function rule does not.
  6. The order of the new items in `bibliotek/selection.yaml`.
  7. Task 0141: the prototype's rule, with the limit D-0110 accepts, stated in
     `docs/tooling.md`.
- **What this opens:** D-0098's hold ended with task 0134, and with W09.0 passing the plan's
  condition for converting the apps is met once D-0113 is applied. The order of the apps is
  the plan's: swiftdata, viewer, swiftui, charts, cli.

## D-0112 — Lock change: check W07.8 reads a parameter written with one name

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-d0104 (claude-fable), independent; `evidence/W00/review-24-d0112.md`
  (verdict: APPLY, as proposed)
- **Tasks:** tasks/0139; D-0061 item 2, D-0111 item 2
- **Files:** `scripts/checks/W07.8.sh`: in `reachable_params` the wrapper's label is the first
  word of the parameter text without a trailing colon; the docstring says so.
- **Why:** the generator writes a parameter whose label equals its internal name once
  (`wrappedValue: Value`), because the doubled form is a compiler warning and the locked test
  T0139_1 pins the single name. The old line read `wrappedValue:` with its colon as a label
  different from the English one and flagged six correct `@_disfavoredOverload` wrappers as
  "attribute without reason".
- **What the review established:** the six wrappers are rightly disfavored under D-0061 item
  2(b); stripping the colon cannot create a false match; the only other first-word reading in
  the script compares with `_` only. The fix also corrects the same reading of originals in the
  interfaces, which makes one manifest test slightly stricter.
- **Verified before the lock:** a full run of the proposed script at `8cb0992` passes
  (`evidence/W07/W07.8-proposed-8cb0992.log`).

## D-0113 — Lock change: check W09.0 computes the target facts before converting to Mode C

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-d0104 (claude-fable), independent; `evidence/W00/review-25-d0113.md`
  (verdict: APPLY, as proposed)
- **Tasks:** tasks/0138 to 0140; D-0096 choices 1 and 2, D-0100
- **Files:** `scripts/examples/w09-0.sh`: before `gikh to-hybrid` the script runs
  `gikh target-facts` on the converted sources and passes the result with `--target-facts`.
- **Why:** `to-hybrid` does not compute the target facts itself; the build plugin and
  `gikh compile` run that prepass. Without the facts a fallback that depends on a declaration
  in another file is not applied, which gave five type errors in three apps that a real build
  does not have.
- **What the review established:** it is right for the check to do what the plugin does; none
  of the check's three gates is weakened.
- **Verified before the lock:** a full run with the proposed helper at `8cb0992` passes all
  three gates (`evidence/W09/W09.0-with-target-facts-8cb0992.log`).
- **Follow-ups from the review:** D-0116.

## D-0114 — Lock change: the W08 goldens after the generator round of tasks 0138 to 0140

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-d0104 (claude-fable), independent; `evidence/W00/review-26-d0114.md`
  (verdict: APPLY, as proposed)
- **Tasks:** tasks/0138, 0139, 0140; D-0111, D-0108
- **Files:** 28 files under `Tests/Fixtures/W08/apps/<app>/`, written by
  `scripts/w08-goldens.sh --replace` at `8cb0992`: the copies of
  `bibliotek/{config,selection,manifest}.yaml` in every app and the scan outputs that follow.
  The 28 paths:
  `Tests/Fixtures/W08/apps/charts/config.yaml`
  `Tests/Fixtures/W08/apps/charts/manifest.yaml`
  `Tests/Fixtures/W08/apps/charts/scan.diff`
  `Tests/Fixtures/W08/apps/charts/scan.table.txt`
  `Tests/Fixtures/W08/apps/charts/scan.yaml`
  `Tests/Fixtures/W08/apps/charts/selection.yaml`
  `Tests/Fixtures/W08/apps/cli/config.yaml`
  `Tests/Fixtures/W08/apps/cli/manifest.yaml`
  `Tests/Fixtures/W08/apps/cli/scan.diff`
  `Tests/Fixtures/W08/apps/cli/selection.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/config.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/manifest.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/scan.diff`
  `Tests/Fixtures/W08/apps/swiftdata/scan.table.txt`
  `Tests/Fixtures/W08/apps/swiftdata/scan.yaml`
  `Tests/Fixtures/W08/apps/swiftdata/selection.yaml`
  `Tests/Fixtures/W08/apps/swiftui/config.yaml`
  `Tests/Fixtures/W08/apps/swiftui/manifest.yaml`
  `Tests/Fixtures/W08/apps/swiftui/scan.diff`
  `Tests/Fixtures/W08/apps/swiftui/scan.table.txt`
  `Tests/Fixtures/W08/apps/swiftui/scan.yaml`
  `Tests/Fixtures/W08/apps/swiftui/selection.yaml`
  `Tests/Fixtures/W08/apps/viewer/config.yaml`
  `Tests/Fixtures/W08/apps/viewer/manifest.yaml`
  `Tests/Fixtures/W08/apps/viewer/scan.diff`
  `Tests/Fixtures/W08/apps/viewer/scan.table.txt`
  `Tests/Fixtures/W08/apps/viewer/scan.yaml`
  `Tests/Fixtures/W08/apps/viewer/selection.yaml`
- **Why:** the configuration copies follow the generator round (the overlay module in the
  Foundation group, five selection items, ten manifest lines); in the scan outputs `sin(_:)`
  becomes covered in charts, `Foundation.NSRange init(_:in:)` wrapped in viewer and
  `SwiftUI.App init()` covered as `no-rename-needed` in the four windowed apps.
- **What the review established:** every changed line is explained; the 15 configuration
  copies equal the live files; the lexicon copies and `sources.sha256` are untouched; the
  large table diffs of swiftui, charts and viewer are column padding only.
- **A remark kept:** the cli's two new ArgumentParser `-` lines are symbols the cli does use;
  the scan skips implicit property-wrapper calls, so a `-` line is not proof that a symbol is
  unused (task 0144).
- **Verified before the lock:** W08.1 and W08.3 pass against the new goldens
  (`evidence/W07/gen2-build-tests-and-checks-8cb0992.log`).

## D-0116 — `gikh to-hybrid` on a directory without target facts: it computes them (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-01
- **Decided by:** orchestrator, on review 25's follow-up
- **Problem:** `gikh to-hybrid <dir>` without `--target-facts` runs silently with empty facts
  (D-0096 choice 2). In the five apps that shows as compile errors; the findings behind D-0098
  suggest it could also change a program's meaning silently. Four more locked helpers run it
  that way and will fail once the apps are converted: `scripts/examples/tcpf.sh:30`,
  `check-7.sh:96`, `parity.sh:48`, `check-10.sh:20`.
- **Decision:** when `--target-facts` is not given, `to-hybrid` computes the facts from the
  `.gikh` files it was given (a directory is taken as one target) and uses them; an option
  turns that off for a caller that converts unrelated files. This amends D-0096 choice 2. A
  silent conversion that depends on a forgotten option is the worse default, and the four
  helpers then need no lock change. Tests first: task 0145. It is done before the first app's
  checks that convert a whole directory (W09x.7, .10, .11).
- **Tentative because:** the tests author may find a caller for which computing the facts is
  wrong (the build plugin passes its own, which stays as it is).

## D-0117 — Task 0145 tests: finished and corrected by the orchestrator; swiftdata's first conversion

- **Addresses:** examples
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator
- **Problem:** the tests author of task 0145 was cut off by the usage limit with its fixtures,
  two suites and a prototype written, and nothing run or reported. One lane at a time (D-0110)
  makes a replacement agent expensive for what was left: two test runs and a report.
- **Decision:**
  1. The orchestrator ran the suites itself (shell, no agent): 7 of 13 fail at `5a676ba`, 13 of
     13 pass with the author's prototype. Report: `evidence/W09/0145-tests-report.md`.
  2. One assertion was corrected before locking: the source-map test demanded no `fallback` row
     at all, but `דרוקן` → `print` always falls back (variadic). It now names the four
     cross-file names the task is about. The test was not locked, so this is no lock change.
  3. The tests are locked (14 files: `Tests/Fixtures/T0145/`, three files in
     `Tests/GikhCoreTests/`, `scripts/test-counts/T0145`). Expected total 1005, of which 7 are
     red until the implementation.
  4. The review suspicion is real and pinned: without facts a two-file program compiles without a
     warning and prints `1 1 n` instead of `2 2 own`. D-0116 therefore stands; its "tentative"
     now only covers the option's name, `--no-target-facts`, which the tests fix.
  5. The implementer is a separate agent and does not start from the prototype's author's
     context; the prototype is in the repository as evidence that the tests can pass, and the
     implementer may use or discard it.
  6. `Examples/swiftdata` is converted (10 files, no name left English) and committed although
     three of its non-GUI checks fail (W09d.7 link error on two SwiftUI wrappers, W09d.10 one
     report row, W09d.11 58 lines), so that the lane that fixes them works on committed input.
     The conversion is mechanical and is redone whenever a word or the library changes.
- **Why:** nothing in the handover forbids the orchestrator running tests; it forbids the
  implementer writing its own tests, and that separation is kept.
- **Tentative because:** the user may prefer that the orchestrator never touches test text, even
  unlocked. The correction is one assertion and is described in the report.

## D-0118 — Task 0145 implemented: the implementer's choices; the other four apps converted

- **Addresses:** examples
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the implementer's report (`evidence/W09/0145-impl-report.md`)
- **Problem:** the implementation of D-0116 settled seven points the task left open.
- **Decision:** accepted as implemented.
  1. If the facts cannot be computed, `to-hybrid` writes nothing and exits 1. Before, the files
     that could be converted were still written; a conversion with part of the facts would be
     wrong without saying so.
  2. Errors of the prepass name the path as it was given, one line per failing file.
  3. Mode A `.swift` inputs give no facts, so a Mode A directory is still converted with empty
     facts. Follow-up: task 0149.
  4. The form that prints one file to standard output takes no option; `--no-target-facts` needs
     `-o`.
  5. With no `.gikh` input nothing is scanned and the facts are empty.
  6. The usage error reads "--target-facts and --no-target-facts exclude each other" (exit 64).
  7. `docs/a-to-b.md` §8.4 was updated too.
  The build plugin runs `target-facts` and `transpile-for-build`, never `to-hybrid`, and is not
  affected. Verified by the orchestrator on the lane's commit: 1005 of 1005 tests, lock clean
  (1104 files). On swiftdata the conversion is the same with and without facts (20 files).
- **Also:** viewer, swiftui, charts and cli are converted and committed like swiftdata (D-0117
  item 6), with the same caveat: mechanical, redone when a word or the library changes. Their
  first check run (before task 0145 was merged): `evidence/W09/apps-checks-first-run.log`.
- **Why:** each choice is the stricter or the simpler reading, and the tests pin 1, 4 and 6.

## D-0119 — `w07-done` and `w08-done` are tagged at `486d64c`

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator; the user opened the screen for the GUI checks
- **Decision:** both tags are on `486d64c13e07`. At that commit, on a clean tree: every non-GUI
  check through W08 passes (`evidence/W08/check-non-gui-486d64c.log`), and the GUI checks W01.6,
  W01.8 and W04.4b pass with the lock lines (`evidence/W08/check-gui-486d64c.log`, run
  2026-12-02T05:06Z to 05:15Z in a workspace on that commit, under the GUI lock). This settles
  the tentative tag decisions of D-0097 and D-0109.
- **Not blocking, still open:** task 0130 (F3, F5); the independent review of tasks 0138 to 0141
  (D-0115), whose work is after the tagged commit; task 0131 (rule H2) before `w09-done`.
- **Why one commit for both:** W07 could not be tagged before W06, and by the time its GUI
  checks could run W08 passed at the same commit; nothing is gained by an older W07 tag.
- **Lesson recorded:** do not commit in the main checkout while a check run is in progress
  there: the runner compares the tree before and after each check and reports the commit as a
  change by the check (seen on W09a.11, 2026-12-02).

## D-0120 — Task 0146: the app's build names the affected originals itself (tentative)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the diagnosis `evidence/W09/0146-diagnosis-report.md`
- **Problem:** the Yiddish swiftdata app does not link. `SwiftUI.View.tag(_:includeOptional:)`
  and `SwiftUI.View.task(name:priority:file:line:_:)` are emitted into the client and their
  opaque result depends on availability, so every user needs the opaque type descriptor, and the
  compiler emits it only in a module whose own source names the declaration. A call that arrives
  through an inlined wrapper leaves the reference undefined; the wrapper module's own copy is
  local after `ld -r`. They are the only two of the selected originals (found with `nm`: the
  library's objects define exactly two descriptors of SDK declarations). The design has
  `@_transparent` on every wrapper function.
- **Options:** (1) the two wrappers are `@inline(never)`: links in Debug, fails again in any
  Release build, needs an exception to "every wrapper is transparent", a change of the form
  check and a lock change of the W09x.11 helper. (2) The app module names the originals once in
  a generated file of internal anchors: links in Debug and Release (shown by hand at `-Onone`,
  `-O`, with and without `-wmo`), the library, the manifest's renames, the goldens and W09x.11
  stay as they are; someone who uses ביבליאָטעק from plain Swift without Gikh's build is not
  helped.
- **Decision:** option 2.
  1. The generator finds the affected originals (client-emitted, opaque result, more than one
     underlying type by availability) and records them (in the manifest or beside it), so that
     nothing is listed by hand; the `nm` count is the cross-check.
  2. The build (the plugin's step and `gikh compile`, where `_GikhImplicitImports.swift` is made
     today) adds internal anchors for the affected originals to the app module, only for the
     frameworks the target imports, so that the cli app does not start importing SwiftUI.
  3. Tests first; the held tests of the diagnosis that pin `@inline(never)` are reworked, the two
     link tests stay in spirit and gain a Release (`-O`) case.
  4. The limit for plain Swift users of the library is documented (docs/bibliotek.md or where
     the wrapper form is described).
- **Why:** an example app that links only in Debug is not something to hand out; option 2 is
  also the smaller change to locked files and to the design's wrapper rule.
- **Tentative because:** it adds a generated file to every app's build, which the design does
  not describe; the user may prefer option 1, or both. QUESTIONS.md I9.

## D-0121 — Up to four lanes until 2026-12-02T16:20Z, then one again

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** no (four lanes narrowed to three by D-0128; the window ended, one lane since D-0134)
- **Date:** 2026-12-02
- **Decided by:** the user ("you can go faster during this usage limit window and the next one,
  until the reset at 8:20am pacific time, then back to slow pace"), 06:40Z
- **Decision:** ~~until 16:20Z (8:20am Pacific) up to four agent lanes run at once (the machine's~~
  ~~cap for heavy builds, D-0091). No new lane is started after about 15:30Z unless it is the only~~
  ~~one; from 16:20Z the rule of D-0110 (one lane) holds again. Every lane still writes its report~~
  ~~early, because a cut-off inside the window is still possible.~~ (replaced by D-0128 and D-0134)

## D-0122 — Tasks 0146 and 0155: the interface of the anchors and of the implicit imports; tests locked

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the tests author's report (`evidence/W09/0146-0155-tests-report.md` §3)
- **Problem:** D-0120 chose anchors in the app module and left their form open; task 0155 said
  the plugin adds no implicit imports.
- **Decision:** the report's eight choices are accepted as written there. In short:
  1. An original is affected when it is client-emitted (`@_alwaysEmitIntoClient` or
     `@export(implementation)`), a function with an opaque result, and its inlinable body has an
     availability condition. Only wrapped originals are recorded.
  2. `bibliotek/manifest.yaml` gains a last section `anchors:` (written only when non-empty):
     group, namespace, english, and the anchor's declaration line by line, named
     `_gikh_anchor_<row index>`, internal, without defaults.
  3. `gikh implicit-imports <output.swift> [--if-importable] [--manifest <file>] [<file.gikh|dir>...]`:
     the existing command, extended. Without files it writes the two lines as today; with the
     target's files it adds the anchors of the groups the target imports, importing the wrapper
     module and never the framework. The same bytes for any order of the files.
  4. `--if-importable` puts the import between `#if canImport` and `#endif`.
  5. The plugin: under SwiftPM as today plus the target's files; under Xcode always, with
     `--if-importable`, into `.GikhImplicitImports.swift` (the dot name because the locked check
     W04.10 allows nothing else without a dot in an Xcode plugin directory).
  6. `gikh compile` writes the same text for its inputs.
  7. Source maps, C→B, the W09x.11 and W09x.12 helpers, the wrappers' form and the derived
     dictionary are not disturbed.
  8. The author's check script is installed as check `W09.1`.
- **Correction to task 0155:** under SwiftPM the plugin already adds the implicit imports (the
  locked check W07.2 pins it). The gap is under Xcode 27.2, where `XcodeTarget.dependencies` is
  empty for a package product, so the plugin never sees that the target uses the library.
- **Locked** (41 files): `Tests/Fixtures/T0146/`, `Tests/Fixtures/T0155/`,
  `Tests/GikhCoreTests/T0146Support.swift`, `T0146_1_AnchorRecord.swift`,
  `T0146_2_AnchorsLink.swift`, `T0155_1_ImplicitImportsCommand.swift`,
  `scripts/checks/W09.1.sh`, `scripts/test-counts/T0146-T0155`. In the orchestrator's run at the
  head: 23 tests, 13 fail, 10 pass (the controls). Expected total 1028. Check W09.1 (about nine
  minutes) fails in parts B to E until the implementation.
- **Not shown yet:** the generator's detection was not prototyped, so the record test has never
  been green; anchors were written by hand for the green runs (22 of 23 with the prototype).
- **My slip, withdrawn:** after locking I changed how `W09.1.sh` finds its script; the lock tool
  refused the new checksum, and I put the locked text back in the next commit. The file is as
  locked.

## D-0123 — Task 0151: a wrapper module that names CGFloat imports CoreGraphics; check W09.0b; tests locked

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the tests author's report (`evidence/W09/0151-tests-report.md`)
- **Problem:** swift-frontend 6.4.2 crashes on the Mode C of swiftui and charts. Cause, confirmed
  on the real generator: the Clang importer types C `CGFloat` as `Double` when the Swift module
  CoreGraphics is not loaded. The Foundation wrapper module is compiled that way, every client
  has CoreGraphics loaded, and the serialized body of a `@_transparent` wrapper of a `CGFloat`
  field does not fit. Affected today: getter and setter of `CGPoint.x`, `y`, `CGSize.width`,
  `height` (the manifest's `typeCorrections`).
- **Decision:** the report's six choices, accepted.
  1. `bibliotek/config.yaml` gains an optional `typeImports` table (`{type: CGFloat, module:
     CoreGraphics}`); a generated module whose wrappers name the type gets a plain `import` of
     the module. A derived rule, not a per-group list, so that a future group is covered.
  2. The trigger is the type's name in a declaration, which is broader than the risk (the Charts
     module gains the line too): simpler than passing the type corrections to the emitter.
  3. New check `W09.0b`: every app's Mode C compiles to SIL as a whole module, `-Onone` and `-O`
     (about 55 s). It is separate from W09.0 and does not link; linking is W09x.7's.
  4. `@_transparent` stays; `@inlinable` only moves the crash to `-O`.
  5. With the fix swiftui and charts compile and then fail at link on `tag(_:includeOptional:)`:
     that is task 0146, in work; no new task.
  6. The fixture's lexicon words are placeholders.
- **Locked** (17 files; 1162 locked in all; the lock commit's message says 18 and 1163, which is
  wrong by one): `Tests/Fixtures/T0151/`, `Tests/GikhCoreTests/T0151_1_TypeImports.swift`,
  `T0151_2_Library.swift`, `scripts/checks/W09.0b.sh`, `scripts/examples/w09-0b.sh`,
  `scripts/test-counts/T0151`. In the orchestrator's run at the head: 11 tests, 11 fail.
  Expected total 1039. With the author's prototype: 11 pass, the 1005 older tests pass,
  `gikh bridge --generate --check` is identical after regenerating, two generated files change
  by one line each, the manifest and every golden stay.

## D-0124 — Lock change: the W09x.11 and W09x.12 helpers leave out four kinds of artefact

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator
- **Paths:** `scripts/examples/sil_parity.py`, `scripts/examples/parity.sh`, `Tests/tests.lock`
- **Reviewed by:** reviewer-p1p4 (claude-fable), independent of the proposal's author;
  `evidence/W00/review-27-p1p4.md`. It covers `scripts/examples/sil_parity.py` and
  `scripts/examples/parity.sh`.
- **Problem:** the comparison of what Mode A and Mode C reach reported 123 lines on swiftdata,
  cli and viewer. The diagnosis (`evidence/W09/0147-0153-diagnosis-report.md`) classed 104 as
  artefacts of the comparison and proposed four rules, P1 to P4.
- **Decision:** the rules are applied as the review corrected them, not as proposed
  (`evidence/W00/review-27/sil_parity.py.corrected.patch`, `parity.sh.corrected.patch`).
  - P1 (back-deployment and specialisation thunks): as proposed.
  - P2: the proposal masked every opaque type that is not the app's, which hid the app's own
    opaque types declared in an extension of a library type, and two library opaque types
    swapped. Corrected: a wrapper's opaque type is mapped to its original's through the
    wrapper's own transparent body; one that cannot be mapped is reported.
  - P3: the proposal tolerated by name the references a wrapper's redeclared default arguments
    add, which hid a wrapper that ignores a defaulted parameter, and a surplus on a line calling
    a non-transparent SDK function. Corrected: a count bound, and the `[transparent]` test.
  - P4 (a witness whose getter is inlined into its thunk): as proposed.
  - `parity.sh` emits raw SIL only for the resolution check.
- **What the helper still cannot see:** a wrapper whose redeclared default has another VALUE
  than the original's. Task 0159 pins the defaults in the generator's tests instead; until it
  is done this is an open hole of W09x.11.
- **Who checked what:** the corrected patches were written by the reviewer, so their text has
  no second independent reader. What stands for them: the reviewer's 20 adversarial cases
  (`evidence/W00/review-27/cases-results.txt`: every planted real difference but the default
  value is reported by the corrected helper, including the three the proposal hid), the three
  planted differences of earlier reviews rebuilt by hand and still failing, and the runs
  through the real runner. I read the case table and reran the checks (below).
- **Follow-up:** the planted differences are not in the tree; they become locked fixtures of
  the helper (task 0162). P5 and P6 stay with task 0160.

## D-0125 — The review of tasks 0138 to 0141 disagrees on 0140; the tags stand; fix before w09-done

- **Addresses:** code
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W08/0138-0141-review.md` (reviewer-0138,
  independent)
- **Finding:** task 0140's variadic fallback (D-0115, rule B) decides by the library's
  declarations alone. Where the program declares its own initializer in an extension of the
  library type, the English reaches the program's and Mode C silently reaches the library's
  variadic one. Three should-fix findings beside it (tasks 0164 to 0166).
- **Decision:**
  1. `w07-done` and `w08-done` stay where they are: every check of both waypoints passes at the
     reviewed commit, and no example app or fixture has the case. The review came after the
     tags; that order was my choice when the GUI became available, and it is the weaker order.
  2. Task 0163 is priority 1 and a condition of `w09-done`, with the review's other findings
     (0164, 0165). Task 0166 (loud compile errors) may instead become a documented limit.
  3. The direction of the fix is fixed: Mode C reaches what the English reaches, or the
     conversion fails loudly. The rule itself is decided when the tests lane (tests-0163)
     reports the neighbouring cases.
  4. The `wrappedValue` label in Mode B is question I10, tentatively left.

## D-0126 — Task 0163: an own initializer on a library type gets the English labels too; tests locked

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** no (amended by D-0131, superseded by D-0133, replaced by D-0139)
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the tests author's report (`evidence/W08/0163-tests-report.md`)
- **Problem:** D-0125, finding F1. Confirmed on a second type with runnable programs: silent for
  an own initializer in an extension of the library type (same file, another file with and
  without the target facts) and for an extension written on an own typealias of the type.
- **Rejected:** leaving the call Yiddish when an own initializer has the call's labels. It makes
  two programs wrong that are right today (an initializer in a protocol extension; an own
  initializer with one more defaulted parameter): in both the English reaches the framework's.
- **Decision (the report's choice 1):** ~~where rule B writes a variadic entry's labels in~~
  ~~English, an own initializer declared in an extension of that library type whose labels are~~
  ~~all labels of the entry is written with the English labels in Mode C as well. The compiler~~
  ~~then chooses between the two as it does in the English. The rule is local to the file of the~~
  ~~declaration, needs no change of the target facts, and is right with `--no-target-facts`.~~
  ~~C→B gives back the Mode B text.~~ (replaced by D-0139)
- **Left open, and it is still a silent case:** the extension written on an own typealias
  (`typealias Setup = ModelConfiguration; extension Setup { init… }`, called through the
  type's name), and a declaration in another module the target imports (not probed). Task 0167,
  priority 1, tests first, a condition of `w09-done`: covered, or refused loudly.
- **Locked** (22 files; 1182 locked in all): `Tests/Fixtures/T0163/`,
  `Tests/GikhCoreTests/T0163_1_OwnInitializerRuleB.swift`, `T0163_2_OwnInitializerMeaning.swift`,
  `T0164_OwnNestedSyntactic.swift`, `T0165_LexiconCheckException.swift`,
  `scripts/test-counts/T0163-T0165`. In the orchestrator's run at the head: 25 tests, 8 fail
  (5 of task 0163, 3 of task 0164), 17 pass. Expected total 1064.
- **Task 0165 is done by the locked tests:** each of the surviving non-equivalent mutations
  (M5, M5b, M7, M13, M14) is killed by one of them (`evidence/W08/0163-mutations.tsv`).
- **The other fallback rules** (override, enum-case pattern, the function rule of task 0095)
  consult the program's declarations by name and so err to the loud side; by the author's
  reading, not probed.

## D-0127 — Task 0156 (tentative): a key-path component of a library member is written in English in Mode C; tests locked

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 8, the first limit, an own extension in another file, replaced by D-0157 item 8)
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the tests author's report (`evidence/W09/0156-tests-report.md`);
  tentative where marked, because it adds a fallback class and a dictionary section
- **Problem:** a key path cannot be inlined, so `\.אויסגאַנג` in Mode C is the key path of the
  wrapper's computed property. Shown against the real library: it is unequal to the original's,
  has no `MemoryLayout` offset and no KVC string; a fixture program prints `computed` in today's
  Mode C where the English prints `stored at 8`.
- **Decision:** the report's eight choices.
  1. B→C writes a property component of a key-path literal in English when the text tells the
     original: (R1) first component, root known — written as a type that is exactly one
     dictionary-2 type the target does not declare, or implied by an attribute or call listed
     in dictionary 5's `key-path-roots:` — and dictionary 2 has the member in that type; or
     (R2) no file of the target declares the word and all dictionary-2 properties of that name
     have one English name. Otherwise it stays Yiddish.
  2. C→B needs nothing new: each rewrite is a `fallback` source-map entry.
  3. A new fallback class `key-path`, reported like every other English fallback; its task is
     0168 (`fallbackTasks` in `bibliotek/config.yaml`).
  4. **Tentative:** dictionary 5 gains an optional section `key-path-roots:` with two rows
     (`@Environment(\.x)`, `.environment(\.x, …)`, root `SwiftUI.EnvironmentValues`). Their
     Yiddish names are the words the lexicon already has for those two APIs; no word is added.
     Without the section 3 of the 8 lines keep the wrapper. The alternative, deriving the
     table from the interfaces (parameters typed `KeyPath<Concrete, …>`), is the better end
     state and is left for later.
  5. Where the root cannot be told, the component stays Yiddish. That is the side that always
     compiles and reads the same values; it is NOT the faithful side: such a key path is still
     the wrapper's and is not reported. Known today: `\.count` in cli and charts (cli declares
     its own `count`). Task 0169 lists these and closes what it can.
  6. With `--no-target-facts` only the file's own declarations stand back; documented, as the
     other rules under the opt-out (D-0116).
  7. `gikh verify` and `fmt` are not affected.
  8. Limits recorded in `docs/b-to-c.md`: ~~an own extension, in another file, of a library root~~
     ~~declaring the same Yiddish word as a library member of that root;~~ (replaced by D-0157 item 8) a name another module
     of the project declares; an own property that is a renamed requirement.
- **Locked** (20 files; 1203 locked in all): `Tests/Fixtures/T0156/`,
  `Tests/GikhCoreTests/T0156_1_KeyPathForms.swift`, `T0156_2_KeyPathRules.swift`,
  `scripts/checks/W09.13.sh`, `scripts/test-counts/T0156`. In the orchestrator's run at the
  head: 18 tests, 10 fail, 8 pass. Expected total 1082.
- **Not shown yet:** no app's Mode C was compiled with the prototype and no SIL was read; that
  the 8 lines leave W09x.11 is the implementer's to show.
- **Incident:** the lane reports one `rm -r` on a variable path refused by the permission
  system; it overwrote the files in place instead and removed later ones by literal path.

## D-0128 — After the cut-off of 08:00Z: three lanes, not four; D-0126 is being amended

- **Addresses:** process
- **Kind:** mixed
- **Human review:** false
- **In effect:** no (three lanes replaced by D-0134: one lane; the amendment of D-0126 it announces was written as D-0131 and replaced by D-0139)
- **Date:** 2026-12-02
- **Decided by:** orchestrator
- **What happened:** with four lanes (D-0121) the usage allowance of the window that began about
  06:20Z was gone by 08:00Z. impl-0146, impl-0151, impl-0163 and tests-0157 were cut off
  mid-work; no report had a final verdict. The window reset at 11:20Z.
- **Decision:** ~~until 16:20Z I run at most three lanes, and from then one (D-0110), as the user~~
  ~~said. Three because the cut-off costs a restart of every lane, and the three implementers~~
  ~~are the ones near their end. They were resumed at 11:21Z from their own transcripts;~~
  ~~tests-0157 waits for the first of them to deliver. This is narrower than the user allowed~~
  ~~(four); it is my reading of what "faster" is for.~~ (replaced by D-0134)
- **D-0126 needs an amendment, not yet written:** impl-0163 found before the cut-off that the
  rule as decided makes call forms silently wrong that are right at the head
  (`Type.init(…)`, implicit `.init(…)`, `Self(…)` and `self.init(…)` inside the extension, the
  initializer reference): the own initializer loses its Yiddish labels while those calls keep
  them. ~~My answer to the lane: extend the rule to every form that names the type; an implicit~~
  ~~`.init(…)` is refused loudly where the tool cannot tell the type, in the declaring file and,~~
  ~~if no locked golden or facts format has to change, across the target; otherwise the~~
  ~~cross-file case is documented as a known regression and becomes a condition of `w09-done`~~
  ~~under task 0167.~~ (written as D-0131; replaced by D-0139) A false refusal is acceptable, a silent difference is not. The amendment
  follows the lane's report.

## D-0129 — Tasks 0146 and 0155 implemented and merged; the implementer's seven choices

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W09/0146-0155-impl-report.md` (§6); accepted as
  written there
  1. Each affected declaration gets its own anchor row; one read from two interfaces gets one.
  2. The manifest writer escapes `"` and `\` in a declaration line (none occurs today); no new
     error case, because a locked helper switches over the cases exhaustively.
  3. A target's imports are read through the Mode B parser, not by a line search; a file that
     cannot be lexed contributes none.
  4. Top-level and static originals get top-level and static anchors (not exercised today).
  5. A repeated or valueless `--manifest` exits 64; an unreadable manifest exits 1.
  6. The plugin's `xcodeDependsOnBibliotek` is deleted (it was always false under Xcode).
  7. Under `--if-importable` the anchors' own `import` is unconditional, as the locked expected
     file pins.
- **Detection as implemented:** a `func` with `@_alwaysEmitIntoClient` or
  `@export(implementation)`, `some` in its result type and `#available` or `#unavailable` in
  its interface body, read from the syntax tree. It records exactly `tag` and `task`; the
  locked `nm` cross-check agrees.
- **Regeneration:** only `bibliotek/manifest.yaml` and the compiled manifest changed, three
  lines each; no wrapper source; `gikh bridge --generate --check` passes (the lane's run).
- **Evidence:** the lane's runs at its commit: 1028 tests pass; W09.1, W04.0 to W04.12,
  W07.1 to W07.11, W08.1 to W08.4 pass with no golden changed; W09d.7 and W09e.7 pass (the
  swiftdata app links, the viewer builds). W04.4b (GUI) not run. The orchestrator's run after
  merging onto the head: 1082 tests, the failing ones are exactly the suites red by design
  (`T0151_*`, `T0156_*`, `T0163_*`, `T0164_*`); the checks are rerun on the merged tree
  (`evidence/W09/0146-merged-checks.log`).
- **Review:** an independent review of this change is owed before `w09-done` (task 0170).

## D-0130 — Task 0151 implemented and merged onto the anchors; the implementer's choices

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W09/0151-impl-report.md`; accepted as written
  1. "Names the type" is a whole-token search in the text of each generated declaration of the
     group, comments and string literals of that text included.
  2. A module already among the group's imports is left as it is, `@preconcurrency` included.
  3. A `typeImports` module is written as given, not mapped to its group's first module.
  4. The loader does not reject a repeated row, a type with two modules, or a module the SDK
     lacks (the last fails loudly when the library is built).
  5. `TypeImport` is public; the configuration's initializer got a defaulted parameter.
  6. The manifest does not record the table.
  7. The docs are in `docs/bibliotek-generator.md`.
- **Regeneration:** two generated files gain `import CoreGraphics` (the Foundation and the
  Charts group); the manifest is identical.
- **Merge:** two files overlapped with task 0146 (`BibliotekGenerating.swift`,
  `docs/bibliotek-generator.md`); both three-way merges were clean.
- **Evidence:** the lane's runs at its commit: the 11 `T0151_*` tests pass; W09.0b, W09.0,
  W07.2, W07 and W08 pass with no golden changed; W09b.7 and W09c.7 fail only at link on
  `tag(_:includeOptional:)`, no compiler crash. The orchestrator's runs on the combined tree:
  the lock verifies, `gikh bridge --generate --check` reports 15 files identical, 1082 tests
  of which exactly 18 fail, all red by design (10 of task 0156, 8 of tasks 0163 and 0164);
  before this merge W07.2, W09.1, W09d.7 and W09e.7 passed on the tree with task 0146 alone
  (`evidence/W09/0146-merged-checks.log`). W09.0b, W09b.7 and W09c.7 on the combined tree
  follow (`evidence/W09/0151-merged-checks.log`).
- **Review:** task 0170, before `w09-done`.

## D-0131 — D-0126 amended: the own-initializer rule covers every form that names the type; an implicit .init is refused; tasks 0163 and 0164 merged

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (points 1 to 3 replaced by D-0139; rule B's call forms of point 1 are kept, D-0133 item 3 and D-0139 item 2)
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W08/0163-impl-report.md` and its probes
  (`evidence/W08/0163-impl-probes/`, p1 to p8)
- **Why D-0126 was not enough:** as decided, the own initializer got the English labels while
  `Type.init(…)`, the reference `Type.init(l:)`, `Self(…)`, `Self.init(…)` and `self.init(…)`
  inside the extension, and an implicit `.init(…)` kept the Yiddish ones. All of these are
  right at the head and would have reached the framework's initializer silently. Found by the
  implementer with runnable probes before anything was merged.
- **Decision:**
  1. Rule B ~~and the own-initializer rule~~ (replaced by D-0139) apply to every call form that names the type: the
     bare call, the module-qualified call, `Type.init(…)`, the reference, and the three `Self`
     forms lexically inside an extension of the type. An extension written with the module
     name is covered too (it was silent at the head).
  2. ~~An implicit `.init(…)` whose labels are those of such an own initializer, in the same~~
     ~~file or, by the target facts' existing `ownMembers`, anywhere in the target, is REFUSED:~~
     ~~the tool cannot tell the type. The match is by labels, so a false refusal is possible and~~
     ~~accepted; the user writes the type's name.~~ (replaced by D-0139 item 4)
  3. ~~**Tentative, the mechanism of the refusal:** B→C writes the call's first label as~~
     ~~`gikh_writeTheTypeNameBeforeInit_task0163`, which no initializer has, so the compiler~~
     ~~rejects the call at the `.gikh` line and the label says what to do. `gikh to-hybrid`~~
     ~~itself exits 0. A real B→C error needs a new error case, and a locked test helper~~
     ~~(`Tests/GikhCoreTests/W04Support.swift`) switches over the cases exhaustively. Loud is~~
     ~~what is required and this is loud; the proper diagnostic is task 0171, with a reviewed~~
     ~~lock change of that helper.~~ (replaced by D-0139 item 4)
  4. **Still silent, task 0167:** an implicit `.init(…)` in another file when the conversion
     runs without target facts (probe p7); the alias extension; another module's initializer.
  5. The new call forms and the refusal rest on probes, not on locked tests: task 0171.
- **Task 0164** (`gikh scan`): as the locked tests pin; a `!declared` guard was added.
- **Merge:** four files, all three-way merges clean onto tasks 0146 and 0151.
- **Evidence:** the lane's runs at its commit: its 8 tests pass, W07 and W08 pass with no
  golden changed, the five apps' Mode C, maps and fallback reports identical before and
  after, the refusal fires in none. The orchestrator's run on the combined tree: the lock
  verifies; 1082 tests, the failing ones all in the two `T0156_*` suites (red by design).
- **Incident, for the user:** the lane reports that the Write tool refused a scratch draft of
  its report "as a report file" and that it kept the report its brief requires current through
  the shell. Passed on to the user as it was reported; not judged here.

## D-0132 — Tasks 0157 and 0158: the wrapper forms; tests locked; a lock change of four W07 files is ahead

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on the tests author's report
  (`evidence/W09/0157-0158-tests-report.md` §3, ten choices; accepted as written there)
- **Task 0157** (37 static wrappers in `extension P where Self == T`; 12 of 29 tried reach the
  concrete type's static where the English reaches the protocol's). Not observable in today's
  SDK: the values are equal. Fixed all the same, because W09x.11 compares declarations and a
  later SDK may let them differ.
  1. The wrapper's getter holds a local `@_transparent func viaProtocol<S: P>(_ s: S) -> S`
     with the protocol's associated types tied to `Self`'s, then `let member =
     viaProtocol(.E)`, `return member`. No public symbol; nothing is left in a client.
  2. The `where` clause names the protocol's own associated types that do not begin with `_`.
     This also resolves `iso8601`. A static that stays ambiguous fails to compile: loud.
  3. Every static property and function in such an extension.
  4. The form check and the derivation accept exactly these three statements.
  5. No known difference is left for this task.
- **Task 0158** (wrappers have `get` and `set` only). Observable: with the key absent,
  `d[k, default: f()] += 1` evaluates `f` twice through the wrapper and once through the
  original; `append` through a settable wrapper copies the buffer.
  6. Every wrapper with `set` gets `@_transparent [nonmutating] _modify { yield &<access> }`
     after it; `get` and `set` stay.
  7. Exception: the four type-corrected `CGFloat` fields keep `get` and `set` (a `Double`
     cannot be yielded as `CGFloat`); a scalar, nothing observable is lost.
  8. The spelling is `_modify`.
  9. The form check accepts that accessor with the one statement.
  10. One cli line (`TextStatistics:72`) stays reported by W09a.11, for the closure in which
      the wrapper passes its autoclosure on. That is a tolerance for the comparison helper
      (with task 0160), not a generator matter.
- **Locked** (1226 files in all): `Tests/Fixtures/T0157/`, the seven suites
  `Tests/GikhCoreTests/T0157_*.swift` and `T0158_*.swift` with `T0157Support.swift`,
  `scripts/test-counts/T0157-T0158`. In the orchestrator's run at the head: 33 tests, the 12
  controls pass, the others fail. Expected total 1115.
- **The lock change ahead** (task 0158 only): the third accessor changes the locked golden
  `Tests/Fixtures/W07/expected/״קיט/״קיט.swift` (six lines) and the expectations of
  `Tests/GikhCoreTests/W07_3_Derivation.swift`, `W07_4_Words.swift` and
  `W07_8_Mutability.swift`. The implementer proposes the exact change as a patch and does not
  touch the files; it is applied after an independent review, as D-0124 was.
- **Regeneration expected:** six generated files, 207 lines added and 37 removed; the
  manifest unchanged. With the prototype library swiftdata goes from 11 differing lines to 4
  and cli from 17 to 15.

## D-0133 — The own-initializer rule is replaced: B→C refuses the declaration (D-0126 and D-0131 points 1 to 3 superseded)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** no (withdrawn by D-0139)
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on review 28's findings on the merged rule (in work;
  `evidence/W09/review-28-0146-0151-0163.md` when it lands) and the comparison in
  `evidence/W08/0172-tests-report.md` §3 (tests-0171b; facts and recommendation written, tests
  to follow)
- **Why the merged rule goes:** writing the own initializer with English labels and
  recognising call forms one by one does not converge. Found silent after `7e0039ee`:
  `T.self.init(l:)`, `(T)(l:)`, a metatype value, a protocol of the program whose `init(l:)`
  requirement the own initializer witnesses (the last two cannot be recognised from syntax at
  all), and an own initializer with an entry's label plus one more defaulted parameter of a
  more specific type. And its refusal of implicit `.init` by labels alone breaks valid
  programs that never touch the library types (`struct Box { init(for n: Int) }` with
  `.init(for: 3)`). That was merged by me on the lane's own evidence, before the review; the
  review came after, again the weaker order.
- **Decision (the report's choice A, with A1, "any label", and the alias fact):**
  1. ~~An initializer the program declares in an extension of a library type that has a variadic~~
     ~~initializer entry (today `ModelContainer`, `Schema`, `ModelConfiguration`), ANY of whose~~
     ~~labels is a label of ANY such entry of that type, is a B→C error at its `init` keyword:~~
     ~~a new error case, exit 1, nothing written for that file, the message telling the user to~~
     ~~give it another label or make it a static factory. `gikh verify` reports it too.~~
  2. ~~Removed: the own-initializer label rewriting, the refusal of implicit `.init`, the label~~
     ~~`gikh_writeTheTypeNameBeforeInit_task0163` and its table.~~
  3. ~~Kept from D-0131: rule B's call forms that name the type (`T.init(…)`, the~~
     ~~module-qualified call, the reference, the `Self` forms). With no own initializer left~~
     ~~that has an entry's label, a call written with English labels has exactly the candidates~~
     ~~of the English call.~~
  4. ~~An extension written on the program's own typealias of such a type is recognised, in the~~
     ~~file and across the target by a new target-facts line kind `library-alias` (absent unless~~
     ~~such an alias exists, so today's facts keep their bytes).~~
  5. ~~**Accepted cost:** valid programs that declare such an initializer are refused (the~~
     ~~cases n3, n7 and r3 of the reports, right today). The refusal is confined to extensions~~
     ~~of the three types, stands at the declaration, and names the remedy. The narrower variant~~
     ~~A2 is not taken: it leaves a hole.~~
  6. ~~**Limits, to be documented:** with `--no-target-facts`, an extension written on an alias~~
     ~~declared in another file; an extension in another module the target imports (an English~~
     ~~module: implicit `.init` and a metatype call stay silent). A member another English~~
     ~~module adds to a library type with labels of no variadic entry is silent in every form;~~
     ~~that is wider than this rule: task 0174.~~ (withdrawn by D-0139)
- **Lock changes this needs, each to be reviewed before it is applied:**
  `Tests/GikhCoreTests/W04Support.swift` (one line, the new error case);
  `T0163_1_OwnInitializerRuleB.swift` (five tests) and `T0163_2_OwnInitializerMeaning.swift`
  (five expectations), which pin the rewriting. The lane delivers them as patches.
- **Meanwhile** the merged rule stays in the tree: where it is wrong for a program's own
  types it is a compile error, and no example app has the case. Tasks 0167 and 0171 are
  folded into the new rule's task (0175); the 56 held tests of tests-0171 are not locked.

## D-0134 — Second cut-off (13:45Z); from 16:20Z one lane at a time

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator
- **What happened:** with three lanes (D-0128) the window that began at 11:20Z was used up by
  13:45Z. impl-0156, reviewer-0170 and tests-0171b were cut off mid-work; each report holds
  what was found until then. In that window: three implementations merged (D-0129 to D-0131),
  three test sets locked, D-0133 decided.
- **Decision:** from the reset at 16:20Z one lane at a time (D-0110), as the user set. Order:
  impl-0156 (built, its checks were running), then reviewer-0170 (report at 177 lines), then
  tests-0171b (facts and recommendation written; tests, lock patches and runs open). Each is
  resumed from its own transcript when the one before delivers. My own check runs go beside.

## D-0135 — Task 0156 merged: key-path components of library members stay English (D-0127 carried out)

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W09/0156-impl-report.md` and my own runs
  (`evidence/W09/0156-merged-checks.log`)
- **What:** the rule is its own file, `Sources/GikhCore/ModeCKeyPaths.swift`, applied last in
  the Mode C writer; the fallback class `key-path` (task 0168); `key-path-roots:` in
  dictionary 5. Merged onto the head by hand (only `docs/b-to-c.md` overlapped). On the merged
  tree: the `T0156_*` suites pass, the only failing suites are `T0157_*` and `T0158_*` (red by
  design), the generator check passes, W09.13 passes, the apps still build, and the
  resolution-parity lines fall (cli 17 to 15, swiftdata 11 to 8, viewer 11 to 8).
- **Choices the lane made that D-0127 did not settle, accepted:**
  1. A `key-path-roots` method row applies only to a member call with exactly the entry's
     labels and no trailing closure.
  2. No root is read when a file of the target declares the method's base name (it could be
     the program's own method).
  3. A written root may carry generic arguments; a root that is not a plain name, and a member
     the root only inherits, are not known to the root rule (the file-level rule still applies).
  4. "This file declares the word in an extension" means a `var` with a plain name directly in
     any extension of the file.
  5. The class stands after `variadic` in `FallbackClass`.
  6. The class is optional in the configuration.
  7. Nothing checks that a `key-path-roots:` Yiddish name is still dictionary 2's name; a
     drifted row is inert, never wrong. A check in `gikh bridge --lexicon-check`: task 0176.
  8. Section numbers: b-to-c §4.17, generator §12.1b.
- **Open after it:** the locked `scripts/examples/fallbacks.py` does not know the class
  (D-0136).
- **Order:** merged before an independent review of this change; the review is task 0177 and
  is a condition of `w09-done`.

## D-0136 — Lock change: `scripts/examples/fallbacks.py` learns the class `key-path`

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator
- **Reviewed by:** reviewer-0170, independent of the author of task 0156
  (`evidence/W09/review-28-0146-0151-0163.md`, section "Lock change: fallbacks.py": AGREE).
  Path: `scripts/examples/fallbacks.py`.
- **What:** `"key-path"` is added to the fixed `CLASSES` list and nothing else. Without it
  W09a.10, W09d.10 and W09e.10 report `unknown fallback class 'key-path'`. The reviewer found
  no other fixed list of classes under `scripts/` or `Tests/`, and no check that the change
  could make pass wrongly. Outside the lock: the fallbacks table in `PROGRESS.md` (task 0148)
  needs a `key-path` column, and its row's task must be of kind `fallback` (0168).

## D-0137 — Amendment to D-0133: an initializer a library type gets through a protocol extension

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** no (withdrawn by D-0139)
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on review 28 (its paragraph on D-0133; now in
  `evidence/W09/review-28-0146-0151-0163.md`) and the probes of tests-0171b and tests-0171c
  (`evidence/W08/0172-tests-report.md` §3a and §11)
- **The hole:** `extension P { init(for kind: Item.Type) }` with `extension ModelConfiguration: P {}`.
  The English reaches the own initializer in every call form; Mode C under D-0133 alone, and
  before `7e0039ee`, silently reaches the framework's in some.
- **Decision (the narrow variant; the lane had recommended the broad one):** ~~an initializer~~
  ~~declared in an extension of a protocol, any of whose labels is a label of a variadic~~
  ~~initializer entry of a library type T, is the same B→C error at its `init` keyword WHEN the~~
  ~~target makes T conform to that protocol: directly, through an own protocol that inherits~~
  ~~from it, or with the conformance written on an alias of T. The message names the conforming~~
  ~~type. Without such a conformance the initializer is left alone. The broad variant (refuse it~~
  ~~in every own protocol's extension) would refuse programs that never touch the library types,~~
  ~~which is what review 28 objected to in the rule being replaced.~~ (withdrawn by D-0139)
- **Choices of the lane, accepted:**
  1. ~~The error case carries the conforming type's Mode B name as a second, optional payload.~~
  2. ~~`where` clauses of the protocol extension are not read. So `where Self == T` (right~~
     ~~today) is refused, and so is `where Self == Box` on an own type when T also conforms to~~
     ~~the protocol. Both are false refusals, loud, at the declaration, with the remedy named;~~
     ~~reading constraints would make the rule depend on resolving them. **Tentative.**~~
  3. ~~Across files: a target-facts line kind `library-conformance`, the closed relation, one~~
     ~~line per own protocol and library type, written last and absent unless needed.~~ (withdrawn by D-0139)
- **Cost in locked tests:** the fixture `Tests/Fixtures/T0163/meaning/protocol-extension` has
  exactly this shape, so its test must expect the refusal: three expectations of `T0163_2`
  change in all, four tests of `T0163_1`, one line of `W04Support.swift`. The patches are in
  `evidence/W08/0172-proposed-lock-change/`; they are applied only after an independent
  review (task 0175).
- **Limits, to be documented:** with `--no-target-facts` the cross-file cases stay silent; a
  conformance or protocol extension in another module.

## D-0138 — Task 0175 is held: review 29 finds ten more silent programs; an English-labelled twin is evaluated first

- **Addresses:** design
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W08/review-29-0175-lock-change.md`
- **What the review says:** the three lock-change patches are legitimate and the 69 tests
  pin what D-0133 and D-0137 say (verdict AGREE WITH CHANGES: three more tests, one of them
  for "`gikh verify` reports it", which the prototype does not do). Separately, on the rule
  itself: ten programs in one target, with target facts on, where the English reaches the
  program's initializer and Mode C the framework's or the reverse (a library protocol's
  extension; a typealias of a protocol; a composition; a nested protocol; an alias reached
  through a subclass, in parentheses, or generic; an own type of the library type's name), and
  two false refusals no decision names (file-private names in the two new target facts).
- **Reading:** this is the third rule for the same corner that an independent review breaks
  within the hour (D-0126, D-0131, D-0133 with D-0137). Each of them has to RECOGNISE, from
  text alone, which declarations are initializers of a library type; Swift has too many ways
  to spell that. Closing the ten one by one would be a fourth round of the same.
- **Decision:**
  1. Task 0175 is not implemented and its tests are not locked yet.
  2. One lane evaluates a rule that recognises no extended type at all: for EVERY initializer
     declared in an extension (of anything) with a label of a variadic entry, Mode C writes,
     beside the declaration as it is, a twin with the English labels that forwards to it.
     Rule B's calls, written with English labels, then choose among the framework's
     initializers and the program's, as the English does; calls rule B does not recognise keep
     the Yiddish labels and still find the program's initializer; nothing is refused. The
     lane runs every probe program of the four reports through it (the n, q, r, c, a, m, pe,
     h and f series: about 70 programs with a harness) and says what is silent, loud or right,
     and what a twin cannot forward (an own variadic parameter).
  3. If the twin is right on all of them or leaves only loud cases, it replaces D-0133 and
     D-0137 and gets its own tests. If not, task 0175 is implemented as tested, with review
     29's cheap closures, and what stays silent is documented as a limit; no further round.
- **Either way** the corner is bounded here: after this evaluation it is implemented once and
  the remaining cases are written down as limits (question I11 asks the user how far to go).
- **Meanwhile** the merged rule of `7e0039ee` stays; no example app has the case.

## D-0139 — The own-initializer corner is settled: an English-labelled twin (D-0133 and D-0137 withdrawn; D-0126 and D-0131 points 1 to 3 replaced)

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-02
- **Decided by:** orchestrator, on `evidence/W08/0183-twin-report.md` and
  `evidence/W08/0183-table.md` (tests-0183, the evaluation D-0138 ordered)
- **Measured, on 108 rows** (the 83 probe programs of the five reports and 20 new ones aimed
  at the twin): right 82 (head 27), loud 12 (head 56), silently different within one target
  4 (head 14; the refusal rule 10). No target-facts change, no locked test to change; the five
  example apps convert identically; the full suite fails only in the tests red by design.
- **Decision:**
  1. For every initializer declared directly in an extension (of anything; what is extended is
     not looked at) any of whose labels is a label of a variadic initializer entry, Mode C
     writes, beside the declaration as it stands, a twin on the same line with the entry
     labels in English that forwards to it. A call rule B writes with English labels then has
     the candidates of the English call; a call rule B does not recognise keeps its Yiddish
     labels and still finds the program's initializer. Nothing is refused.
  2. Rule B additionally recognises `T.self.init(…)` and `(T)(…)`.
  3. An own initializer with a variadic parameter cannot be forwarded: `#error` in the twin's
     place, naming the remedy (another label, or a static factory).
  4. Gone: the own-initializer label rewriting, the refusal of implicit `.init`, the label
     `gikh_writeTheTypeNameBeforeInit_task0163`; and the refusals of D-0133 and D-0137 with
     their two target facts, which were never implemented.
- **Not taken:** the lane's variant E1 (an implicit `.init` with entry labels written in
  English when the program has an own initializer with one of them). It turns three of the
  four silent programs right and two valid programs loud; narrowed to twinned initializers it
  would need target facts again.
- **Documented limits, and here the corner ends (D-0138 point 3):** a call form rule B does
  not recognise (an implicit `.init`, a metatype value) where the English picks the
  framework's variadic initializer over a lower-ranked own initializer with the same labels
  (probes h01, x16, x18, x21); a declaration in an English module the target imports (m5).
  To be written into `docs/b-to-c.md` with the implementation. Question I11 stays open for
  the user.
- **Tasks:** 0183 carries the tests and the implementation; 0175 is closed unimplemented; its
  69 held tests and lock-change patches (`evidence/W08/0172-*`) are not used.

## D-0140 — Lock change: W09x.10 counts a keyword-table word that stands as an argument label

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** orchestrator (claude-fable-5-2); version 1 of the patch by the orchestrator,
  version 2 prepared by lane fb0148 (claude-fable-5-2) from the review's required changes
- **Tasks:** tasks/0148-swiftdata-fallback-report-row-for.md; the B→C defect the review found is
  task 0197
- **Reviewed by:** review2, independent of the patch's author;
  `evidence/W09/0148-lock-change-review.md` (`VERDICT: APPROVE WITH CHANGES`); the changes are in
  `evidence/W09/0148-lock-change-v2.md`
- **Locked paths changed:** `scripts/examples/fallbacks.py` (SHA-256 `f43b72aa…` → `d1f8d35e…`)
- **Problem:** W09x.10's independent tokenizer skipped every word of the keyword table wherever
  it stood. `for`, `in` and `keyPath` are in that table (`#keyPath` loses its `#`), so the check
  could not see them as the English argument labels they are in `ModelContainer(for: …)`,
  `func path(in bounds: …)` and `$0[keyPath: …]`. The fallback report rightly has rows for them
  (classes `variadic`, `requirement`, `builtin-label`), and the check failed on swiftui (3 rows),
  charts (5) and swiftdata (1) with "report rows name no Latin token of Mode C". It also passed
  a report that left such a row out. The check contradicted its own plan: P9 creates the class
  `builtin-label` for `keyPath:` and §2.2 says W09x.10 counts it.
- **Decision:**
  1. In `fallbacks.py` a word of the keyword table is counted as a Latin token of Mode C where it
     stands as an argument label: after `(`, `,` or `[` and before `:` (a call or subscript);
     after `(`, `,` or `[` and before a word and `:` (a declaration, before the parameter's own
     name); between two colons (inside a compound name, `f(a:in:for:)`). The words `self`,
     `Self`, `nil`, `true`, `false` and `super` are never taken for a label. Everywhere else the
     keyword table's English is left out as before.
  2. **`docs/w09-test-plan.md` §2.2 is amended by this entry.** Its first exclusion, "the English
     side of the compiled keyword table", now reads: the English side of the compiled keyword
     table, except where such a word stands after `.` as a member name (already so since review
     S1) or as an argument label as in item 1. Such a word is English text in Mode C at a place
     where a name stands, and needs a report row like any other.
  3. **Still missed:** a keyword-table word as the label of a trailing closure
     (`} in: { … }`): the token before it is `}`. No API the apps use has such a label. A
     fallback of that form would be hidden from this check until it is extended.
  4. **Known false failures**, all loud (the check fails; nothing is hidden): `[try x: 1]`,
     `[await x: 2]` and the type `[any P: Int]` count `try`, `await` and `any` as labels,
     because a keyword, a word and a colon after `[` or `,` look like `(in bounds: …)`. None is in
     the apps. If one appears, the check fails with "hidden English" naming the keyword, and the
     fix is a further reviewed lock change, not a report row. (A `default:` straight after an
     empty `case x:` is counted too, but that switch does not compile.)
  5. Outside this change and unchanged by it: the bare word of a `#` or `@` keyword (`keyPath`,
     `selector`) used as an ordinary name in Mode C is not counted. W09x.5 catches it in Mode B.
- **Alternatives:** (a) Drop the report's rows for these labels: rejected, the rows are true and
  the design document counts an argument label the compiler forces to English as a fallback.
  (b) Count every keyword-table word everywhere: rejected, every `for` loop would need a row.
  (c) Version 1 without the compound-name case: rejected by the review, because the tool writes
  `רוקן(פֿון:in:for:)` today with no report row (task 0197) and version 1 passes it.
- **Why:** the change can only add tokens to the independent list, so "a Latin token without a
  report row" gets stricter; "a report row without a token" is relaxed only for a word that is
  English text standing as a label. Evidence (`evidence/W09/0148-lock-change-v2.md`): all five
  apps pass W09x.10 with the counts of PROGRESS.md unchanged; six constructed cases that must
  fail do fail, two of which (a removed `for` row; a keyword label in a compound name) passed
  the locked script's hidden-English comparison; no token counted before is dropped, on the five
  apps and on a synthetic file.

## D-0141 — Double vav, double yud and vav-yud are written as the ligatures װ ײ ױ (the user's ruling on question A1)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-06
- **Decided by:** the user ("option 2"), after the key map of Apple's Yiddish – QWERTY layout was
  read from the system and shown to them; recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0186-ligatures-everywhere.md; closes `QUESTIONS.md` A1
- **Decision:** the official spelling of every Gikh word writes the digraphs as one character:
  װ (U+05F0), ײ (U+05F2), ױ (U+05F1). The two-letter spelling becomes the variant that `gikh fmt`
  rewrites. This replaces the default in use since W02 (each word as its entry was written).
- **Why:** on Apple's Yiddish – QWERTY layout the keys V, J and Shift-O type the ligatures and no
  key types the two-letter form (U twice gives two vavs), so the ligature is what a person types;
  it is also the standard-orthography form. Unicode gives the two spellings no equivalence, so
  exactly one must be official.
- **Alternatives:** two letters everywhere (matches the keyword list as first written; then nearly
  everything typed differs from the official form until `fmt` runs); per word.
- **Not settled by the ruling, the orchestrator's reading, tentative:**
  1. Only a pair that is a digraph becomes a ligature. A consonant yud before a vowel yud stays
     two letters (ייִדיש), as does a vav before וּ. A run of three or more of ו and י
     (אַסאָציִאַטיוויטעט: װי, not ו and ױ) is decided per word, not by a mechanical rule, and the
     words where the split is not obvious are listed for the user.
  2. ײַ stays the ligature plus a combining pasekh (what the Y key types), not the precomposed
     U+FB1F.
- **What it touches (not started; the build is paused):** six words of `lexicon/canonical.yaml`
  (וואַרטן, וואַרפֿט, וואַרפֿן, וועקסל, פּריוואַט with וו; אויב with וי), which only the user
  changes; the suggested and candidates tiers (hundreds of words); the compiled keyword and
  spelling tables; the generated library; every `.gikh` file; locked fixtures and goldens, by
  reviewed lock changes. Question A1 counted five canonical words because it counted double vav
  only.

## D-0142 — Official spellings carry full YIVO pointing, as the Yiddish – QWERTY keyboard types it (the user's ruling on question A2)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-06
- **Decided by:** the user ("stick to using yivo pointing, because this is a programming language
  and we don't want imprecision, but also, we follow what's available on the keyboard
  specifically, because that's what developers will use"); recorded by the orchestrator
  (claude-fable-5-2)
- **Tasks:** tasks/0187-yivo-pointing-audit.md; closes `QUESTIONS.md` A2
- **Decision:** every official spelling is pointed as the YIVO standard points the word. This
  **reverses spelling rule 1 of `gikh-design_5.md`** ("pointing is required only where Yiddish
  needs it for precision… where a point is not needed, the official spelling omits it") and the
  phrase "pointing only where needed" wherever the documents repeat it. The unpointed spelling of
  a word is a variant that `gikh fmt` rewrites to the pointed one.
- **The keyboard is the limit and the stored form.** A spelling uses only what the Yiddish –
  QWERTY layout types, stored as it types it: a base letter followed by its point, the ligatures
  as single characters, ײַ as the ligature plus a pasekh. This part is unchanged: it is the
  design's sixteen pointed letters and spelling rule 4, and the layout read from the system on
  2026-12-06 types exactly those sixteen.
- **Why:** the user's words above: a programming language should not leave a word's reading open,
  and developers type on that keyboard.
- **Alternatives:** point only to tell words apart (needs a ruling per word); no pointing in
  keywords.
- **The orchestrator's readings, tentative:**
  1. Five of the sixteen keyboard letters are not letters of the YIVO standard (בּ דּ גּ on shift,
     תֿ כֿ on option). They stay allowed in names, since the keyboard types them, but no official
     spelling in the lexicon uses them unless the user puts one there. No lexicon word uses one
     today.
  2. Question A4's default already agrees with YIVO (a final p is פּ, a final f is plain ף) and
     stays as it is; A4 itself is not answered by this ruling.
  3. D-0141's two readings (which pairs are digraphs; ײַ as typed) are the YIVO ones and stand.
- **What it touches:** little in the lexicon, which was drafted fully pointed: the 31 canonical
  spellings already follow the rule; of about 2,100 suggested and candidate spellings two have an
  unpointed פ (`הטטפור״ל`, `סופאויב`) and the rest need one read against the standard for points
  that are missing where no mechanical test finds them (a bare א, ו or י). The documents that
  state the old rule are corrected. `gikh-design_5.md` is the user's document; it is not edited
  without their word, and until then this entry is what holds.

## D-0143 — The name ביבליאָטעק goes away wherever it can; where a name is needed it is the English `bibliotek` (the user's ruling; closes question A3)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-09
- **Decided by:** the user ("i think we get rid of it as much as possible, and in the few cases
  it's needed, we stick to the english spelling 'bibliotek', just note the decision for now");
  recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0188-bibliotek-name.md; closes `QUESTIONS.md` A3
- **Decision:** the wrapper layer has no Yiddish name of its own that a coder meets. Nobody is
  asked to import it: a file imports the module of the framework it uses (`״יסוד`, `״גיך־ו״י`).
  Where the layer still needs a name (the link product the apps depend on, folders, flags, the
  documents) the name is `bibliotek`, in Latin letters.
- **Why:** in the 47 Yiddish source files of the five apps no file imports the umbrella; every
  import names a framework's module. The umbrella module came in with one sentence of the v5
  design and nothing since has needed it as an import. A Yiddish product name is possible (the
  product `ביבליאָטעק` builds and links today), so this is a choice, not a limit of the tools.
- **Alternatives:** keep `ביבליאָטעק` as the product's and the layer's name and only stop
  presenting it as an import; keep things as they are.
- **Supersedes:** the design's sentence "An umbrella module `ביבליאטעק` re-exports all of them"
  and its record of `ביבליאָטעק` as an approved translation (the word may stay in the lexicon as
  the translation of the English word "library"; it is no longer the layer's name). Question A3
  (pointed or not; an English name) is answered: no Yiddish name, English `bibliotek`.
- **Noted only; nothing is changed yet.** To settle when it is carried out (the orchestrator's
  list, not rulings): whether one link product stays (renamed `bibliotek`) or the apps name the
  modules they use; the folder `Sources/ביבליאָטעק`; the wording in `gikh-design_5.md`, which is
  the user's document.

## D-0144 — The user's rulings of 2026-12-09 on questions A4 to A8, B2 to B13 and C1

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-09
- **Decided by:** the user, answering `QUESTIONS.md` in one message; recorded by the orchestrator
  (claude-fable-5-2). Each item gives the ruling, then what the orchestrator reads into it
  (marked "reading"; tentative).
- **Tasks:** tasks/0189-rulings-of-2026-12-09.md, tasks/0190-more-candidates-for-default-and-init.md
- **Rulings:**
  1. **A5, final forms.** The last letter of a word takes its final form by default. A term can
     be defined as canonically non-final where convention wants it ("the choice to do final or
     not is stylistic and convention, especially when it comes from Hebrew"). Normalizing a file
     switches non-final to final and the reverse, as each word's official spelling warrants,
     "like everything else". *Reading:* this holds for every word, not only acronyms; the
     official spelling in the lexicon is what decides, and a word that is in no lexicon gets the
     default. An entry that ends in a non-final letter on purpose says so in the entry, so the
     lexicon check can tell it from a mistake.
  2. **A6, one English word that is a compound in Yiddish.** Not a problem: `fallthrough` is
     דורך־פֿאַלן, one to one ("durchfallen and fall-through are not right anyways"). This
     **reverses the default** "one English word is one Yiddish word with no maqaf". *Reading:* a
     lexicon entry may hold a maqaf and stand for one English word; converting to English matches
     the longest entry first, so דורך־פֿאַלן reads back as `fallthrough`, not `throughFall`. A
     name whose words would be written exactly like such an entry is reported by the lexicon
     check. No second joiner character is needed.
  3. **B4, compound keywords.** No longer a separate question after item 2: a compound keyword is
     built from its words by the ordinary rules, and one that reads better as its own phrase
     (`willSet` פֿאַרן־שטעלן) is simply an entry of the kind item 2 allows. Which keywords get one
     is lexicon content (question C3).
  4. **A7.** יסוד is the Yiddish of the English word `foundation` in every use, not only as the
     module's name. The canonical entry's `english: foundation` stands. Task 0031 closes.
  5. **A8, invisible characters.** The user expects the normalized form to hold no invisible
     character inside a name. The default stands: U+061C, U+00AD and U+FEFF are forbidden in
     names like the design's three ranges (D-0026 item 1). Whether `gikh fmt` deletes such a
     character or refuses the file is question E1, still open; the default there is to refuse.
  6. **B2.** Option 2: in Mode B `\(` inside a string is a literal `/(`, the mirror image of
     Swift. Every round trip is exact. This amends the design's sentence that the text inside
     string literals is never changed, for this one escape.
  7. **B3.** `_`, the `#file` family and attribute names are not keywords and are treated as what
     they are (through the macro and selector dictionary). The design's "all keywords, no
     exceptions" means none may be skipped, not that these become keywords. The default stands.
  8. **B5.** Option 2: a reserved keyword's Yiddish word may not be used for any other English
     word ("grab the thesaurus if it bothers you that a word is reserved"). The lexicon check
     refuses it. This reverses the default (sharing allowed, backticks needed). No word is shared
     today (95 keyword words against 948 others in the canonical and suggested tiers).
  9. **B7 to B13.** Fine as they are; the defaults stand (D-0031 for B13 among them).
  10. **C1, keyword suggestions.** הפֿקר for `unowned` pleases the user. `default` needs more
      options, a loan word among them. `init` needs more options and a word of its own, distinct
      from `create` (which can also be מאַכן). Nothing is moved to the canonical tier by this;
      only the user does that.
- **The orchestrator's conclusions, not rulings:**
  - **A4.** Asked what the keyboard can type: P gives פּ, F gives פֿ, Shift-F gives a plain ף,
    Shift-P a plain פ; there is no key for a pointed final pe (ףֿ, ףּ) and no key that types a
    point on its own. Under D-0142 (YIVO pointing, only what the keyboard types) that leaves
    option 1, the default: קאָפּ ends in פּ, a final f is plain ף. Treated as settled unless
    the user objects.
  - **B6.** The user was not sure what is asked. It is whether unapproved (suggested) words may
    be used in builds until the user approves words; the default (yes, each row marked with its
    tier) stands.
- **Still open from that message:** B1 (the user asked for an analysis of reversing the slashes
  in regex literals as a fourth option); which keyword the user meant by "heter" in C1 (no
  suggested keyword is spelled היתר).

## D-0145 — The keyword `guard` is היתר, the Hebrew word, not היטער (the user's ruling)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-10
- **Decided by:** the user ("היטער is haiter, but heter means 'permission' in religious hebrew,
  so use the hebrew word here"); recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0186-ligatures-everywhere.md (the same pass over the canonical lexicon)
- **Decision:** the Yiddish word of the Swift keyword `guard` is היתר (heter, "permission"),
  replacing the canonical היטער ("guardian"). This also answers what was open in D-0144: the
  "heter" the user had liked in the keyword list was this entry, read as the Hebrew word.
- **Why:** the user's words above. It also removes the translator's doubt that היטער is a noun
  among verb keywords in a different way: a `guard` statement grants passage when its condition
  holds.
- **Spelling (the orchestrator's reading, tentative):** היתר, unpointed, as the YIVO standard
  writes words of Hebrew origin in their Hebrew spelling; it ends in ר, which has no final form.
- **Not carried out yet:** the entry is in `lexicon/canonical.yaml`, whose checksum is pinned and
  whose words reach every Yiddish file. The edit is made on the user's instruction above, in the
  same pass as the six respellings of D-0141 (which still wait for the user's word), when the
  build resumes. No other lexicon word is היתר today.

## D-0146 — The user's rulings of 2026-12-14: invisible characters in names are removed by `gikh fmt`; the English evidence may be public; the design document may be edited

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** the user; recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0189-rulings-of-2026-12-09.md
- **Rulings:**
  1. **E1** ("let's just lint those out, no need to be strict"): `gikh fmt` deletes an invisible
     format character that stands inside a name, and the file goes on. This replaces D-0035
     item 4 and the default named in D-0144 item 5 (refuse the file). *Reading, tentative:* `fmt`
     says what it removed and where; `gikh verify` reports such a character as it reports any
     file not in official form; the build, which accepts only the official form, is unchanged.
  2. **I8** ("approved"): the final evidence of the English originals (five build logs, four
     launch logs, the cli transcript, the source hash lists and one screenshot of each GUI app)
     goes into the public repository as it is. Each screenshot shows only the app's own window.
  3. **The design document** ("you may touch design doc"): `gikh-design_5.md` may be edited to
     say what the rulings say (D-0141 to D-0146). Each edit names its decision in the commit.
  4. **The six canonical respellings** of D-0141 need no further word; the ruling permits them.

## D-0147 — The user's rulings of 2026-12-14: regex literals stay in the extended form; no umbrella product, each app names the modules it imports

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** the user; recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0188-bibliotek-name.md, tasks/0191-flip-regex-slashes-backlog.md
- **Rulings:**
  1. **B1** ("i accept status quo, backlog option 4"): in Mode B a regex literal is written only
     in the extended form `#/…/#`; a bare one in imported English code is converted and reported.
     This confirms the default of D-0021 item 10 and D-0025 item 7. Flipping the slashes of regex
     literals too (the user's option 4) is a backlog item, task 0191.
  2. **The wrapper layer's product** ("each app lists module it imports"): there is no umbrella
     module and no umbrella product. Each wrapper module is its own product, and an app depends
     on exactly the modules its files import. This settles the point D-0143 left open; with it
     the name ביבליאָטעק leaves the apps' projects and `Package.swift`'s products altogether.

## D-0148 — The user's rulings of 2026-12-14 on C2, C3, D1 to D12 and H3

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** the user, in one message; recorded by the orchestrator (claude-fable-5-2).
  "Reading" marks what the orchestrator reads into a ruling; tentative.
- **Tasks:** tasks/0189-rulings-of-2026-12-09.md
- **Rulings:**
  1. **C2** (risks accepted in the test lock): accepted; the user had taken it as accepted already.
  2. **C3** (the 18 words for the compound keywords): accepted. *Reading:* the words move to the
     canonical tier in the spelling pass, respelled under D-0141 and D-0142; a ruling that accepts
     words permits that edit.
  3. **D1:** the example apps exist to target the symbols most likely needed for now, before the
     full set; the selection list stands.
  4. **D2:** things a rename cannot translate are what Mode C is for; the default stands.
  5. **D4:** accepted. **D5** (English parameter names inside the wrappers): accepted, and
     flagged by the user for reconsideration later.
  6. **D6, D7, D9, D10, D11, D12:** the defaults stand ("sure").
  7. **D8** (two symbols colliding on one Yiddish signature come to the user): not an open
     question at all; the default stands.
  8. **H3:** the command-line interface stays 100% English in ASCII characters. *Reading:* the
     cli example's command, subcommand and flag names as a person types them in a terminal are
     English; this reverses the Yiddish command and flag names drafted for it. Its source code
     stays Yiddish like every other app.
  9. "use tzushtand for weather": צושטאַנד. The user, asked back: "tzushtand is condition, not weather itself". The
     English word `condition` (the weather condition of the charts app) is צושטאַנד. Carried out
     in the spelling pass (task 0186), with the apps regenerated.

## D-0149 — A release phase comes after W09: Gikh is packaged so that a fresh session can install it and build the five apps from a spec (the user's instruction)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** the user; recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0192-release-phase.md
- **Decision:** after W09 is done and before W10, a new phase: "we package and make this
  funhouse ready to ship and release". Its acceptance criterion, in the user's words: "you spin
  up a claude session in tmux, in a separate dir, its tasks are to implement the 5 example
  programs, from a spec, and in order to do so, that session needs to install the gikh toolchain
  and integrate it into the swift build process, using some kind of package install method".
- **Open, the user's question:** what the installable artifact is. The orchestrator's thoughts
  were given in the session; nothing is chosen. Its leaning: one tagged Swift package (the
  build plugin, the wrapper modules as source, the `gikh` tool as a prebuilt binary attached to
  the release), with a Homebrew tap for the command-line tool as a second door.
- **Tentative, the orchestrator's:** the phase is called WR in `PROGRESS.md` until the user
  names it; its exit checks are written when W09 is tagged and are added to the percent's total
  then; the session under test gets the spec of the five apps and the public install
  instructions, and nothing else from this repository's working tree.
- **Correction, 2026-12-14:** this entry first said the user had ended the pause. They had
  not ("i didn't say start, i asked a question"); the orchestrator misread "yes". The build
  stays paused until the user says to resume.

## D-0150 — The release phase: two ways of distribution, no version lock, generated Xcode projects, only the tool is published (the user's rulings)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** the user; recorded by the orchestrator (claude-fable-5-2). "Reading" marks
  what the orchestrator reads into a ruling; tentative.
- **Tasks:** tasks/0192-release-phase.md
- **Rulings:** these settle the question D-0149 left open.
  1. **"we distribute in both ways":** a Swift package (the build plugin and the wrapper
     modules) and a `gikh` command on the path (Homebrew), from one release.
  2. **"don't version check, or if you do, only warn, let the user run different versions":**
     a `gikh` of another version than the package never stops a build; at most a warning.
  3. **Generated Xcode projects:** as in the user's other projects, a command-line tool
     generates the Xcode project, so that an agent can do the whole process. The session of the
     acceptance run does this as one of its preparations. *Reading:* XcodeGen, which the five
     example apps here already use (`project.yml`); the release documents the `project.yml`
     lines a Gikh app needs.
  4. **"we do not need to publish the example apps, just the tool itself, same for the
     viewer":** the release holds the tool, the build plugin and the wrapper modules. The five
     example apps, the viewer among them, are not published as products. *Reading:* they stay
     in the repository as examples and as the test of the release.

## D-0151 — The build resumes; resolution parity passes on "no unexplained difference"; צושטאַנד is the weather sense of `condition`

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** the user (items 1 and 2); the orchestrator, tentative (item 3)
- **Tasks:** tasks/0184, tasks/0185, tasks/0186
- **Decision:**
  1. **The pause of 2026-12-06 ends** (the user: "unleash the hounds of war"). One agent lane
     at a time (D-0134); the 15-minute loop runs again. First the spelling pass (D-0141 to
     D-0148), then the twin (task 0183), the parity list, the overdue reviews, the GUI checks.
  2. **Resolution parity (W09x.11)**, the user on 2026-12-06: the check passes when every
     difference between the English original's references and compiler-facing Swift's is on a
     reviewed list of known differences, each with its reason (task 0184); bringing the list to
     zero is a backlog item (task 0185). The change to the locked check is a reviewed lock change.
  3. **Tentative, the orchestrator's:** the user's צושטאַנד (D-0148 item 9) is applied as a
     second sense of `condition`, for the weather condition; באַדינג stays for the logical
     sense. The user was asked on 2026-12-14 and may widen it.
     **Confirmed by the user on 2026-12-14** ("yes to wording").
  4. **Two lanes, not one** (the user, 2026-12-14: "i said hounds, that means at least 2
     threads"). This replaces the one-lane limit of D-0134 for now; the orchestrator keeps it at
     two (the usage limit was hit repeatedly with more).

## D-0152 — The spelling pass: four points its first lane raised

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** orchestrator (claude-fable-5-2), tentative, on the report of lane spell
  (`evidence/W09/0186-handover.md`)
- **Decision:**
  1. **`condition` is not yet צושטאַנד.** צושטאַנד is already the word of `state`; with it as a
     sense of `condition` too, the charts app's type `Condition` gets the same Yiddish name as
     SwiftUI's `State`, and Yiddish to English has nine ambiguous places. D-0148 item 9 and
     D-0151 item 3 are not carried out; באַדינג stays until the user chooses (another word for
     `condition`, or another word for `state`). Asked on 2026-12-14.
  2. **A respelled canonical entry records its old two-letter spelling as a variant.** D-0141
     says the two-letter form is a variant that `fmt` rewrites; a variant exists only if the
     entry lists it, so the ruling entails this edit of the canonical tier.
  3. **`fmt` rewrites the two-letter spelling of a keyword too**, as D-0141 says. The locked
     tests of task 0085 that pin "reported, not rewritten" for this one case change by a
     reviewed lock change.
  4. **Yiddish text inside strings and comments of the example apps is respelled as well**
     ("everywhere"), in the second part of the pass, which changes the English originals anyway
     (the command line's names, D-0148 item 8). The originals' hashes and evidence are redone
     after it.

## D-0153 — Lock change: the spelling pass (ligatures, YIVO pointing) in locked fixtures, expectations and checks; how runs of ו and י are joined

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2); the pass by lanes spell, spell2 and spell3
- **Tasks:** tasks/0186-ligatures-everywhere.md, tasks/0187-yivo-pointing-audit.md
- **Reviewed by:** rev-spell, independent of the lanes; `evidence/W09/0186-review.md`
  (`VERDICT: APPROVE WITH CHANGES`; the four required changes are made, three by lane spell3 and
  the fourth by this entry)
- **Locked paths changed:** 32 files changed and 3 new, listed with their reasons in
  `evidence/W09/0186-spelling-report.md` section 3. 30 are the mechanical respelling of
  `tools/respell/respell.py apply`, which the reviewer re-ran and found byte-identical.
  Not mechanical: two column numbers in `Tests/Fixtures/T0156/forms/key-path-rows.tsv` (the
  words before them are shorter; the numbers are what the tool prints); part (b) of
  `scripts/checks/W05.10.sh`; new `T0186_KeywordTwoLetterForms.swift`,
  `T0187_LexiconSpelling.swift` and `scripts/test-counts/T0186-spelling`.
- **The 32 changed paths:**
  - `Tests/Fixtures/T0145/meaning/gikh/Model.gikh`
  - `Tests/Fixtures/T0145/meaning/gikh/main.gikh`
  - `Tests/Fixtures/T0145/other-facts.txt`
  - `Tests/Fixtures/T0145/target/Model.gikh`
  - `Tests/Fixtures/T0145/target/main.gikh`
  - `Tests/Fixtures/T0146/client/yiddish.swift`
  - `Tests/Fixtures/T0146/expected/kit-manifest.yaml`
  - `Tests/Fixtures/T0146/lexicon/suggested.yaml`
  - `Tests/Fixtures/T0146/real/yiddish.swift`
  - `Tests/Fixtures/T0155/anchors/Sources/views/main.gikh`
  - `Tests/Fixtures/T0156/forms/gikh/Model.gikh`
  - `Tests/Fixtures/T0156/forms/gikh/main.gikh`
  - `Tests/Fixtures/T0156/forms/key-path-rows.tsv`
  - `Tests/Fixtures/T0156/forms/mode-c/Model.swift.txt`
  - `Tests/Fixtures/T0156/forms/mode-c/main.swift.txt`
  - `Tests/Fixtures/T0163/meaning/control/gikh/main.gikh`
  - `Tests/Fixtures/T0163/meaning/defaulted-parameter/gikh/main.gikh`
  - `Tests/Fixtures/T0163/meaning/other-file/gikh/Ext.gikh`
  - `Tests/Fixtures/T0163/meaning/other-file/gikh/main.gikh`
  - `Tests/Fixtures/T0163/meaning/other-label/gikh/main.gikh`
  - `Tests/Fixtures/T0163/meaning/protocol-extension/gikh/main.gikh`
  - `Tests/Fixtures/T0163/meaning/same-file/gikh/main.gikh`
  - `Tests/Fixtures/W04/bibliotek-compile/error.gikh`
  - `Tests/Fixtures/W04/bibliotek-compile/main.gikh`
  - `Tests/Fixtures/W08/audit-build/Sources/קליענט/main.gikh`
  - `Tests/Fixtures/W08/audit-build/Sources/״פרוב/Wrap.swift`
  - `Tests/GikhCoreTests/T0145_1_ToHybridComputesFacts.swift`
  - `Tests/GikhCoreTests/T0145_2_Meaning.swift`
  - `Tests/GikhCoreTests/T0146_1_AnchorRecord.swift`
  - `Tests/GikhCoreTests/T0156_1_KeyPathForms.swift`
  - `scripts/checks/W05.10.sh`
  - `scripts/checks/W08.3.sh`
- **The one behavioural change:** W05.10 part (b) allows a candidate to become a keyword's text
  when it is that text with its ligatures written in two letters, which D-0152 item 3 requires
  of `fmt`. The reviewer showed two wider rules still fail the check.
- **Decided on the way, tentative:**
  1. **Runs of three or more ו or י** are joined greedily from the left as the word map
     records; the 59 words are listed for the user in `evidence/W09/0186-three-in-a-row.md`
     with the other possible join of each. The reviewer read all 59 and found none wrong.
  2. **Acronyms are not joined** (וּוּי״ד, וווי״ד): their letters stand for words.
  3. **193 other locked files keep old spellings** (31 in `Tests/Fixtures/W08`, 124 other
     fixtures and one script, 38 test files). They carry their own word tables or placeholder
     lexicons, their tests pass, and none tests something that no longer exists.
- **Known gaps, tasks 0198 to 0200:** a word that mixes a ligature with a two-letter digraph is
  neither rewritten nor reported (41 words, four of them keywords); no test pins `guard` =
  היתר; the full read of the lexicon against YIVO for a missing וּ or יִ is not done.

## D-0154 — The macOS SDK moved from 27.2 to 27.3 under the build; everything generated from the SDK is regenerated against 27.3

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative
- **Tasks:** tasks/0201-sdk-27-3-regeneration.md
- **What happened:** Xcode was updated on this Mac while the build was paused; `xcrun --sdk
  macosx --show-sdk-version` now says 27.3, the manifests pin 27.2. The full check run of
  2026-12-15 (`evidence/W09/2026-12-15-full-check-run.txt`: 112 passed, 45 failed) fails on it:
  W08.1 says so outright; W07.1 (three generated files differ), W07.9 (23 overloads recorded
  disfavored-original that the 27.3 interface does not mark so), W08.4 and W09a.10 to W09e.10
  (the Mode C counted differs from the build's) follow from it as far as their logs were read.
  Confirming each is part of the task.
- **Decision:** the build moves to SDK 27.3. Xcode with 27.2 is no longer on the machine, so
  there is no pinning back. The wrapper library, `bibliotek/manifest.yaml`, the compiled tables
  and every golden generated from the SDK are regenerated; what is locked changes by a reviewed
  lock change. Whatever the 27.3 interfaces change in meaning (the 23 overloads) is reported,
  not papered over.
- **For later (the release phase):** a user's SDK will differ from ours as a rule. That the
  build breaks on a point release is a finding for D-0149/D-0150: the shipped library must
  either be generated on the user's machine or tolerate SDK differences.

## D-0155 — Lock change: the pinned inputs of the W08.1 goldens regenerated against SDK 27.3; what the SDK change was

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2); the work by lane sdk273
- **Tasks:** tasks/0201-sdk-27-3-regeneration.md
- **Reviewed by:** the orchestrator, by reproduction: `scripts/w08-goldens.sh --replace` run again
  in the main checkout on top of the lane's commit leaves no file changed. No expected output
  of any test changed; the 30 files are inputs the script copies (manifest, config, macro and
  selector tables and three lexicon copies for each of the five apps), which now carry SDK
  27.3, the respelled lexicon (D-0153) and the config keys added since task 0156.
- **What the lane found** (`evidence/W09/0201-sdk-report.md`): of the ten failures D-0154 named,
  four were the SDK and only on the surface. 27.3 orders the SwiftUI interfaces differently
  (65 line numbers and `sdkVersion` in the manifest; eight blocks moved in one wrapper file);
  all 25 `disfavored-original` overloads are still marked; no declaration the library selects
  or the apps use was removed or changed, so no Yiddish call resolves differently. W08.4 failed
  on stale files and W09a.10 to W09e.10 on a stale app build, not on the SDK.
- **Said plainly:** the three regenerated library files came into commit `7313e15c` unreviewed.
  Check W08.4's probe `gikh bridge --generate --no-such-option` is not refused and rewrote them
  in the main checkout during the full run, and the orchestrator committed the whole working
  copy. The lane found them correct for 27.3 (`--check`: current). Task 0202.
- **The 30 changed paths:**
  - `Tests/Fixtures/W08/apps/charts/config.yaml`
  - `Tests/Fixtures/W08/apps/charts/lexicon/candidates.yaml`
  - `Tests/Fixtures/W08/apps/charts/lexicon/canonical.yaml`
  - `Tests/Fixtures/W08/apps/charts/lexicon/suggested.yaml`
  - `Tests/Fixtures/W08/apps/charts/macros-and-selectors.yaml`
  - `Tests/Fixtures/W08/apps/charts/manifest.yaml`
  - `Tests/Fixtures/W08/apps/cli/config.yaml`
  - `Tests/Fixtures/W08/apps/cli/lexicon/candidates.yaml`
  - `Tests/Fixtures/W08/apps/cli/lexicon/canonical.yaml`
  - `Tests/Fixtures/W08/apps/cli/lexicon/suggested.yaml`
  - `Tests/Fixtures/W08/apps/cli/macros-and-selectors.yaml`
  - `Tests/Fixtures/W08/apps/cli/manifest.yaml`
  - `Tests/Fixtures/W08/apps/swiftdata/config.yaml`
  - `Tests/Fixtures/W08/apps/swiftdata/lexicon/candidates.yaml`
  - `Tests/Fixtures/W08/apps/swiftdata/lexicon/canonical.yaml`
  - `Tests/Fixtures/W08/apps/swiftdata/lexicon/suggested.yaml`
  - `Tests/Fixtures/W08/apps/swiftdata/macros-and-selectors.yaml`
  - `Tests/Fixtures/W08/apps/swiftdata/manifest.yaml`
  - `Tests/Fixtures/W08/apps/swiftui/config.yaml`
  - `Tests/Fixtures/W08/apps/swiftui/lexicon/candidates.yaml`
  - `Tests/Fixtures/W08/apps/swiftui/lexicon/canonical.yaml`
  - `Tests/Fixtures/W08/apps/swiftui/lexicon/suggested.yaml`
  - `Tests/Fixtures/W08/apps/swiftui/macros-and-selectors.yaml`
  - `Tests/Fixtures/W08/apps/swiftui/manifest.yaml`
  - `Tests/Fixtures/W08/apps/viewer/config.yaml`
  - `Tests/Fixtures/W08/apps/viewer/lexicon/candidates.yaml`
  - `Tests/Fixtures/W08/apps/viewer/lexicon/canonical.yaml`
  - `Tests/Fixtures/W08/apps/viewer/lexicon/suggested.yaml`
  - `Tests/Fixtures/W08/apps/viewer/macros-and-selectors.yaml`
  - `Tests/Fixtures/W08/apps/viewer/manifest.yaml`

## D-0156 — Part 2 of the spelling pass: one-letter names keep their letter; the choices the held tests of task 0189 pin

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative; items 2 to 6 on the report of lane
  spell-b (`evidence/W09/0189-tests-report.md`)
- **Tasks:** tasks/0189-rulings-of-2026-12-09.md
- **Decision:**
  1. **A name of one letter is not rewritten to a final form.** The user's ruling (D-0144, A5)
     is about how a word ends; a lone כ מ נ פ צ is the letter itself, as a mathematician's or a
     loop's name, and Yiddish names a letter in its plain form. `fmt` leaves it and `verify`
     does not report it. The rule applies to names of two letters or more.
  2. A canonically non-final lexicon entry is marked `non-final: true`.
  3. The generated spelling table carries what `fmt` needs to restore a marked entry's form.
  4. A name that would be written like a compound entry is reported with the file and line of
     the project dictionary's entry; the wording and the exit status are the implementer's.
  5. `fmt`'s message for a removed invisible character begins `<file>:<line>:<column>:` and
     names the character by `U+XXXX` or by name.
  6. The invisible characters are the 29 of the report: the five markers, the design's three
     ranges, U+061C, U+00AD, U+FEFF and U+200E.
  7. **Locked tests that the rulings reverse** change by a reviewed lock change when the
     implementation lands: the ones the report's section 3 lists (the rejected marker inside a
     name, the rejected backslash interpolation and its golden, the lexicon's refusal of a
     maqaf, fixtures with names of two or more letters that end in a non-final letter).
- **Not pinned by the tests** (the report's section 5), and so the reviewer's to probe:
  contextual keywords under B5, a keyword typed non-final, a compound inside a longer name,
  invisible characters between tokens or inside a keyword.

## D-0157 — The fixes of tasks 0193, 0194 and 0197: seven choices, a closed limit, and a regression accepted as loud

- **Addresses:** code
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative; the choices by lane t0193-impl
  (`evidence/W09/0193-impl-report.md`), examined by reviewer rev-0193b
  (`evidence/W09/0193-review.md`, `VERDICT: PASS WITH FINDINGS`)
- **Tasks:** tasks 0193, 0194, 0197; follow-ups 0204, 0205
- **Choices:**
  1. **A member under `#if` counts in every clause** (0193), also in one that is not compiled;
     a locked test requires it. B→C does not evaluate conditions. Standing back never changes a
     value; the cost is the wrapper's key path, another identity, without a report row.
  2. **Any extension counts**, whatever type it extends (D-0135 choice 4 amended): the extended
     type can be written through a typealias.
  3. **Tuple labels reach other files by a new target fact** `tuple-label` (0194), not by
     `declaredNames`.
  4. **An own `offset`/`element` label in another file** is treated as one in the same file
     (§4.16). In a target that declares `offset` as a tuple label anywhere,
     `enumerated().map(\.offset)` no longer compiles; before, the own label's line did not.
     Loud both ways.
  5. **A library requirement named by a compound name** takes the wrapper's Yiddish name and
     label, as its call does (0197).
  6. **The text of a compound name of a library member** is the Mode B text, as in a call.
  7. **`#selector(f(for:in:))` is not treated specially**; whether its string may differ from
     the English program's is open and unverified.
  8. **Limit 1 of §4.17 is closed**, unasked (D-0127 item 8 replaced in this point): an own
     extension member of a library root in another file makes the key-path rule stand back,
     through the new fact `extension-property`. The reviewer found it sound: it turns a silent
     wrong value into the right one. It has no test yet (task 0205).
- **Accepted regression, loud:** a compound name of a library member that has no wrapper
  (`xs.drop(while:)`, `FileManager.default.urls(for:in:)`) compiled before and is now refused
  by the compiler, because Mode C writes Yiddish labels the library does not have. The cause is
  older: English to Yiddish translates the label of an unwrapped member, and the call of the
  same member was already refused. The fix repairs silently wrong programs and own declarations
  that did not compile; what it breaks fails at compile time. Task 0204, priority 1.
- **Known gaps:** 8 of 23 mutants survive the tests (the cross-file half of 0193, choice 4, the
  order of the two new fact lines); stale comments in `ModeBParser.swift` and one line of
  `docs/mode-b-lexer.md`. Task 0205.

## D-0158 — Part 2 of the spelling pass after its review: the build refuses a word not in its final form; `fmt` never joins two names; a local name written like a compound entry

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 1 withdrawn by the user, D-0162)
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative, on the review of rev-0189
  (`evidence/W09/0189-review.md`, `VERDICT: APPROVE WITH CHANGES`)
- **Tasks:** tasks/0189-rulings-of-2026-12-09.md, tasks/0206-part-2-review-changes.md
- **Decision:**
  1. **The build refuses a word whose last letter is not in its official form** (review F2).
     The lane had the build accept `נעצ` and `נעץ` as two names while `gikh fmt` silently made
     them one: formatting could change what a program means. The design says the build accepts
     only the official form; after the user's A5 ruling the official form of a word of two
     letters or more ends in the final letter unless its lexicon entry is marked non-final. So
     the build form refuses the other spelling with its position, as it refuses every
     non-official form, and `verify` reports it. This replaces the lane's choice 1.
  2. **`gikh fmt` never joins two different names.** When putting a file in official form would
     make two names that differ today the same (final forms, removed invisible characters,
     ligatures), `fmt` reports both places and leaves the file unchanged.
  3. **A name written like a compound lexicon entry is reported on the first run and for local
     names too** (review F1, high: `takeover` and `overTake` both became one Yiddish name and
     the program printed `1 1` for `2 1`). English to Yiddish must not write two different
     English names of one scope as one Yiddish name; it keeps the colliding own name English
     with a warning, as it already does for a keyword's compound.
  4. The six proposed lock changes of the lane are approved by the reviewer as they stand and
     are locked when the fixes land.

## D-0159 — The repair of task 0204 is in Yiddish to compiler, for member forms; the facts opt-out is not changed; when `fmt` counts two spellings as two names

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative, on questions of lanes t0204-tests,
  t0204-impl and t0206-impl
- **Tasks:** tasks 0204, 0206; follow-ups 0207, 0208, 0209
- **Decision:**
  1. **A label of a library member that has no wrapper is restored by B→C, not left untranslated
     by English to Yiddish.** Mode B stays as Yiddish as it is. Where a member's base name stands
     in English in Mode B and the target facts show no own declaration of that name with those
     labels, B→C writes the English label and the fallback report gets a row of class
     `untranslated` (a missing symbol; an example app with such a member fails its fallback
     check). An own declaration keeps its Yiddish labels; where an own and a library member have
     the same name and labels, the own one wins (a recorded limit).
  2. **Member forms only** (`x.f(a: …)`, `x.f(a:)`, `.f(a: …)`). A bare call of an unwrapped free
     function or of an unwrapped type's initializer stays refused by the compiler, as before: a
     locked test (`T0145_2`) has such a call of an own type declared in another file under the
     opt-out. Task 0207.
  3. **`--no-target-facts` stays "empty facts"** (D-0116). A held test that expected a program
     to compile under the opt-out had a wrong premise and was corrected by its author before
     locking; the implementer's offer to change the opt-out was declined.
  4. **For `gikh fmt` (D-0158 item 2), two spellings that come out alike are two names** when
     both are declared in the file, or when both are spellings the build accepts. A spelling
     that is only used and that the build refuses anyway is put right as before (a locked test
     of part 2 requires it); a keyword typed another way never counts. `fmt` sees one file: a
     file holding only a recorded variant is rewritten although another file declares both
     spellings as two names. That case is silent and older than this work. Task 0208.
  5. A held test that cannot pass on any implementation, or whose premise is wrong, is corrected
     by the lane that wrote it, never by the implementer, and the correction is in a commit of
     its own (two cases: `T0206_3` line 94; `T0204_2` `withoutTargetFactsToo`).

## D-0160 — Part 2 of the spelling pass after its second review: the build and `fmt` agree; the files of one `fmt` call are one program; a project dictionary with two names on one word is an error

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** partly (item 1 withdrawn by the user, D-0162)
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative, on the review of rev-0206
  (`evidence/W09/0206-review.md` in the lane's workspace until the merge,
  `VERDICT: APPROVE WITH CHANGES`)
- **Tasks:** tasks/0206-part-2-review-changes.md, tasks/0210-part-2-second-review-changes.md,
  tasks/0208-fmt-across-files.md
- **Decision:**
  1. **The build and `gikh fmt` agree on the last letter** (review F1). What `verify` passes and
     `fmt` leaves unchanged, the build accepts; where the build refuses, its message names the
     form `fmt` writes. The fix of D-0158 item 1 refused a recorded variant of a keyword's word
     used as a name in backticks, which the tool built before.
  2. **`to-hybrid` of a Mode A file prints the compound-collision lines** `to-yiddish` prints
     (review F2).
  3. **The files of one `gikh fmt` call are one program for the no-join rule** (review F3; this
     closes D-0159 item 4's limit for one call and task 0208): if two spellings that come out
     alike are two names anywhere in the files of the call, no file of the call is rewritten.
     Files formatted in separate calls are still not seen together.
  4. **A project dictionary that maps two different English names to one Yiddish name is an
     error** (review F4): the conversion refuses it and writes nothing. Until now it was written
     with a warning and the program meant something else.
  5. Not changed: the wording of the join message for three names, and a name spelled like a
     keyword without its final letter, which `fmt` makes the keyword (the build then fails,
     loudly).

## D-0161 — The label-restoring rule of task 0204 after its review: it stands back where the tool cannot know the program's own members

- **Addresses:** design
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** orchestrator (claude-fable-5-2), tentative, on the review of rev-0204
  (`evidence/W09/0204-review.md` in the lane's workspace until the merge,
  `VERDICT: APPROVE WITH CHANGES`)
- **Tasks:** tasks/0204-*.md, tasks/0211-0204-review-changes.md, tasks/0207-unwrapped-members-wider.md
- **Decision:**
  1. **The rule of D-0159 item 1 does not apply anywhere in a target in which a file imports a
     module the library does not know** (widened on 2026-12-15 from "in a file that imports":
     the tests lane found that an import in one file makes that module's extension members win
     in every file of the target) (another module of the project, a third party's). The review built the
     silent case: a second module extends `Array` with its own `drop(while:)`; English prints
     the program's own result, the fixed tool wrote the English label and the program compiled
     and called the library's member. There the program stays as before the rule: the Yiddish
     label, which the compiler refuses or which names the own member.
  2. **The rule does not apply under `--no-target-facts`.** Without the facts the tool cannot
     know the target's own members; the same silent case arose between two files of one target.
     A held test that expected restored labels under the opt-out is corrected by its author.
  3. **An own member with a labelled variadic parameter keeps its Yiddish label** (the review's
     loud regression, `bag.zzq(items: 1, 2, 3)`).
  4. Both of items 1 and 2 give up repairs to exclude a silent wrong meaning. Facts of
     dependency targets would win them back; that is part of task 0207.

## D-0162 — The user's rulings of 2026-12-15: the build enforces no spelling style; the weather word stays; the release phase starts now; the lock history is repaired

- **Addresses:** design
- **Kind:** mixed
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-15
- **Decided by:** the user; the readings are the orchestrator's (claude-fable-5-2) and are marked
- **Tasks:** tasks/0192-*.md, tasks/0212-build-no-last-letter-check.md
- **The user's words:** "you may split the commit / just go with the current word for weather
  for now / what is the word that is not in official final form? we don't want the transpiler
  enforcing arbitrary style rules, either the word is a symbol in something or not valid /
  are you using fable for all subagents? can you try to be more efficient and use other
  models? / get started on WR now, i need to see this in action"
- **Decision:**
  1. **The build makes no last-letter check** (D-0158 item 1 and D-0160 item 1 are withdrawn).
     Reading: the build does not refuse a name for how it is spelled; a name either resolves
     to a symbol (a lexicon word, a dictionary entry, a declaration) or it does not, and then
     the compiler says so. `נעצ` and `נעץ` are two names to the build. Final forms stay what
     `gikh fmt` writes (the user's A5 ruling) and what `verify` reports; `fmt` never joins two
     names (D-0158 item 2, D-0160 item 3 stand). D-0156 item 1 (a one-letter name) is settled
     by the same words as far as the build goes.
  2. **`condition` keeps its current word**, באַדינג, for now (D-0152 item 1 stays as it is).
  3. **The release phase starts now**, before W09 is closed (D-0149 said after W09).
  4. **Commit `ab368348` is split** into a tests-only commit and the rest, and `attempt-003`
     was force-pushed once for it. `testlock.py verify` is clean again; W00.3 can pass.
  5. Lanes run on cheaper models where the work allows (the orchestrator's choice per lane).

## D-0163 — The acceptance run of the release phase happened; what it showed; the next round on task 0204

- **Addresses:** process
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative
- **Tasks:** tasks/0192-*.md, tasks/0213-facts-cover-all-sources.md, tasks/0214-names-swift-needs-in-english.md, tasks/0215-evidence-with-account-name.md
- **Record:**
  1. **The acceptance run of 2026-12-15** (a fresh Claude session on Opus in tmux, in a directory
     outside the repository, given the spec and the install instructions only) installed `gikh`
     by Homebrew from a local tap, took the package by a `file://` URL in five XcodeGen
     projects, and built the five programs in about 35 minutes. The independent review
     (`evidence/WR/review.md` in the lane's workspace until the merge, `VERDICT: APPROVE WITH
     CHANGES`) scanned all five transcripts: no read of this repository or of the examples.
     Nothing was published. The release work is not merged; task 0192 stays open until the
     review's changes are in and the screenshots are taken.
  2. **Evidence of a session is collected as a derived summary only.** A session transcript
     holds the user's email address and a terminal log the account name; neither goes into the
     repository. One local commit held such a log; it was removed before any push.
  3. **The release is a separate trimmed repository** holding only the tool (the user: the
     example apps and the viewer are not published); until now the tag shipped the whole tree.
  4. **Defects the run showed, to be fixed in the transpiler** (task 0214): names Swift needs in
     English are translated — a custom `main` and a custom `CodingKeys` are silently ignored,
     ArgumentParser option names become Yiddish, SwiftData `@Model` types with Yiddish names
     crash at run time. And the wrapper library covers only what the five example apps use.
  5. **Task 0204, third round** (review `evidence/W09/0211-review.md`, `VERDICT: APPROVE WITH
     CHANGES`): the facts of a target cover the imports of all its Swift sources, `.gikh` and
     `.swift` alike (task 0213). Sources another build plugin generates cannot be seen: a
     recorded limit. If the next review finds another silent case, the user is asked whether
     the label-restoring rule of D-0159 is kept at all: with D-0161 it now applies only in a
     target without any unknown import.

## D-0164 — A stopping rule for reviews; the release work merged; the choices of the release phase

- **Addresses:** process
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative; item 1 after the user's remark of 2026-12-16 that the build has stood at 75 % too long
- **Tasks:** tasks/0192-*.md, tasks/0216-english-callers-of-gikh-declarations.md
- **Record:**
  1. **One review round per change.** A finding blocks a merge only if it affects the five
     example apps or an ordinary program on the normal build path. Every other finding becomes
     a task, and the limit is written into the docs. Reason: since 2026-12-02 the count of
     passing checks has not moved (124 to 125 of 166) while three chains went through three
     and four review rounds; "no silent case known" cannot be reached by a transpiler that
     works without type information, and each round found a rarer case than the last.
     The chains of tasks 0189 to 0212 and 0204 to 0213 are merged under this rule when the
     reviews in flight return, with no further round.
  2. **The release work is merged** as "works locally, not published": review
     `evidence/WR/review.md` (`VERDICT: APPROVE WITH CHANGES`), its changes in
     `evidence/WR/fix-report.md`; the orchestrator ran WR.5, WR.6 and WR.7 on the result (pass)
     and scanned the diff for private data. WR.4 (it installs by Homebrew) was last run before
     the trimming. The 15 scripts under `scripts/release/` are locked. Task 0192 stays open for
     the screenshots of the four apps and for publishing, which waits for the user (a license,
     a public tap and release repository).
  3. **The choices of the release phase** are those of `docs/release.md` §6 (C1 to C16), among
     them: the plugin runs the package's own `gikh`, built from source; no binary target and no
     bottle in the first release; the umbrella product stays, undocumented, until task 0188;
     version 0.1.0; the release is a separate trimmed repository; acceptance evidence is
     derived, never raw; the version-skew notice is a warning in the `--project` commands only;
     no license is chosen.
  4. **`fmt` and two names that differ only in the last letter** (finding F1 of
     `evidence/W09/0212-review.md`): the behaviour is kept. The user: `fmt` corrects a non-final
     last letter, long the rule. `fmt` refuses only when both spellings are declared in the
     files of its call. Accepted limit: a file formatted without the file that declares both.
  5. **An English `.swift` file that calls a declaration written in Gikh by its English name**
     can silently reach a library member (task 0216); older than this work, independent of
     §4.18, a documented limit until then.

## D-0165 — Part 2 of the spelling pass and the fix of task 0204 are merged; reviewed lock change of five files

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the independent reviews named below
- **Reviewed by:** rev-0189, independent of the lanes; `evidence/W09/0189-review.md` (the five lock changes), and rev-0212, `evidence/W09/0212-review.md` (only those five locked files changed)
- **Tasks:** tasks/0189-*.md, tasks/0204-*.md, tasks/0205-*.md, tasks/0206-*.md, tasks/0208-*.md, tasks/0210-*.md, tasks/0211-*.md, tasks/0212-*.md, tasks/0213-*.md, tasks/0217-fmt-and-dictionary-follow-ups.md, tasks/0218-pin-the-facts-of-swift-sources.md
- **Record:**
  1. **Merged:** part 2 of the spelling pass (tasks 0189, 0206, 0210, 0212; reviews
     `evidence/W09/0189-review.md`, `0206-review.md`, `0212-review.md`, the last `VERDICT:
     APPROVE` under D-0164 item 1) and the label-restoring rule of §4.18 with its stand-backs
     (tasks 0204, 0205, 0211, 0213; reviews `0204-review.md`, `0211-review.md`,
     `0213-review.md`, the last `VERDICT: APPROVE` under D-0164 item 1). One conflict between
     the chains, in `to-hybrid` (`Sources/gikh/TranspileCommands.swift`), resolved by the
     orchestrator: the structure of task 0213, with the collision lines of D-0160 item 2 printed
     in its A→B pass. The whole `swift test` on the result: 1319 tests, 21 failing, all in
     `T0157_*`/`T0158_*` (red by design).
  2. **Reviewed lock change.** Five locked files changed with part 2, each approved by the
     first review (`evidence/W09/0189-review.md`) as following from the user's rulings D-0144
     and D-0148 (final forms by default, compound entries, the string escape):
     `Tests/Fixtures/W06/corpus/rewrites.gikh.expected`,
     `Tests/GikhCoreTests/W02_0_LexiconLoading.swift`, `Tests/GikhCoreTests/W05_2_Markers.swift`,
     `Tests/GikhCoreTests/W06_1_Golden.swift`, `Tests/GikhCoreTests/W06_2_RoundTrip.swift`.
     The new suites `T0189_*`, `T0204_*`, `T0205_*`, `T0206_*`, `T0210_*`, `T0211_*`,
     `T0213_*` and their fixtures are locked as new files.
  3. **Choices of the implementers, kept.** Task 0210: `to-english --project` refuses a
     colliding dictionary as `to-yiddish` does. Task 0211: a known module is a wrapper module
     of the library only; the facts line `unknown-import`; without facts the rule stands back.
     Task 0213: on the plugin path a plain `.swift` file gives its imports only; `to-hybrid`
     gives a Mode A input the whole facts of its Mode B text, so the two paths agree only when
     no input is Mode A; a directory given to `target-facts` or `to-hybrid` includes
     `Package.swift`, whose import switches the rule off for a package root (loud).
  4. **The label-restoring rule is kept** (tentative; the user is asked). It restores no label
     in the five example apps; it serves programs that call library members the wrappers do not
     cover, which is what the acceptance run of the release phase showed a newcomer meets first.
  5. **Left as tasks** (D-0164 item 1): task 0217 (`fmt` with an unreadable file writes the
     others; `lexicon --add` writes an entry the tool refuses; the message of that refusal; doc
     and comment sentences that still say the build refuses a last letter; partial writes) and
     task 0218 (no test pins that the plugin hands the `.swift` sources to the facts step, nor
     imports with attributes, nor choice 2 of task 0213; in Xcode an excluded `.swift` file
     still counts). Until 0218 a later change could bring the silent case back unseen.

## D-0166 — Reviewed lock change: the evidence check of the English originals can produce fresh evidence

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-check2, independent of the lane that proposed it; `evidence/W09/evidence-lock-change-review.md` (`VERDICT: APPROVE WITH CHANGES`; the diff applied is the reviewer's, not the proposal's)
- **Tasks:** tasks/0150-*.md
- **Record:**
  1. `scripts/examples/check-2.sh` (the check of W09a.2 to W09e.2) changes in three ways. With
     `GIKH_REBUILD=1` it first builds, runs and writes the fresh evidence to
     `GIKH_EVIDENCE_OUT`, and only then compares the committed evidence: until now it stopped on
     stale committed evidence before building anything, so the check could never renew its own
     evidence. The rebuild mode still fails while the committed set is stale (the proposal
     skipped that comparison; the reviewer showed that `GIKH_REBUILD=1 scripts/check.sh` would
     then have passed falsely). The home path is replaced in the new build log. The cli
     transcript runs in a directory that has `Samples/`.
  2. Normal mode is unchanged: the reviewer compared the old script, the proposal and the fix on
     ten cases (stale, fresh, tampered, missing files) with identical output.
  3. The user, 2026-12-16: the account name in a home path of committed evidence is fine; no
     file is deleted and no history rewritten (task 0215 closed). The email address, session
     transcripts and screenshots of anything outside an app's own window stay out.
  4. Known and left: W09b.2 to W09e.2 pass on a matching sources hash with an old screenshot.

## D-0167 — Tasks 0157 and 0158 merged; reviewed lock change of six files; no test is red by design any more

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0158, independent of the implementer; `evidence/W09/0158-review.md` (`VERDICT: APPROVE`; each of the three patches approved hunk by hunk)
- **Tasks:** tasks/0157-*.md, tasks/0158-*.md, tasks/0219-concrete-statics-and-w07-8-notes.md
- **Record:**
  1. **Merged:** the generator writes static wrappers of `where Self ==` protocol extensions
     through a local `viaProtocol` helper (task 0157) and gives every wrapper `set` a `_modify`
     (task 0158), in the form D-0132 accepted; the library is regenerated (six modules). The
     21 tests of `T0157_*`/`T0158_*`, red by design since 2026-12-02, pass. The reviewer's whole
     `swift test` with the patches applied: 1319 tests, none failing.
  2. **Reviewed lock change, six files.** Foreseen by D-0132:
     `Tests/Fixtures/W07/expected/״קיט/״קיט.swift`, `Tests/GikhCoreTests/W07_3_Derivation.swift`,
     `Tests/GikhCoreTests/W07_4_Words.swift`, `Tests/GikhCoreTests/W07_8_Mutability.swift` (the
     golden gains two `_modify` blocks, line numbers move, the helpers expect the third
     accessor). Not foreseen: `Tests/GikhCoreTests/T0151_1_TypeImports.swift` (a count goes
     from 2 to 3 and stays exact) and `scripts/checks/W07.8.sh` (one more pattern, for the
     three-statement getters; the reviewer showed the patched check still catches a missing
     attribute, an attribute without its reason and a getter that returns another member).
  3. **Resolution parity**, differing lines before and after: cli 15 to 13, swiftui 10 to 3,
     charts 23 to 11, swiftdata 8 to 1, viewer 8 to 8; no new line. W09a.11 to W09e.11 stay
     open until the known-differences list (task 0184).
  4. **Left as a task** (0219): a use through a concrete type (`let m: Material = .bar`) now
     reaches the protocol's static where English reaches the concrete type's own; the values
     are equal and no app has that form. Two notes on what W07.8 does not read.


## D-0168 — W09x.11 passes on a reviewed known-differences list; reviewed lock change of `scripts/examples/` and the six checks; rulings on six findings

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), carrying out the user's ruling of 2026-12-06 (task 0184), on the review named below
- **Reviewed by:** rev-0184, independent of the implementer; `evidence/W09/0184-review.md` (`VERDICT: APPROVE WITH CHANGES`; the reviewer's corrected diff is applied as written; no entry leaves a list)
- **Tasks:** tasks/0184-*.md, tasks/0172-*.md, tasks/0185-*.md, tasks/0169-*.md, tasks/0221-cgfloat-wrapper-for-cgpoint.md
- **Record:**
  1. **The mechanism.** One list per app, `scripts/examples/known-differences/<app>.txt`,
     locked, so each change of a list is a reviewed lock change. A line is identified by its
     file, the normalised text of its Mode A line and the occurrence of that text; an entry
     names each differing reference with its kind and gives a reason. `W09x.11` fails on a
     differing line that is not listed, on a listed line that differs otherwise than listed,
     on a stale entry and on a malformed or missing list. `W09x.12` has no list. The new
     check `W09.14` runs the helper's self-test (29 cases); the total of checks is 167.
  2. **Listable kinds beyond task 0184's (orchestrator's ruling, tentative):**
     FORWARDED-AUTOCLOSURE (the wrapper forwards the `default:` of a dictionary subscript;
     it runs once and lazily in both modes) and CGFLOAT-DOUBLE (a `CGPoint` of `CGFloat`
     values goes through the `Double` wrapper; results are bit-identical; task 0221 removes
     the three entries). **Not listable:** a key path that names a wrapper (`\.צאָל`, charts
     `WeatherStore:74`): it is another key path, `==` is false, so behaviour can differ
     elsewhere. `W09c.11` stays failing on that one line until task 0169.
  3. **Two reader rules of the helper (N1, N2):** the second name of a `let a: A, b: B`
     list and a generic parameter are read as declared names. They remove seven lines of
     charts and both differing requirements of `W09b.12`, which were misreadings of the
     helper, not differences of Mode C. The review's finding F1: with these rules a Mode C
     that names ANOTHER own member of such a list passed unseen; corrected: a name class
     that holds several English names fails the check. No app has such a class.
  4. **Lists as merged:** cli 13, swiftui 3, charts 3, swiftdata 1, viewer 8 entries; the
     reviewer reproduced each and checked each kind's behaviour with a program of its own
     (`-Onone` and `-O`, no difference).
  5. **Known limits (the review's notes, not blocking under D-0164):** the kind label of an
     entry is not tied to its reference, so only review keeps a key path off a list; an
     entry can move to another line of the same text and the same references; two looser
     mutations of N1/N2 survive `W09.14` and change nothing on the five apps. Task 0185
     brings each list to empty.
  6. **Locked files replaced (seven):** `scripts/checks/W09a.11.sh`, `scripts/checks/W09b.11.sh`,
     `scripts/checks/W09c.11.sh`, `scripts/checks/W09d.11.sh`, `scripts/checks/W09e.11.sh`
     (each passes its app's list to the comparison and says so in its name),
     `scripts/examples/parity.sh` (hands the list on; refuses it for the witness comparison),
     `scripts/examples/sil_parity.py` (the list, the rules N1/N2, the correction of item 3).
     Added: the five lists, `scripts/checks/W09.14.sh`,
     `scripts/examples/known_differences_selftest.py` and its fixtures.

## D-0169 — Task 0154: the cli's help line breaks alike in both builds; reviewed lock change of two checksum lines of the W08.1 goldens

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the reviews named below
- **Reviewed by:** rev-0154b, independent of the implementer; `evidence/W09/0154-review-2.md` (`VERDICT: APPROVE`). The first form was rejected by rev-0154 (`evidence/W09/0154-review.md`)
- **Tasks:** tasks/0154-*.md, tasks/0220-argumenthelp-wrapper-and-unknown-names.md
- **Record:**
  1. **The edit.** One line of the cli's English original (`Sources/Commands.swift:118`): the
     argument's help string gets a forced line break before the list of values, so
     ArgumentParser breaks `--help` at the same place in the English and the Yiddish build.
     The comparison of the transcripts (`transcript_names.py`) is not loosened.
  2. **Forms not taken.** Dropping the list (first proposal) lost `allCases`, `rawValue` and a
     `joined(separator:)` and broke the pinned anchor `Swift.CaseIterable allCases` of
     `Tests/Fixtures/W08/apps/cli/anchors.txt`: rejected. The list in `ArgumentHelp`'s
     `discussion:` does not build in Yiddish: the library has no wrapper of `ArgumentHelp`
     (task 0220).
  3. **Known limit.** The layout holds while the Yiddish list of values is 26 to 34
     graphemes long (29 today). A rename beyond that moves the break and `W09a.8` fails;
     it cannot pass wrongly (the review planted a moved break).
  4. **Locked files replaced (two, one line each):**
     `Tests/Fixtures/W08/apps/cli/sources.sha256` (the checksum of `Sources/Commands.swift`) and
     `Tests/Fixtures/W08/apps/viewer/sources.sha256` (the checksum of `Harness/main.swift`:
     task 0150 reworded that file's header comment in Yiddish without the golden, so `W08.1`
     failed since then; the review showed the difference is five comment lines). No scan
     output and no anchor changes.
  5. **Lesson recorded:** a lane or the orchestrator that edits an English original runs
     `W08.1` before the merge.

## D-0170 — W10 starts: tests first are locked; tentative answers to the test plan's six questions

- **Addresses:** checks
- **Kind:** execution
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative; item 1 needs the user at the screen
- **Tasks:** tasks/0222-*.md, tasks/0223-*.md, tasks/0224-*.md, tasks/0225-*.md
- **Record:** the recommendations of `docs/w10-test-plan.md` §5 are taken as written.
  1. **Q-A, "from the open dialog" (W10.1):** an assisted run. The user picks the file in
     the panel and presses Return; the check proves the rest and captures only the app's
     own window. No check reads, drives or captures a system file panel. Until the user has
     done that run once, W10.1 is open on that part.
  2. **Q-B, the sidebar's folders (W10.4):** the checks launch the viewer with the sample's
     top-level file; the app does not look for a project root above the opened file (the
     design does not ask for it). Row 4 of W09e.9 gets steps that work from there (a
     reviewed lock change, with task 0224).
  3. **Q-C, "distinct colours" (W10.3):** the four required classes differ pairwise by
     ΔE ≥ 20; keyword pink against string red (about 16) does not pass, one colour of the
     viewer changes (task 0223).
  4. **Q-D:** the model probe is written in Mode C and names the app's Yiddish names.
  5. **Q-E:** W10.3 builds and runs the app's own harness (task 0222 closes its eight
     library gaps).
  6. **Q-F:** W10.6 reruns the twelve W09e checks.
  7. **Order.** The W10 checks, helpers and fixtures are locked now, before any
     implementation. Steps written without a screen are tuned in task 0224's first GUI run;
     that tuning and every re-pin an edit of the viewer's original causes (W08.1 goldens,
     `mode-a.sha256`, the viewer's evidence, its known-differences list and fallbacks
     table) go into ONE reviewed lock change at the end (task 0223), not one per feature.

## D-0171 — Task 0169: key paths that may name a wrapper are reported; the listable kind KEYPATH-AS-FUNCTION, guarded by the helper; a hole of the parity check closed

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative, on the review named below
- **Reviewed by:** rev-0169, independent of the implementer; `evidence/W09/0169-review.md` (`VERDICT: APPROVE WITH CHANGES`; the reviewer's corrected diff is applied as written)
- **Tasks:** tasks/0169-*.md, tasks/0226-key-path-roots-from-the-index-store.md, tasks/0185-*.md
- **Record:**
  1. **No restoring rule.** A key path such as `\.צאָל` whose root the text does not show
     cannot be decided by the B→C step: charts and the cli declare an own member of that
     name, and the root needs a type checker. A rule that guesses breaks a program that
     maps over its own type. The sound route is the compiler's index after a build
     (task 0226, not started). `docs/b-to-c.md` §4.17a.
  2. **No silence.** Every property component of a key-path literal that stays Yiddish in
     Mode C while the library has a `var` of that name is reported with a reason
     (`gikh to-hybrid --key-path-report`): cli 1, swiftui 0, charts 2, swiftdata 3,
     viewer 0. The report is an upper bound (four of the six are own members).
  3. **D-0168 item 2 narrowed.** A key path that names a wrapper stays not listable as a
     VALUE. Listable is the new kind KEYPATH-AS-FUNCTION: a key-path literal written
     directly as the argument of a function-typed parameter, which the compiler converts
     to a closure, so no key-path value exists whose identity could be observed. The helper
     enforces it: the kind is refused unless every key path of the line, in both modes, is
     used only by reference counting and by the compiler's key-path thunk, recognised by
     its body (the review's F1: an `@autoclosure` that holds a key-path value was taken for
     the conversion in the first proposal).
  4. **A hole of `W09x.11` closed (the review's F2).** The helper erased the module of an
     extension, so a member of the library's own extension (`Collection.צאָל`) compared
     equal to the standard library's (`Collection.count`) where the app declares both names
     itself; as a key-path value that hid a real difference. The library's extension module
     is now kept. Effect: the cli gains one KEYPATH-AS-FUNCTION entry (`TextStatistics:44`),
     four rows of the cli's and charts' lists are reworded; swiftui, swiftdata and the
     viewer are unchanged; `W09x.12` is unchanged.
  5. **Lists as merged:** cli 14, swiftui 3, charts 4, swiftdata 1, viewer 8. `W09c.11`
     passes; with it every W09 check that needs no screen passes.
  6. **Locked files replaced:** `scripts/examples/sil_parity.py`,
     `scripts/examples/known_differences.py`, `scripts/examples/known_differences_selftest.py`,
     `scripts/examples/known-differences/charts.txt`,
     `scripts/examples/known-differences/cli.txt`, and the other files of
     `evidence/W09/0169-proposed-lock-change/0169-lock-change.patch` with the review's
     corrected diff. Added: the fixtures of the new self-test cases, the two test files of
     the T0169 suite.
  7. **Notes of the review, not blocking (D-0164):** a KEYPATH-AS-FUNCTION row is not
     checked to be a key-path reference; escaping parameters are refused conservatively;
     the report's reason gives only the first obstacle; subscript components are not
     reported.

## D-0172 — W11 starts: the baseline (214 English names in Mode C), the cut of the first pass, tentative answers to the plan's six questions

- **Addresses:** checks
- **Kind:** execution
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative
- **Tasks:** tasks/0227-*.md, tasks/0228-*.md, tasks/0229-*.md, tasks/0230-*.md, tasks/0214-*.md, tasks/0226-*.md
- **Record:** the recommendations of `docs/w11-plan.md` §4 and §5 are taken as written.
  1. **Baseline.** An English name is one row of the tool's fallback report. Before: cli 33,
     swiftui 44, charts 36, swiftdata 76, viewer 25; 214 in all
     (`evidence/W11/baseline/counts.tsv`, its checksum pinned in the locked helper).
  2. **The cut.** One generator feature, Yiddish declarations of five macros (`State`,
     `Observable`, `Model`, `Query`, `Predicate`; task 0227), takes 214 to about 155. Every
     other class is impossible by the compiler or by meaning and closes as `wontfix` with a
     reproducer (tasks 0228, 0229). No new word is needed.
  3. **Q1, impossibility without a compiler error** (key paths; SwiftData's member
     attributes): where Yiddish compiles and means something else, a reproducer whose
     compiled run or expansion dump prints `DIFFERENT: …` stands for the compiler error the
     handover asks for, cited in the task's `closed_reason`.
  4. **Q2, `print`:** not wrapped. A Yiddish function that joins and calls `print` would
     remove 17 rows but is a reimplementation, and the library is renames only. Open to the
     user as a question (QUESTIONS.md K1).
  5. **Q3:** tasks 0214 and 0226 add English to Mode C for correctness; both are scheduled
     after W11's tag (the deferral W12.2 asks a reason for: W11.2 forbids a count above the
     baseline).
  6. **Q4:** tasks 0059 and 0060 close as `wontfix` with their own reproducers, not merged
     into 0092. **Q5:** tasks 0096, 0097 and 0103 close as `done` with evidence. **Q6:**
     W11.3 may read the log of a full run at the same commit; a missing screen is never a
     pass.
  7. **Risk kept in view.** `@State`'s storage is found at run time through mangled names;
     task 0227 is not merged before the four windowed apps have run their W09x.9 on it,
     which needs the screen.

## D-0173 — W11: ten fallback tasks closed `wontfix` on reproducers; `@_implements` is not a reduction

- **Addresses:** checks
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative; the review of the W11 closures is one round at task 0230, over tasks 0228 and 0229 together
- **Tasks:** tasks/0228-*.md, tasks/0059-*.md, tasks/0060-*.md, tasks/0092-*.md, tasks/0093-*.md, tasks/0094-*.md, tasks/0095-*.md, tasks/0107-*.md, tasks/0127-*.md, tasks/0128-*.md, tasks/0129-*.md, tasks/0099-*.md
- **Record:**
  1. **Closed with a minimal reproducer and the compiler's error** (`evidence/W11/wontfix/<id>/`,
     `evidence/W11/0228-report.md`): 0093 (override), 0094 (a case pattern), 0095 (a
     parameter pack cannot be forwarded to `print`), 0107 (the wrapper's overload is
     ambiguous), 0127 (`@escaping`), 0128 (`Any` cannot be extended), 0129 (a tuple label).
  2. **Protocol requirements (0059, 0060, 0092; 83 of the 214 names).** A route compiles
     that the W07 experiments had not tried: `@_implements(View, body)` on a Yiddish
     member. It is not taken and the tasks close `wontfix`: Mode C would hold four English
     names where it holds one today (`_implements` twice, the associated type, the
     requirement), W11 counts the English of Mode C; it does not compile with `some View`,
     the form every real view body has (recorded error); the attribute is underscored.
     Mode B is Yiddish either way.
  3. **0099 (`#selector`)** stays open for task 0229: an `@objc` forwarder compiles but the
     selector is another one, so a lookup by name misses it.
  4. **Recorded, not taken:** a more specialized wrapper for 0107 is another declaration (a
     `Substring` title still reaches the original); the joiners for 0095 and 0129 are
     reimplementations, and the `Any...` one prints differently.

## D-0174 — Task 0222 merged: the viewer's harness builds in Yiddish; the generator skips deprecated setters and reads a Clang submodule

- **Addresses:** checks
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0222, independent of the implementer; `evidence/W10/0222-review.md` (`VERDICT: APPROVE WITH CHANGES`: this entry and task 0231; no change of code before the merge)
- **Tasks:** tasks/0222-*.md, tasks/0223-*.md, tasks/0231-generator-deprecated-accessors-and-clang-items.md
- **Record:**
  1. **Merged.** Eleven library symbols are selected for the viewer's own harness
     (`exit(_:)`, `FileManager.enumerator(at:…)`, `NSEnumerator.allObjects`, `zip(_:_:)`,
     `CommandLine.arguments`, `Range.lowerBound`, `Range.upperBound`,
     `Sequence.allSatisfy(_:)`, `String(contentsOfFile:encoding:)`,
     `String.UnicodeScalarView.startIndex`, `Substring.unicodeScalars`); `String(format:_:)`
     stays a variadic fallback. Every Yiddish name is built from words that were already in
     the lexicon files and equals what `Harness/main.gikh` already wrote; no lexicon file
     changed. The regenerated library only gains lines; the five apps' Mode C is unchanged;
     no golden moved.
  2. **Generator, deprecated setters.** A setter that its own `@available` makes deprecated
     or unavailable is not forwarded (the library builds with warnings as errors;
     `CommandLine.arguments` is wrapped read-only). No wrapper that existed lost anything.
  3. **Generator, `submodule:`.** A Clang item of `bibliotek/config.yaml` may name an
     explicit submodule, which the interface of the whole module does not print
     (`{module: _DarwinFoundation3, clang: true, submodule: _stdlib}` reaches `exit`). A
     configuration key the design did not have; of the submodule's 96 functions only `exit`
     is selected.
  4. **State of W10.3.** The harness builds with `gikh compile` (0 errors) and runs with
     one failing case, which the English original fails too: its case string has the
     keyword in the spelling before D-0141. The edit of the original is task 0223's.
  5. **The review's notes, task 0231 (not blocking, D-0164):** a deprecated getter is still
     forwarded and the documentation says "accessor"; a dropped setter is not recorded in
     the manifest, the coverage or the fallback report; two Clang items of one module would
     share a label.

## D-0175 — W11: tasks 0168 and 0099 closed `wontfix` on behaviour proofs; generated constants are not taken

- **Addresses:** checks
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative; reviewed with the other W11 closures in one round at task 0230
- **Tasks:** tasks/0229-*.md, tasks/0168-*.md, tasks/0099-*.md, tasks/0098-*.md, tasks/0100-*.md, tasks/0232-generated-key-path-and-selector-constants.md, tasks/0226-*.md
- **Record:**
  1. **0168, key paths.** The rename is proven another key path
     (`evidence/W11/wontfix/0168/`): the two compare unequal, a dictionary keyed by key
     path misses it, `MemoryLayout.offset(of:)` gives `nil`. At `-O` the reflected name is
     merged, so the proof rests on equality, lookup and offset.
  2. **0099, `#selector`.** The `@objc` forwarder has another selector; a lookup by Apple's
     name misses it.
  3. **The route that is equal is not taken:** a generated static constant per member, with
     the B→C step rewriting the literal to it. It is new library surface, not a rename (the
     design's library is renames only); for key paths it needs the root type of every
     `\.x`, which the B→C step does not have (D-0171; task 0226), and fails where a literal
     converts to a function; no example app has a selector. The working sketch is kept in
     the evidence; task 0232 (a feature, not started).
  4. **0098 and 0100** have their evidence ready (`@main` is an unknown attribute in
     Yiddish; SwiftData's member attributes lose their metadata, shown by a run; a wrapped
     method inside `#Predicate` is refused by the macro, two wrapped properties crash in
     SwiftData) and stay open until task 0227 lands, which removes their reducible part.

## D-0176 — Release: the privacy scan allows the copyright holder's name on two lines of the root `LICENSE.md`; reviewed lock change

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), carrying out the user's ruling of 2026-12-16 (the license file is theirs and public), on the review named below
- **Reviewed by:** rev-wr7, independent of the implementer; `evidence/WR/wr7-review.md` (`VERDICT: APPROVE WITH CHANGES`; the reviewer's corrected diff is applied as written)
- **Tasks:** tasks/0192-*.md
- **Record:**
  1. **The allowance.** In the file at exactly `LICENSE.md` under the scan's `--root`, the
     git user's full name is accepted on a line that is entirely the copyright notice or
     entirely the definition of the copyright holder. An email address, a home path, a
     part of the name, the name on any other line or in any other file (a license in a
     subdirectory, a look-alike name, a symbolic link) are refused as before; without
     `--root` nothing is allowed.
  2. **Locked files replaced (two):** `scripts/release/privacy-scan.py` and
     `scripts/release/checks/WR.7.sh`. In WR.7 only `--root` is new; the scanned path stays
     the whole unpacked directory (the review's finding 1: the first proposal narrowed the
     path, so a file beside the release directory in the tarball would have gone
     unscanned). Added: `scripts/release/privacy-scan-selftest.sh`, 31 cases with a made-up
     name (the review's finding 2: one case passed for the wrong reason and a mutant that
     ignored `--root` survived; corrected).
  3. **Result.** WR.7 passes again; WR.5 and WR.6 pass. Nothing was published.

## D-0177 — The percent-done figure counts open tasks that no check covers

- **Addresses:** process
- **Kind:** execution
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the user's instruction of 2026-12-16 ("make sure to update percentage with big changes discovered in review")
- **Tasks:** none
- **Record:**
  1. **Why.** The figure counted exit checks only (146 of 167, 87 %). The triage of the 96
     open tasks (`evidence/W12/open-tasks-triage.md`) found 13 large and 24 small tasks that
     no check covers and that W12.2 does not let stay open, so the figure overstated how near
     the end is.
  2. **The measure.** Total = the exit checks + units for every open task no check covers:
     large 3, small 1, a task that lacks only a review, a ruling or a log line 1, all
     deferrals together 2; a task counted by a check or closing with another task adds
     nothing. A unit is earned when the task closes with evidence. Today: 146 of 237, 62 %.
     The weights are a rough judgment, not a measurement of effort; they are fixed here so
     that the figure can only move by work done or by work found, and each such move is a row
     in the table of `PROGRESS.md`.
  3. **Reported.** Status reports give both: the adjusted figure first, the count of checks
     after it.

## D-0178 — How ביבליאָטעק declares the five Yiddish macros and how B→C keeps their names

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** implementer of task 0227 (claude-opus-5-5); the task and the locked suites T0227_1/T0227_2 settle the rest
- **Tasks:** 0227
- **Record:**
  1. **A new section of dictionary 5, `library-macros:`**, not a flag on `macros:` entries. An entry
     names the English macro, its Yiddish name and its module; it is never a fallback (no `task:`).
     `Predicate` keeps its arguments English (`arguments: english`), and that fallback names its own
     task (`arguments-task: "0100"`), required with `arguments` and refused without it. The section
     stands at the end of the file: W07.6's parser reads a section that follows `macros:` or
     `selectors:` as part of it, and would ask a library macro for a `task:`.
  2. **`Query(sort:)` stays a `macros:` fallback of task 0098**, used only where the library has no
     Yiddish-labelled initializer that takes the use's labels (in order, as a subsequence). Where it has
     one, the labels are Yiddish and the name is the library macro's.
  3. **Selection by the type's name.** A selected `{namespace, english}` without labels that names one
     of the five selects that namespace's macros of the name; `Model` was added to `selection.yaml`
     for this (SwiftData's `Model` is a macro only, so selecting it adds no wrapper).
  4. **A labelled macro is declared only when dictionary 2 has an initializer of the type with the same
     English labels**; it gets that initializer's Yiddish labels (the expansion calls `.init(<labels>:)`).
  5. **The form check accepts a public macro** whose `#externalMacro` names one of the five
     implementations (`BibliotekMacros.implementations`); any other macro is still a type declaration.
  6. **A macro read twice in one group** (Foundation's Swift interface and its Clang synthesis) is
     declared once; `#externalMacro` is written from the parsed module and type, on one line.
  7. **Two locked scripts need a change** (`evidence/W11/0227-proposed-lock-change/`): the expansion
     script's module directory, and `sil_parity.py`'s name of a macro expansion buffer. Not applied.

## D-0179 — SwiftData models: Mode C gives a `@Model` class and its stored properties ASCII names (tentative; question L1)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentatively, on the diagnosis of task 0178 (`evidence/W09/0178/diagnosis.md`); the user decides question L1
- **Tasks:** tasks/0178-*.md, tasks/0214-*.md, tasks/0233-*.md, tasks/0223-*.md
- **Record:**
  1. **The fact.** The Yiddish swiftdata app aborts at launch (check W09d.8, first run at the
     screen on 2026-12-16): `NSUnknownKeyException`, "The key '״מחבר' is not defined for this
     NSKnownKeysDictionary", thrown while Core Data builds its model, before any store is read.
     Core Data's SQLite store does not take an entity or attribute name that is not ASCII (a
     bare Objective-C program with the entity `Öther` aborts the same way); SwiftData takes
     these names from the Swift class and stored-property names and has no way to give
     another (`@Attribute(originalName:)` was tried: it still aborts). It is not a stale
     store: the abort comes in memory and with a fresh store as well. Probe r4 of task 0172
     was the same failure.
  2. **The rule (tentative).** Mode B is unchanged and stays wholly Yiddish. In Mode C a
     `@Model` class and each persisted stored property of it are written with an ASCII name,
     at the declaration and at every use (key paths and `#Predicate` included), and a
     `typealias` of the Yiddish name stands beside the class. This is a spelling the
     framework forces, as D-0022 is for module names; it is reported in the fallback report
     under its own class, not counted as a missing word.
  3. **Which ASCII name (the user's call, L1).** Default: the English name where the
     program's names table has one (the example apps do: an English and a Yiddish build then
     read the same store), otherwise a fixed ASCII spelling of the Yiddish letters. The
     alternative is the fixed spelling always.
  4. **Consequences.** Task 0178 is diagnosed; its fix is task 0214, which must cover stored
     property names as well as type names, tests first. W09d.8 and W09d.9 wait for it. The
     count of English names in the swiftdata app's Mode C rises by the model names; W11's
     figures are restated when it lands.
  5. **The viewer's abort (task 0233) is another matter**, recorded here because it was found
     in the same run: the ORIGINAL aborts the same way when a third pane is added in a window
     900 pt wide (four panes of at least 260 pt do not fit; AppKit stops the endless
     constraints pass). The fix is one line of the original (`minWidth: 120`), tested in a
     scratch copy, and goes into the single edit of task 0223 with a step that adds three
     panes. It is not a defect of the transpiler.
  6. **Narrowed the same day, before any implementation (this item replaces "at every use" in
     item 2).** The tests-first lane showed that a rename of every use by name is unsound for
     a transpiler that reads syntax: the swiftdata example has a tuple label with the Yiddish
     name of a model property. The rule is now the **forwarder**: in Mode C the stored
     property is declared with the ASCII name and, on the same line, a computed property with
     the Yiddish name that gets and sets it; the class has the ASCII name and the alias.
     Ordinary code keeps the Yiddish names. Only what SwiftData itself reads is renamed: member
     names in a predicate's body, and key paths given to a sort descriptor, a query, a fetch
     descriptor or a relationship's inverse. An initializer assigns `self.<ASCII>`. Probed
     with the compiler and a store, in memory and on disk, eight points
     (`evidence/W09/0214-tests-report.md`): all hold, among them that a write through the
     forwarder is saved, that observation of the forwarder fires on a write of the stored
     property, and that a predicate through the forwarder does abort at run time (so the
     narrow rename is needed). Mode C keeps Mode B's line count; C→B drops alias and
     forwarders. Tests locked: suite T0214_1 (45 tests: 27 red by design, 18 green) and the
     store script `scripts/w09/t0214-store.sh`.

## D-0180 — The example programs need not be perfect (the user's ruling)

- **Addresses:** process
- **Kind:** mixed
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** the user, in session ("new rule, the sample programs don't need to be absolutely perfect"); the reading below is the orchestrator's (claude-fable-5-2) and is open to correction
- **Tasks:** tasks/0223-*.md, tasks/0233-*.md, tasks/0234-*.md, tasks/0225-*.md
- **Record:**
  1. **The ruling**, in the user's words, is the quotation above. Nothing more was said; items 2
     to 5 are how the orchestrator applies it.
  2. **What still blocks.** A defect of an example app blocks a waypoint only if (a) it comes
     from Gikh itself (the transpiler, the library, the tools: the app is the proof of those),
     or (b) the app does not build, does not launch, or aborts in a flow its step file drives.
     So the swiftdata abort (task 0178/0214, D-0179) and the viewer's abort at a third pane
     (task 0233, one line) still get fixed.
  3. **What no longer blocks.** A flaw of look or handling in an app that is the same in the
     English original, or that does not bear on Gikh: it is written down as a known limit of
     the app (in its `SCREENS.md` or the task) and becomes a backlog task. Today that is, in
     the viewer: folders do not expand from the keyboard, the sidebar covers part of the second
     pane, the English "Hide Sidebar" label; no further polishing rounds on any app.
  4. **Checks are not loosened by this entry.** A locked check that fails only on such a flaw
     (W09b.9 for the one manual pinch row; W10.3 for a colour distance of 16.5 and 15.4 against
     20) stays failing until either the cheap fix is made or a reviewed lock change takes the
     requirement out, each with its own entry. Where the fix is a line in an original, the fix
     is preferred over changing the check.
  5. **The stopping rule for reviews (D-0164) reads accordingly**: a review finding about an
     example app blocks only under item 2.
  6. **Confirmed and extended by the user the same day** ("yup, i want to ship it this week,
     even with a few issues"): the reading above stands, and the aim is a release within the
     week of 2026-12-14 to 2026-12-20, with known issues listed rather than fixed where they
     do not come under item 2.

## D-0181 — Reviewed lock change: the GUI tools read headings, W10.4 clicks the folder's triangle, a `hover` step

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-gui, independent of both implementers; `evidence/W10/gui-lock-changes-review.md` (`VERDICT A: APPROVE WITH CHANGES`, `VERDICT B: APPROVE`; the reviewer's required comment is applied as written)
- **Tasks:** tasks/0224-*.md, tasks/0234-*.md
- **Record:**
  1. **Locked files replaced (four):** `scripts/examples/ui/ui.swift`,
     `scripts/examples/ui/w10ax.swift`, `scripts/examples/screens_rows.py`,
     `scripts/examples/check-w10.sh`.
  2. **A (task 0224).** A folder row of the viewer's sidebar is a heading to the
     Accessibility API. `w10ax.swift` lists headings among the window's texts, `ui.swift`
     takes a heading as a row, and W10.4 expands the folder with a click on its triangle
     (`click-at "881,68"`) where it pressed the right arrow, which does not expand a folder.
     The point belongs to the viewer's default 900 by 472 window; the limit is written above
     the line. The review compared every `click-row` of every step file with and without the
     change (one differs: W10.4's own, which failed before) and showed that no file-name
     assertion can be met by a heading. Two negative controls fail as they must.
  3. **B (task 0234).** `hover x,y` moves the pointer to a window point without a click;
     `screens_rows.py` accepts the step. Chart selection follows the pointer in the English
     and the Yiddish charts app alike (`evidence/W09/charts/hover-probe/`). No existing step
     changes. With the pointer off the chart, row 4 fails as "equals the previous one".
  4. **Runs with both applied** (the review's table): W10.4, W10.5, W10.2, W09c.9 (15 of 15),
     W09c.8, W09b.8 pass; W09b.9 lacks only the manual row 11.
  5. **Not taken now:** pressing the heading instead of the fixed point (the review's F1; it
     widens `click-button` for every app and swiftdata is unchecked). Follow-ups F2 to F5 are
     in the review.

## D-0182 — Reviewed lock change for task 0227: the parity script maps a library macro's name, with self-test cases; task 0227 merged

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0227, independent of the implementer and of the tests lanes; `evidence/W11/0227-review.md` (`APPROVE WITH CHANGES`, no blocking finding; its three required changes are made: the self-test cases of its §1c, the print line of its F2, and the correction of the implementation report's point 5 is noted here)
- **Tasks:** tasks/0227-*.md
- **Record:**
  1. **Locked files replaced (three):** `scripts/examples/sil_parity.py` (in the name of a
     macro expansion buffer, a Yiddish library macro's name anchored by `@` is read as the
     English macro's; the recorded pairs are printed), `scripts/examples/known_differences_selftest.py`
     (four cases), `scripts/w11/t0227-expansion.sh` (one line: the module directory).
  2. **Added to the lock:** the six fixtures under `scripts/examples/fixtures/parity-rules/macro/`,
     `Tests/GikhCoreTests/T0227_3_ImplementationChoices.swift` and `scripts/test-counts/T0227-impl`.
  3. **Why the cases came first.** Before them W09.14 let two faulty forms of the rule
     through ("map every name", "no `@` anchor"). A tests lane that wrote neither the rule nor
     the review added the cases as the review wrote them out; each of three mutants now fails
     the self-test (`evidence/W11/0227-selftest-report.md`). W09.14 and W09d.12 pass.
  4. **Correction to `evidence/W11/0227-impl-report.md`, point 5:** a project's own wrapper type
     named ״צושטאַנד does not shadow the library's macro; the imported macro wins, in English
     as in Yiddish. That is the behaviour before the change as well; no app is affected.
  5. **Merged before the screen runs, on the orchestrator's judgement** (the user wants the
     release this week, D-0180 item 6): the review found the expansions identical, the larger
     program's output identical, and headless rendering reads a `@״צושטאַנד` value. The screen
     checks that passed on the tree before the merge (W09b.8, W09c.8, W09c.9, W09e.8, W10.2,
     W10.4, W10.5) are run again at the next unlock; one that fails comes out of the count at
     once and is fixed forward.
  6. **Follow-ups of the review** (F1 to F10) go to the backlog as one task; none blocks.

## D-0183 — Task 0214: the implementation's choices for SwiftData model names in Mode C (the forwarder rule, D-0179 item 6)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** the implementer of task 0214 (claude-opus-5-5), where the locked suite T0214_1 and `scripts/w09/t0214-store.sh` leave a point open; pinned by the unlocked suite `Tests/GikhCoreTests/T0214_2_ImplementationChoices.swift` (14 tests, awaiting locking)
- **Tasks:** tasks/0214-*.md
- **Record:**
  1. **Where the ASCII name comes from**, in this order: the project's names table (a model in the
     module's namespace, a property in `<module>.<the model's ASCII name>`); else the lexicon's English
     reading of the Yiddish name, the one B→A writes (״בוך → `Book`, זײַט־צאָל → `pageCount`), when the
     reading has no issue; else the fixed spelling (point 2). A candidate must be an ASCII identifier that
     is not a Swift keyword. *Why the lexicon:* the build plugin passes no names table, and `gikh to-hybrid`
     and the build must write the same Mode C (W09x.7); the lexicon is the same in both, and its English is
     the original's, so the store has the columns an English app would have.
  2. **The fixed spelling:** `Y_` for a model, `y_` for a property, then one lowercase code per Unicode
     scalar joined by `_`: א a, ב b, ג g, ד d, ה h, ו u, ז z, ח kh, ט t, י y, ך kf, כ k, ל l, ם mf, מ m,
     ן nf, נ n, ס s, ע e, ף ff, פ p, ץ tsf, צ ts, ק q, ר r, ש sh, ת th, װ vv, ױ oy, ײ ey, ״ gs, ־ mk,
     ׳ gr; points: patach pt, kamatz km, dagesh dg, rafe rf, hiriq hq; a digit as itself; an ASCII letter
     `cu`/`cl` + the letter; anything else `x` + its hex value. One scalar, one code, no code a prefix
     of another when joined by `_`, so the spelling is reversible (״בוך → `Y_gs_b_u_kf`, טיטל → `y_t_y_t_l`).
  3. **A clash ignoring case** (SQLite's column names, Core Data's entities) between two models, or
     between two properties of one model, sends all those names to the fixed spelling.
  4. **The alias** follows the class's closing brace on the same line, `}; <access>typealias <Y> = <A>`,
     with the class's access modifier. **The forwarder** follows the stored declaration on its line,
     `; <modifiers>var <Y>: <type> { get { <A> } set { <A> = newValue } }`, with the property's
     modifiers and its type as Mode C writes it; attributes and the default value stay on the stored one.
  5. **ASCII is written** for a type that names a model (in every file, so the type is the class itself
     and not the alias in diagnostics and the SIL), for the root and components of a key path that
     SwiftData reads (the nearest call, attribute or macro, through labels and arrays only, is a sort
     descriptor, a fetch descriptor, `@Query`, `@Relationship`, `#Index` or `#Unique`), and in the model's
     own initializers for `self.<property>` and a bare `<property>` that no parameter or local shadows.
     An expression naming the model (`״בוך()`, `״בוך.self`) and a key path elsewhere keep the Yiddish name.
  6. **A predicate's member access** follows its base through the predicate's root type and the
     relationships; a member whose base is not known is renamed only when every model gives that Yiddish
     name the same ASCII name.
  7. **The report:** every Latin token B→C writes for this rule has a row of class `model-name`, task
     0214, including the names inside an inserted alias or forwarder (the type, the stored name twice,
     `newValue`). These are not words waiting for a translation; the class is reported so that no English
     is hidden. A row's task is 0214, whose kind is `bug`: W09x.10 needs the proposed lock change in
     `evidence/W09/0214-proposed-lock-change/` to accept it.
  8. **The facts file** carries `model⟶yiddish⟶ascii` and `model-property⟶model⟶yiddish⟶ascii⟶type`
     lines, last, so a file that uses a model of another file writes the same names.
  9. **C→B:** an inserted text of several tokens is one source-map entry with an empty Mode B text; C→B
     drops it whole, so Mode B comes back byte for byte.
  10. **Not handled** (left as they are, no forwarder): a `let`, a declaration with several bindings, a
      property without a type annotation, a member inside `#if`; a nested model is looked up by its
      simple name.
  11. **Only SwiftData's macro** triggers the rule: the library's model macro (its entry is of module
      `SwiftData`) or `@Model` written in English. A `Model` macro of another module (the `Kit` stand-in of
      the W07 and W09 fixtures) is left alone: Core Data's names are what the rule is for, and the locked
      W07_6 and W09_6 tests pin such a class's Mode C as it was.

## D-0184 — Reviewed lock change for task 0214: the SwiftData model names; task 0214 merged

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0214, independent of the implementer and of the tests lane; `evidence/W09/0214-review.md` (implementation `APPROVE WITH CHANGES`; patches 2 and 4 `APPROVE`, patches 1 and 3 `APPROVE WITH CHANGES`; the review's diffs are applied as written, `evidence/W09/0214-apply-report.md`)
- **Tasks:** tasks/0214-*.md, tasks/0178-*.md
- **Record:**
  1. **Locked files replaced (six):** `Tests/GikhCoreTests/T0214_1_ModelNamesInModeC.swift`
     (its helper read a type up to the next space and so found nothing on the line shape the
     suite itself pins; the review's stricter filter is in),
     `Tests/GikhCoreTests/T0227_2_MacroNamesInModeC.swift` and
     `Tests/Fixtures/T0227/btoc/all-five.expected` (three tests pinned a model class as it
     was before D-0179; they now expect the forwarder shape, and what task 0227 claims, the
     macro rows, is compared as before), `scripts/examples/fallbacks.py` (the report class
     `model-name`: only under task 0214, and each row must name a model or a forwarded
     property of Mode C, so a missing word cannot hide in it),
     `scripts/examples/known_differences.py` and
     `scripts/examples/known-differences/swiftdata.txt` (a listable kind `FORWARDER`; 14
     entries, each a line that differs from the English build only by its forwarder).
  2. **Added to the lock:** `Tests/GikhCoreTests/T0214_2_ImplementationChoices.swift` and
     `scripts/test-counts/T0214-impl` (the implementer's 14 tests of its choices, D-0183; one
     expectation follows the review's finding F1).
  3. **The review's blocking finding F1, fixed:** a stored property of a model written
     without a type annotation kept its Yiddish name, compiled, and aborted when the store
     was made. It now stops the build with a message at the line of the Yiddish source.
  4. **Proofs without the screen:** the store script passes (in memory and on disk); the
     app's generated models open a SQLite store with ASCII entity and attribute names;
     W09d.7, W09d.10, W09d.11, W09d.12 and W09.14 pass; the other four apps' Mode C is byte
     for byte what it was; mutants of the two corrected patches fail. The whole test run has
     the 63 tests-first tests of task 0183 red and nothing else.
  5. **Owed at the screen:** W09d.8 and W09d.9 (the app launches and its screenshots).
  6. **The reason given in D-0179 item 3 for English names holds only in part** (the review's
     §4): an English and a Yiddish build open each other's store, but a record with an
     enum-typed value does not decode across them, because the stored value is the case's
     name. Put to the user with question L1.
  7. **For the user's review** (D-0183 is marked so): the naming order, which differs between
     the build (the lexicon) and `gikh to-hybrid --project` (the project's names table
     first); the fixed spelling, which reaches the store as column names; that only
     SwiftData's own macro starts the rule; that `model-name` rows are not counted as missing
     words. Follow-ups of the review go to the backlog as one task.

## D-0185 — Reviewed lock change for task 0223: the viewer original edited once, one pin renewed

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0223, independent of the implementer; `evidence/W10/0223-review.md` (`VERDICT: APPROVE` for the edit and for the re-pin; no blocking finding)
- **Tasks:** tasks/0223-*.md, tasks/0233-*.md
- **Record:**
  1. **Locked file replaced (one):** `Tests/Fixtures/W08/apps/viewer/sources.sha256`, three
     lines: the checksums of `PaneViews.swift`, `SourceTextView.swift` and `Harness/main.swift`
     of the viewer's original.
  2. **The edit of the original** (`evidence/W10/0223/original-edit.patch`; cut by D-0180 to
     what a check or an abort needs): the pane minimum width 260 → 120 (task 0233: the
     original aborted at a third pane in a 900 pt window); strings and numbers exchange their
     colours, so keyword and string are 55.4 and 57.5 apart where W10.3 asks 20 (they were
     15.4 and 16.5); the harness case writes the keyword `if` in the lexicon's present
     spelling, and the stale keyword list of the original is the generator's output again.
     The review compared the original with the backup: exactly that patch.
  3. **The Yiddish viewer** is regenerated and differs on the three edited lines only; row 5
     of its steps now adds a pane three times. Its known limits (D-0180) are in `SCREENS.md`.
  4. **Without the screen:** W08.1, W09e.3, W09e.7, W09e.10, W09e.11, W09e.12 pass, and
     every step of W10.3, W10.4, W10.5 that needs no screen. **Owed at the screen:** W09e.2
     (rebuilt), W09e.8, W09e.9, W10.2 to W10.5.

## D-0186 — One force-push of `attempt-003`, approved by the user, to repair the lock's history rule

- **Addresses:** process
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** the user, in session ("yes", to the question whether the branch may be force-pushed once for this); carried out by orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0214-*.md
- **Record:**
  1. **The slip.** The orchestrator pushed two commits of the tests lane of task 0214 that
     changed files under `Tests/` together with a script and a report. The lock's verifier
     refuses that for every commit since its base, so the lock lines of every check failed.
     The push was chained behind the verification in one command and went out before the
     failure was read.
  2. **The repair.** Each of the two commits was split into a commit of `Tests/` alone and a
     commit of the rest; the commits above them were rebased by jj without change. The tree
     at the tip is byte for byte the one that was pushed (an empty diff between `80d0bd38`
     and `a04bbeb4`); `testlock.py verify` passes with 1551 files. The branch moved sideways
     from `80d0bd38` to `a04bbeb4` in one push.
  3. **The rule stays:** no rewriting of pushed history without the user's word for that one
     case. From now on a lane's commits are checked with the full verification before the
     bookmark moves, and a push is never chained behind a check in one command.

## D-0187 — Six large open tasks are out of scope for the first release (the user's ruling)

- **Addresses:** process
- **Kind:** mixed
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** the user, in session ("sure, let's get a release, no idea what those six things even are"), on the orchestrator's (claude-fable-5-2) proposal; the reasons below are the orchestrator's
- **Tasks:** tasks/0131-*.md, tasks/0221-*.md, tasks/0181-*.md, tasks/0198-*.md, tasks/0207-*.md, tasks/0161-*.md, tasks/0219-*.md, tasks/0226-*.md
- **Record:** None of the six stops Gikh from being installed, from converting a program, or
  from building the five example apps. Each stays open, goes into the release's list of known
  issues with the line below, and is taken up after the release.
  1. **0131, a trailing closure given to an `@autoclosure` parameter** of a generic or
     function result: the library's wrapper is chosen by a rule that is wrong for that form.
     Rare; the compiler reports it.
  2. **0221 with 0181, `CGPoint` and `CGFloat`**: a `CGPoint` built from `CGFloat` values goes
     through the `Double` wrapper, and a Foundation-only program sees `CGPoint.x` as `Double`
     while its Mode C sees `CGFloat`. Costs a conversion, or a compile error with a clear
     type message.
  3. **0198, a word that mixes a ligature with a two-letter digraph**: `gikh fmt` does not
     rewrite it and `gikh verify` does not report it. Such a word is then not a known symbol
     and the build says so.
  4. **0207 with 0161, library members that have no Yiddish wrapper yet** (bare calls, base
     names made of lexicon words, `self.init`), and two names English→Yiddish produces that
     Yiddish→compiler does not know (`type(of:)`, `TaskPriority.background`). The fallback
     report lists the first kind; the second is a compile error on a name.
  5. **0219, a static used through a concrete type** reaches the protocol's member; two gaps
     of check W07.8.
  6. **0226, key paths that name a wrapper**: today they are reported (D-0171); deciding
     their root from a first build's index store is an improvement, not a repair.
  7. **The figure (D-0177).** The six carried 18 units of the total. They leave it: the
     adjusted total is 221. Nothing is counted as earned for them.

## D-0188 — Task 0183: the implementation's choices for the English-labelled twin (D-0139)

- **Addresses:** design
- **Kind:** output
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** the implementer of task 0183 (claude-opus-5-5), where the locked suites `T0183_1` to `T0183_5` and D-0139 leave a point open; pinned by the unlocked suite `Tests/GikhCoreTests/T0183_6_ImplementationChoices.swift` (2 tests, awaiting locking)
- **Tasks:** tasks/0183-*.md; supersedes tasks 0137, 0163, 0166 as the report `evidence/W09/0183-impl-report.md` says
- **Record:**
  1. **The text of the twin is the prototype's** (`evidence/W08/0183-prototype.diff`), because the locked
     `T0183_1` pins it exactly: `; ` after the declaration's `}`, the signature on one line, the body
     `{ [try] [await] self.init(…) }`, `gikh_p<index>` for a parameter without a name, `rethrows` forwarded
     with `try`, an own variadic parameter giving the `#error` in the twin's place (not the alternative of
     keeping D-0126's rewriting for such a declaration, which the prototype's report mentioned).
  2. **C→B removes the twin in the branch task 0214 added for inserted texts of several tokens:** an
     inserted entry of kind `fallback` that spans more than its first token and stands after `; ` is
     removed together with that `; ` and nothing after it (so `… {}; init(…) { … } }` gives back
     `… {} }`). The model rule's inserted texts are of kind `text` and keep their own handling.
  3. **The model rule of task 0214 (D-0183) writes nothing for a name that is already its own ASCII
     name.** A model class or stored property written in Latin in Mode B (`@Model final class Item {
     var n: Int }`, as the T0183 programs declare it) got `; typealias Item = Item` and
     `; var n: Int { get { n } set { n = newValue } }`, which the compiler refuses (circular reference,
     invalid redeclaration). Now: no alias when the class's name equals its ASCII name, no rename and no
     forwarder for such a property. Mode B written by A→B is all Yiddish, so the five apps do not
     change (their Mode C, maps and reports are byte-identical before and after).
  4. **`docs/b-to-c.md` §4.7** describes the twin, the two new call forms, the `#error`, the implicit
     `.init`, and D-0139's two documented limits; the three limits of task 0167 are restated: the alias
     extension and the implicit `.init` in another file are right under the twin, the other module's
     declaration is limit (2).

## D-0189 — Task 0183 merged on its review: the twin; eight missing test-count files added

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0183, independent of the implementer and of the tests lanes; `evidence/W09/0183-review.md` (`VERDICT: APPROVE`, no blocking finding; its note N1 on the docs is applied)
- **Tasks:** tasks/0183-*.md, tasks/0163-*.md, tasks/0166-*.md, tasks/0137-*.md
- **Record:**
  1. **The twin** (D-0139; the implementer's choices are D-0188) is merged. The five locked
     suites pass, 73 of 73, the five known issues being D-0139's documented limits. The
     review's own nine programs give the English program's output and come back from C→B
     byte for byte. The Mode C of the five example apps is byte for byte what it was.
  2. **No locked file is replaced.** Added to the lock:
     `Tests/GikhCoreTests/T0183_6_ImplementationChoices.swift`, `scripts/test-counts/T0183-impl`,
     and eight count files that were never written: `scripts/test-counts/T0189` (39), `T0204`
     (13), `T0205` (14), `T0206` (38), `T0210` (31), `T0211` (17), `T0213` (13), `T0222` (9).
     The review confirmed each number from the test listing and that every existing file
     matches; the files now sum to 1507, the number of tests in the tree. With the twin's 63
     tests green, this is what the check W00.7 needs.
  3. **A change to the SwiftData rule of D-0179 item 6** (D-0188 point 3, reviewed): a model
     or stored property whose name is already ASCII gets no alias, rename or forwarder (they
     would redeclare it). The example apps are unaffected.
  4. **Tasks:** 0183, 0163 and 0166 close with this. 0137 (a memberwise `self.init`) is not
     covered and stays open.

## D-0190 — Reviewed lock change: the swiftdata original edited once (a tag row can be selected), three goldens renewed

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-sd-tag, independent of the implementer; `evidence/W09/swiftdata/tag-row/review.md` (`VERDICT: APPROVE` for the edit and for the re-pin; no blocking finding)
- **Tasks:** tasks/0224-*.md
- **Record:**
  1. **Locked files replaced (three):** `Tests/Fixtures/W08/apps/swiftdata/sources.sha256`
     (the checksum of `ContentView.swift`), `Tests/Fixtures/W08/apps/swiftdata/scan.table.txt`
     and `Tests/Fixtures/W08/apps/swiftdata/scan.yaml` (the uses of `tag(_:includeOptional:)`
     go from 5 to 6). Six changed lines, each following from the edit; no row is added or
     removed, `scan.diff` is unchanged, no check becomes weaker.
  2. **The edit of the original** (`evidence/W09/swiftdata/tag-row/original-edit.patch`; one
     line): in the sidebar the tag is applied after the badge. Before it, a click on a tag
     row selected nothing, in the English original and in the Yiddish build alike
     (`evidence/W09/swiftdata/screens-report.md`), so row 4 of the locked check W09d.9 could
     not pass. By D-0180 this is the kind of flaw that is fixed: a locked check needs it.
     The review compared the original with the backup: exactly that line.
  3. **The Yiddish source** is regenerated and differs in that one line.
  4. **Without the screen:** W08.1 (fails without the re-pin, passes with it), W09d.3, W09d.7,
     W09d.10, W09d.11, W09d.12 pass. **Owed at the screen:** W09d.2 (rebuilt), W09d.8, W09d.9;
     W09d.8 leaves the count until it passes again.
  5. **Known limits of the example, not fixed (D-0180):** the delete key does nothing in the
     list, in both builds (rows 11 and 13 show no deletion); the three narrow filters search
     the title only.

## D-0191 — The shortest path to a release: the gate is the acceptance run on the present tree; the rest goes to the backlog (the user's ruling)

- **Addresses:** process
- **Kind:** execution
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** the user ("what's the shortest path to being publish ready? we can punt on anything to the backlog as needed"; "yes" to the path below), recorded by the orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0192-*.md, tasks/0230-*.md, tasks/0225-*.md
- **Record:**
  1. **The gate for the first release** is: the acceptance run of the release phase repeated
     on the present tree (a fresh session installs Gikh by Homebrew and the Swift package and
     builds the five programs from the spec; the run of 2026-12-15 predates the macro
     declarations, the SwiftData names and the twin), the release checks WR.1 to WR.7, the
     whole test run and the lock verification on the final commit, and a known-issues list.
     Only the tool is published (D-0150).
  2. **Moved to the backlog, not gating:** the closing checks and tags of W10, W11 and W12
     (tasks 0225 and 0230, stopped where they stand); the screen checks still open (W09d.9
     and its reruns, the pinch row of W09b.9, the assisted minute of W10.1); every open task
     and the reviews' follow-ups; the two older tasks still owed an independent review. They
     stay open and are listed as known issues; no locked check is loosened or removed, and
     the percent figures keep counting them as not passed.
  3. **Still the user's, before anything is pushed:** the name of the public release
     repository and of the Homebrew tap, the version number (0.1.0 proposed), and the go.
     Question L1 (the ASCII names of SwiftData models) ships as it is.

## D-0192 — The acceptance run on the present tree succeeded; WR.6 fails on a product's name only and is accepted so for the release (tentative)

- **Addresses:** checks
- **Kind:** execution
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), tentative, under D-0191
- **Tasks:** tasks/0192-*.md, tasks/0240-*.md
- **Record:**
  1. **The run** (`evidence/WR/acceptance/`; a fresh session on Opus, given the spec and the
     install text only, on the tree of commit `2c20ec11`): `gikh` 0.1.0 installed by Homebrew
     from the local tap, the package taken by its release URL in five XcodeGen projects, all
     five programs built from `.gikh` sources only; status DONE after about 54 minutes, 12 of
     them at Claude Code's folder-trust prompt, which the launcher does not answer (the user
     allowed answering it for folders we create). The derived facts show no read of this
     repository, of the examples, tests, evidence, tasks or the decision log.
  2. **The clean rebuild** from the collected sources succeeded for all five (`** BUILD
     SUCCEEDED **`). For the viewer the collector wrote `no-product`: the session named the
     product `גיך־קוקער.app` and the collector looks for `viewer.app`. The spec asks only for
     a `.app`. A Yiddish product name is something Gikh is meant to allow.
  3. **Release checks on this evidence:** WR.1, WR.2, WR.3, WR.4, WR.5, WR.7 pass. **WR.6
     fails with two problems, both the product's name.** It is not counted as passed and no
     locked file is changed for it now; the fix is task 0240 (a reviewed lock change and a
     new collection).
  4. **My slip:** I removed the run's Homebrew install (needed by WR.4) before the collection
     was known to be good, so the collection cannot be repeated on this run. From now on:
     collect, check WR.6, then clean up.
  5. **Accepted for the first release** under D-0191: the gate "the acceptance run repeated on
     the present tree" is met by items 1 and 2; the user decides at the go whether WR.6 must
     be green first.

## D-0193 — Reviewed lock change for task 0240: the acceptance collector and WR.6 take an app by the name the session gave it

- **Addresses:** checks
- **Kind:** execution
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), on the review named below
- **Reviewed by:** rev-0240, independent of the implementer; `evidence/WR/0240-review.md` (`VERDICT: APPROVE WITH CHANGES`: the logic as it is, three comment lines corrected; applied exactly)
- **Tasks:** tasks/0240-*.md, tasks/0192-*.md
- **Record:**
  1. **Locked files replaced (three):** `scripts/release/collect-acceptance.sh`,
     `scripts/release/checks/WR.6.sh`, `scripts/release/acceptance.sh`
     (`evidence/WR/0240-proposed-lock-change/product-name.patch` plus the review's three
     comment corrections).
  2. **What changes:** the collector's rebuild takes, for a GUI program, the one `.app` of the
     products directory that holds an executable file, whatever its name (none or several:
     `no-product`); WR.6 accepts `app:<name>.app` only when it equals the product the session
     itself built (`products.tsv`). The rule for the command-line tool and every other test of
     WR.6 are unchanged. The scripts now say: collect and check WR.6 before `--cleanup`,
     because collecting reads the live Homebrew install.
  3. **Can WR.6 pass wrongly now?** The review ran the patched check on twenty variants of the
     evidence: every broken one fails (a missing, empty or incomplete product table; another
     program's product; no product; an empty name; a path in the name; a failed build; an
     altered checksum); the unchanged committed evidence still fails as before. What is given
     up: the product's name need not be the directory's; the product stays tied to the
     program by the scheme, the sources' checksum and the plugin outputs.
  4. **WR.6 is still not passed**: it turns green only with a new acceptance run collected by
     the changed collector (D-0192 item 4).

## D-0194 — The release candidate: WR.1 to WR.7 pass on the second acceptance run; ready for the user's go, nothing published

- **Addresses:** checks
- **Kind:** execution
- **Human review:** true
- **In effect:** yes
- **Date:** 2026-12-16
- **Decided by:** orchestrator (claude-fable-5-2), under D-0191; the user: "we'll do that this weekend, just prep and be ready"
- **Tasks:** tasks/0192-*.md, tasks/0240-*.md
- **Record:**
  1. **The second acceptance run** (`evidence/WR/acceptance/`, replacing the first run's
     collection, which stays in history at commit `c0aceb1f`; a fresh session on Opus on the
     tree of commit `87cac3b0`): DONE after 29 minutes; the clean rebuild of all five
     programs succeeded; four apps carry Yiddish product names of the session's choosing.
     Collected before the cleanup (D-0192 item 4).
  2. **On commit `c1fdb230`: WR.1, WR.2, WR.3, WR.4, WR.5, WR.6, WR.7 pass.** The whole test
     run (W00.7, 1507 tests) passed on `b2b55c16`; what changed since is three release
     scripts, records and evidence. The full lock verification is clean (1561 files).
  3. **Ready:** `docs/known-issues.md` (the release notes), `docs/publish-runbook.md` (every
     step that leaves the machine is marked and has not been run), `LICENSE.md`, the install
     text corrected for SwiftData.
  4. **Not done, by the ruling:** nothing is pushed anywhere but this branch. The user gives
     the repository's and the tap's names, the version (0.1.0 in the tree) and the go.
  5. **Backlog under D-0191**, unchanged: the closing checks and tags of W10 to W12, ten
     waypoint checks not passed (157 of 167), 61 open tasks.
