# Gikh (גיך) — Yiddish Swift Transpiler

Gikh is a bidirectional transpiler for writing, reading and distributing Swift code in Yiddish. The name גיך means "quick", a direct parallel to Swift.

## Read these first

- **[`gikh-design_5.md`](gikh-design_5.md)**: what Gikh is. It covers the modes, orthography, bidi marking, the lexicon, the dictionaries, the transpiler, ביבליאטעק, tooling, the example apps and the toolchain. It ends with a decision record.
- **[`gikh-handover.md`](gikh-handover.md)**: how it gets built. It covers the orchestrator's role, branches and worktrees, task files, the progress map, the decision log, the waypoints and their exit checks, test locking, translations, when to stop, and what went wrong in earlier attempts.

## Current state

Design complete; implementation not started. `main` holds only the documents. Earlier abandoned attempts are on branches `attempt-001` and `attempt-002`; read them for reference only. The superseded v4.1 design doc is in git history (commit `b9622a0`).

## Rules that are never negotiable

- **Only the user puts words into the canonical lexicon.** Agents may add suggestions and candidates; translation work never blocks implementation.
- **Mode B (`.gikh` files) is 100% Yiddish.** English that appears in Mode B after transpiling means symbols are missing.
- **"Done" requires evidence:** passing scripted checks, built `.app`s, screenshots. A claim is not evidence.
- **Locked tests are not modified to make code pass.**
- **Decisions the design doc doesn't settle are recorded in `DECISIONS.md`** with their reasoning, never made silently.
