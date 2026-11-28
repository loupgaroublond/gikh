+++
id = "0043"
title = "A tolerant lexing entry point for gikh fmt"
status = "open"
waypoint = "W05"
kind = "feature"
priority = 1
owner = ""
depends_on = []
created = 2026-11-28T06:35:07Z
updated = 2026-11-28T06:35:07Z
evidence = []
closed_reason = ""
+++

From the W03 review (`evidence/W03/review.md`, notes); see D-0025.

`lex` throws on a stray bidi marker inside a token, which is exactly what `gikh fmt` must be able
to read and repair (or report precisely).

## Acceptance criteria

- `fmt` can process a file with a misplaced marker and either repair it or name its position,
  as W05.4 requires.
