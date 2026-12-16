+++
id = "0052"
title = "NameMap, NameConverter and VariantRewriter still compare with String equality"
status = "done"
waypoint = "W06"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T20:53:08Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W06/implementation-report.md", "evidence/W06/check.log"]
closed_reason = "W06 B to A formats first, so every name-map lookup compares exact scalars of fmt-spelled text (second branch of the criterion)"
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

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: either the maps compare scalars, or every caller is shown to normalize first. The second branch holds: `Sources/GikhCore/BToAConverter.swift:13-18` runs `ModeBFormatter.format` before any lookup; `evidence/W06/implementation-report.md` §8 (decision 30) and line 138 (a presentation-form אַ round trip gives identical English); `evidence/W06/check.log:66` `PASS W06.2`, `:68` `PASS W06.4`. The task's note asked for a dedicated test of a presentation-form name; the report states there is none (§8), the criterion itself does not require one.
