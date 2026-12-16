+++
id = "0205"
title = "Tests for what 8 surviving mutants of the 0193/0194/0197 fixes show is untested; stale comments"
status = "done"
waypoint = "W09"
kind = "test"
priority = 1
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/W09/0213-review.md"]
closed_reason = "merged and locked, D-0165"
+++

## Acceptance criteria

- Tests for: the cross-file half of 0193 (an extension member in another file, D-0157 item 8), D-0157 item 4, the order and sorting of the `tuple-label` and `extension-property` fact lines, the key-path rule standing back for a tuple label. The review's mutation run is repeated; survivors are killed or shown equivalent.
- The doc comments on `NameUse` and `keywordSpelling` in `ModeBParser.swift` and decision-record item 2 of `docs/mode-b-lexer.md` say that a reserved word in a compound name is a name.

## Notes

From the review `evidence/W09/0193-review.md`; D-0157.
