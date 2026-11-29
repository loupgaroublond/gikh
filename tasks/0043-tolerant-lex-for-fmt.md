+++
id = "0043"
title = "A tolerant lexing entry point for gikh fmt"
status = "done"
waypoint = "W05"
kind = "feature"
priority = 1
owner = ""
depends_on = []
created = 2026-11-28T06:35:07Z
updated = 2026-11-29T02:20:30Z
evidence = ["evidence/W05/implementation-report.md"]
closed_reason = "Done by W05 (D-0035, D-0043): gikh fmt names the position of a marker inside a token; a repairing lexer lets verify report every such marker; locked tests in the W05 suites"
+++

From the W03 review (`evidence/W03/review.md`, notes); see D-0025.

`lex` throws on a stray bidi marker inside a token, which is exactly what `gikh fmt` must be able
to read and repair (or report precisely).

## Acceptance criteria

- `fmt` can process a file with a misplaced marker and either repair it or name its position,
  as W05.4 requires.

Designed in D-0035: `fmt` names the position; a repairing lexer serves `verify`. Closes with the W05
implementation.
