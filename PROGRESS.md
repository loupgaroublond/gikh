# Gikh — progress map

Working branch: **`attempt-003`** (off `main` at `18fae58`). Orchestrator: claude-fable-5-2.
Last updated: 2026-11-28T02:30Z.

What to build: [`gikh-design_5.md`](gikh-design_5.md). How: [`gikh-handover.md`](gikh-handover.md).
Decisions: [`DECISIONS.md`](DECISIONS.md). Tasks: [`tasks/`](tasks/). Evidence: [`evidence/`](evidence/).
Run every check: `scripts/check.sh`.

## Waypoint ladder

| Waypoint | Goal | Status |
|---|---|---|
| **W00** Scaffolding | Infrastructure every later waypoint relies on | in progress ◀ WE ARE HERE |
| **W01** Toolchain risk spike | Prove every build path and naming assumption | not started |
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

## Current waypoint: W00 — Scaffolding

| Check | What it proves | Result |
|---|---|---|
| W00.1 | `swift build` (with tests), warnings as errors | pending |
| W00.2 | `check.sh` prints PASS/FAIL per check, fails on any FAIL | pending |
| W00.3 | Locked test files match `Tests/tests.lock` | pending |
| W00.4 | Task files are valid | pending |
| W00.5 | This ladder and the decision-log template exist | pending |
| W00.6 | Branch pushed, `w00-done` tagged | pending |

Tasks: 6 total — 0 done, 6 in progress, 0 open.

## How far there is to go

No pace data yet: W00 is the first waypoint. 16 waypoints remain after it. An estimate with a
confidence level will appear here once W01 and W02 give a real pace.

## Running right now

- orchestrator: W00 scaffolding (tasks 0001–0006). No subagents running.

## Recent decisions

- [D-0001](DECISIONS.md) working branch `attempt-003`, checked out in a worktree
- [D-0002](DECISIONS.md) `check.sh` layout; Python 3.11+ for repository scripts
- [D-0003](DECISIONS.md) test lock mechanism
- [D-0004](DECISIONS.md) task template validated for shape only
- [D-0005](DECISIONS.md) how waypoint tags are checked
- [D-0006](DECISIONS.md) W00.1 also builds test targets

## Waiting for the user

Nothing blocks the work. For information:

- Local `main` is one commit (`18fae58`, the v5 design docs) ahead of `origin/main`. Pushing
  `attempt-003` publishes that commit on the `attempt-003` branch only; `main` is not pushed.
