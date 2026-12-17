+++
id = "0198"
title = "A word that mixes a ligature with a two-letter digraph is neither rewritten by fmt nor reported by verify"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- 41 lexicon words have two digraphs; written with one as a ligature and one in two letters they are an ordinary name today. Four are keywords (`inout`, `rethrows`, `default`, `discard`), which silently become names.
- `fmt` rewrites every such form to the official one and `verify` reports it, without a variant per combination in the lexicon (only the user adds words). Held tests first.

## Notes

From the review of the spelling pass, `evidence/W09/0186-review.md`.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
