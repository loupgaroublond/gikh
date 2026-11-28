# Gikh — progress map

Working branch: **`attempt-003`** (a jj bookmark, off `main` at `18fae58`; this is a colocated jj
repository and work is jj-native, see D-0007). Orchestrator: claude-fable-5-2.
Last updated: 2026-11-28T03:25Z.

What to build: [`gikh-design_5.md`](gikh-design_5.md). How: [`gikh-handover.md`](gikh-handover.md).
Decisions: [`DECISIONS.md`](DECISIONS.md). Tasks: [`tasks/`](tasks/). Evidence: [`evidence/`](evidence/).
Run every check: `scripts/check.sh`.

## Waypoint ladder

| Waypoint | Goal | Status |
|---|---|---|
| **W00** Scaffolding | Infrastructure every later waypoint relies on | **done** — tag `w00-done` (`6fdb74b`), pushed |
| **W01** Toolchain risk spike | Prove every build path and naming assumption | starting ◀ WE ARE HERE |
| **W02** Orthography and lexicon core | Orthography and lexicon rules, implemented and proven | not started |
| **W03** Mode B lexer and parsing | Mode B text → parse tree with every name's role known | not started |
| **W04** B→C, build plugin, `gikh compile` | Real Mode B compiles; errors point back at it | not started |
| **W05** `gikh fmt`, bidi annotator, `gikh verify` | One official form; byte-exact round trips | not started |
| **W06** A↔B | Import English Swift; render Yiddish for English readers | not started |
| **W07** ביבליאטעק generator and modules | The framework layer, generated, renames only | not started |
| **W08** Tooling | The rest of the command-line tools | not started |
| **W09a** Example: CLI tool | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09b** Example: SwiftUI app | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09c** Example: Charts app | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09d** Example: SwiftData app | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09e** Example: Gikh code viewer | 100% Yiddish, transpiler-produced, built and running | not started |
| **W10** Code viewer features | Everything the design doc asks of the viewer, with evidence | not started |
| **W11** First fallback-reduction pass | Fewer English names in Mode C | not started |
| **W12** Final audit | Everything verified from scratch; report for the user | not started |

## Last waypoint reached: W00 — Scaffolding

`scripts/check.sh` passes in full: 10 lines, 0 failures (`evidence/W00/check-full-pass.log`).
Tag `w00-done` and branch `attempt-003` are on the remote at `6fdb74b`
(`evidence/W00/ls-remote-after-tag.txt`). Tasks: 7 done, 0 open.

| Check | What it proves | Result |
|---|---|---|
| LOCK | Every file under `Tests/` and `scripts/` matches `Tests/tests.lock` | PASS |
| LOCK-PINNED | The same, judged by the newest waypoint tag's copy of the verifier | PASS |
| W00.1 | `swift build` (with tests), warnings as errors | PASS |
| W00.2 | `check.sh` prints PASS/FAIL per check, fails on any FAIL | PASS |
| W00.3 | Lock verifier rejects edited, unlocked, missing, symlinked files | PASS |
| W00.4 | Task files are valid | PASS |
| W00.5 | This ladder and the decision-log template exist | PASS |
| W00.6 | Branch pushed, `w00-done` tagged | PASS |
| W00.7 | `swift test` runs exactly the expected tests (added by D-0010) | PASS |
| LOCK-AFTER | The lock still holds after every check ran | PASS |

**What happened in W00.** The scaffolding was built in one pass. An independent reviewer then
attacked the test lock and the check runner over six rounds (`evidence/W00/review*.md`),
refusing sign-off twice. Each round's holes were fixed (D-0010, D-0011, D-0012): `scripts/` is
locked like the tests, each check is a standalone script, the runner verifies the lock itself
(before, after, and with the last tag's verifier), and a check that changes the working tree
fails. The lock-change process (decision entry → reviewer sign-off → `Lock-Change:` trailer) was
used for real twice. Risks that remain are listed in D-0011 and D-0012 for you to judge.

## Current waypoint: W01 — Toolchain risk spike

In progress. The fixture contract is `Spikes/README.md`. One agent writes the checks from the
contract while another builds the fixtures (D-0013); neither grades its own work.

| Check | What it proves | Result |
|---|---|---|
| W01.1 _(stop)_ | Target and module names with Hebrew letters, leading ״, internal ־ build and import | not started |
| W01.2 _(stop)_ | A Yiddish-named module re-exports Foundation | not started |
| W01.3 _(stop)_ | Type `״דאטן` and local `דאטן` coexist in one scope | not started |
| W01.4 _(stop)_ | A `.gikh`-only package builds through the plugin; no generated files outside `.build/` | not started |
| W01.5 | `gikh compile hello.gikh` produces a working executable | not started |
| W01.6 _(stop)_ | xcodegen SwiftUI app from one `.gikh` builds, launches, screenshot | not started |
| W01.7 _(stop)_ | A deliberate error is reported at `<file>.gikh:N` by `swift build` and `xcodebuild` | not started |
| W01.8 _(stop)_ | Xcode app with Yiddish product and target names builds and launches | not started |

Tasks: 7 — 5 in progress, 2 open.

## How far there is to go

W00 took one session, most of it hardening the lock under review. That says little about later
waypoints, which are much larger. **No estimate yet; confidence: none.** A first real estimate
follows W01 and W02. 16 waypoints remain.

## Running right now

- spike-w01 (opus): building the W01 fixtures, the build plugin and the `gikh` stubs (tasks 0010–0013).
- checks-w01 (sonnet): writing checks W01.1–W01.8 and `scripts/launch-app.sh` from the contract (task 0009).
- orchestrator: waiting to run the checks against the fixtures, then loop on failures.

## Recent decisions

- [D-0007](DECISIONS.md) jj-native workflow in the main checkout (the user's instruction)
- [D-0008](DECISIONS.md) Swift Testing for tests
- [D-0009](DECISIONS.md) task validator rules beyond the handover's minimum
- [D-0010](DECISIONS.md) lock and check runner hardened after the first W00 review
- [D-0011](DECISIONS.md) checks become standalone scripts; second-review fixes
- [D-0012](DECISIONS.md) runner guards against checks that tamper; pins the verifier
- [D-0013](DECISIONS.md) W01 agents share the main checkout on disjoint paths
- Earlier: D-0002 `check.sh` layout, D-0003 test lock, D-0004 task template, D-0005 waypoint
  tags, D-0006 W00.1 builds tests. D-0001 (git worktree) is superseded by D-0007.

## Waiting for the user

Nothing blocks the work. For information:

- Local `main` is one commit (`18fae58`, the v5 design docs) ahead of `origin/main`. Pushing
  `attempt-003` publishes that commit on the `attempt-003` branch only; `main` is not pushed.
- Your uncommitted `.explainer/index.html` is in its own jj change `xsylytow` on top of `main`.
- **Open question (D-0007):** how parallel coding subagents should be isolated in this jj
  repository (jj workspaces are the likely answer). Until it is settled, coding subagents run one
  at a time in the main checkout.
- **Accepted risks in the lock (D-0011, D-0012)** are listed there for your review.
