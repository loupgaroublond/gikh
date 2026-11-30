+++
id = "0091"
title = "W06 review: small points (index store missing, empty project dictionary, platform names, hex literals)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = "impl-0091 (opus)"
depends_on = []
created = 2026-11-29T17:54:13Z
updated = 2026-11-29T18:28:58Z
evidence = ["evidence/W06/0091-tests-report.md", "evidence/W06/0091-implementation-report.md", "evidence/W06/0091-review.md", "evidence/W06/0091-build-and-tests-045b1bb.log"]
closed_reason = "Fixed per D-0070 items 1 to 4 at 045b1bb; the orchestrator's run and the independent review (evidence/W06/0091-review.md: accept with follow-ups, task 0118) agree."
+++

From the W06 review (F5, N1, N2, N4).

## Acceptance criteria

- F5: `to-english --index-store <path>` with no usable store or no `libIndexStore.dylib` warns once and goes
  on without the index (docs/a-to-b.md §6.4), instead of exiting 1.
- N4: a project dictionary that is only `format: 1` and an empty `names:` loads, or the writer never
  produces one; one line in docs/a-to-b.md §5.3.
- N2: platform names in `#available(…)` are not translated word by word (as for `@available`).
- N1: decide whether hexadecimal literals count as English in the W09 scan of Mode B (`0x00A1` has Latin
  letters); record it in DECISIONS.md.
- From the 0089 implementation report (§7 note 1): B→A's warnings give positions in the text after its own
  `fmt`, its keyword-variant lines positions in the input; for an unformatted input they differ. Map the
  warnings back to the input, with a test.
