+++
id = "0058"
title = "Keyword list: decide `accesses` and `initializes`; write down the experimental exclusion"
status = "open"
waypoint = "W05"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T21:10:25Z
updated = 2026-11-28T21:10:25Z
evidence = []
closed_reason = ""
+++

From lock review 7 (`evidence/W00/review-7-d0028-d0029.md`, N5). swift-syntax 604's `Keyword`
enum has `accesses` and `initializes` (init-accessor effects, SE-0400), which `SwiftKeywords.all`
lacks: the same kind of gap as `nonsending`. Another 17 spellings (`then`, `borrow`, `yield`,
`reasync`, …) belong to experimental features and are probably rightly out, but
`docs/mode-b-lexer.md` §7.1 does not say so.

## Acceptance criteria

- `accesses` and `initializes` are added through a reviewed lock change (as D-0029), with
  suggested words, or a decision records why not; §7.1 states the experimental exclusion.
