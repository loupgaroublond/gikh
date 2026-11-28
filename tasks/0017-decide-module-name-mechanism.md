+++
id = "0017"
title = "Decide how Yiddish module names with ״ and ־ reach the compiler"
status = "open"
waypoint = "W04"
kind = "decision"
priority = 0
owner = ""
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-11-28T03:50:00Z
evidence = []
closed_reason = ""
+++

SwiftPM mangles ״ and ־ in module names to `_` (D-0014). Choose between alias flags, rewriting
the import in B→C, or module names without ״ and ־. The user has been asked; if there is no answer
by the time W04 needs it, the orchestrator decides and records it.

## Acceptance criteria

- A `DECISIONS.md` entry settles the mechanism, and the W04 Mode B hello imports a Yiddish-named
  module through it in all three build paths.

## Decided

The user ruled on 2026-11-28 (D-0022): B→C writes the mangled module name (`import _יסוד`); no
alias flags. This task stays open until W04 proves it in all three build paths.
