+++
id = "0052"
title = "NameMap, NameConverter and VariantRewriter still compare with String equality"
status = "open"
waypoint = "W06"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T20:53:08Z
updated = 2026-11-29T01:58:36Z
evidence = []
closed_reason = ""
+++

From the follow-up implementation (`evidence/W02/followups-implementation-report.md`, choice 3).
Task 0029 made the three lexicon lookups scalar-exact. The name maps and the variant rewriter
still use `String` equality (canonical equivalence), documented as such, with callers expected to
normalize first.

## Acceptance criteria

- Either these compare scalars too, with locked tests, or every caller in B→C and A↔B is shown to
  normalize first. Decide when W06 uses them.

The W06 design (D-0041, report decision 30) argues that A↔B normalizes before every lookup, so the name
maps never see unnormalized text from it. Closes with a W06 test that B→A of a presentation-form name
gives the same English.
