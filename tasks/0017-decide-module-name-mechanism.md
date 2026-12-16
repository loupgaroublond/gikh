+++
id = "0017"
title = "Decide how Yiddish module names with ״ and ־ reach the compiler"
status = "done"
waypoint = "W04"
kind = "decision"
priority = 0
owner = ""
depends_on = []
created = 2026-11-28T03:50:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W04/check.log"]
closed_reason = "D-0022: B to C writes the mangled module name; W04.4 and W04.4b pass"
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

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: (1) a DECISIONS.md entry settles the mechanism: D-0022 (B→C writes the mangled name, no alias flags). (2) The W04 Mode B hello imports a Yiddish-named module in all three build paths: `evidence/W04/check.log` line 50 `PASS W04.4` (swift build and gikh compile) and line 51 `PASS W04.4b` (xcodebuild, .app launches); W01.1 (line 11) passes for the SwiftPM target.
