+++
id = "0191"
title = "Backlog: flip the slashes of regex literals too, so Mode B mirrors Swift exactly (B1, option 4)"
status = "open"
waypoint = "W11"
kind = "feature"
priority = 5
owner = ""
depends_on = []
created = 2026-12-14T00:00:00Z
updated = 2026-12-14T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

The user on 2026-12-14 (D-0147 item 1): the extended form `#/…/#` stays the rule now; this is for later.

- A design for swapping `/` and `\` in regex literals as everywhere else in code (`/\d+/` in Swift is `\/d+\` in Mode B), including how Mode B tells a regex from a division, which Swift decides by what stands before the slash.
- A cross-check in B→C: Swift's parser reads the output and must find regex literals exactly where Gikh's lexer did; a mismatch is an error, never a silently different program.
- Byte-exact round trips of bare regex literals in both directions; the bidi annotator and the documents follow.

## Notes

Backlog; not a condition of any waypoint. Two regex literals exist in the five apps today, both in the extended form.
