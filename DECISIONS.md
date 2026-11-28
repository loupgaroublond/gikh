# Decision log

Every decision an agent makes that [`gikh-design_5.md`](gikh-design_5.md) and
[`gikh-handover.md`](gikh-handover.md) don't settle is recorded here. The user reviews this log.
Newest entries are at the bottom. IDs are never reused.

## Entry template

```markdown
## D-NNNN — Short title

- **Date:** YYYY-MM-DD
- **Decided by:** agent label (model)
- **Tasks:** tasks/NNNN-slug.md
- **Decision:** what was decided.
- **Alternatives:** what else was considered.
- **Why:** the reasoning.
```

---

## D-0001 — Working branch `attempt-003`, checked out in a worktree

- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0001-package-skeleton.md
- **Decision:** The working branch is `attempt-003`, off `main` at `18fae58`. The orchestrator's own
  checkout of it lives at `.claude/worktrees/attempt-003` (gitignored), not in the user's main
  checkout. Subagent worktrees go under `.worktrees/` as the handover says.
- **Alternatives:** Switch the user's main checkout to `attempt-003`.
- **Why:** The orchestrator runs as a background session and must not disturb the user's working
  copy, which stays on `main`.

## D-0002 — `check.sh` layout and Python for repository scripts

- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0002-check-script.md
- **Decision:** `scripts/check.sh` is a runner; each waypoint's checks are shell functions in
  `scripts/checks/<waypoint>.sh`, registered with `register <ID> "<name>" <function>`. A waypoint's
  check file is added when work on that waypoint starts, so the runner always runs every waypoint
  reached so far. Full output of each check goes to `.build/check-logs/<ID>.log`. Repository
  scripts that need real parsing (TOML, checksums, git history) are Python 3.11+ using only the
  standard library (`tomllib`).
- **Alternatives:** One monolithic `check.sh`; writing the validators in Swift inside the package.
- **Why:** Per-waypoint files keep parallel work from colliding in one file. Swift validators
  would make the checks depend on the package building, so a broken build would hide every other
  result.

## D-0003 — Test lock mechanism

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

- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0004-task-validator.md
- **Decision:** The task template lives at `tasks/TEMPLATE.md`. The validator checks that its
  frontmatter has every field with valid values, but it is not counted as a task.
- **Alternatives:** Keep the template outside `tasks/`.
- **Why:** The handover asks for "`tasks/` with a template"; a template counted as an `open` task
  would make W12.2 impossible.

## D-0005 — How W00.6 (and later waypoint tags) are checked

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

- **Date:** 2026-11-28
- **Decided by:** orchestrator (claude-fable-5-2)
- **Tasks:** tasks/0001-package-skeleton.md
- **Decision:** W00.1 runs `swift build --build-tests -Xswiftc -warnings-as-errors`.
- **Alternatives:** Build only the products, as the criterion literally says.
- **Why:** The design doc requires zero warnings in tests too; this is strictly stronger.
