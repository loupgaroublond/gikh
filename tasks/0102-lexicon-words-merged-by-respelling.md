+++
id = "0102"
title = "A --lexicon whose words the spelling table respells onto another entry merges two names silently"
status = "done"
waypoint = "W08"
kind = "bug"
priority = 1
owner = "tests-w06 (sonnet), then an implementer"
depends_on = []
created = 2026-11-29T18:44:03Z
updated = 2026-11-29T21:50:58Z
evidence = ["evidence/W06/review-2.md", "evidence/W06/0101-tests-report.md", "evidence/W06/0101-implementation-report.md", "evidence/W07/check-non-gui-afad4a2.log"]
closed_reason = "Fixed at afad4a2, tests first (D-0054): five locked tests and check W06.8. The real lexicon has no such merge."
+++

From the second W06 review (R2; older than the 0089 fix). With a project lexicon in which one entry's word
is respelled by the compiled table onto another entry's word, two English names become the same Yiddish
name (`initCount` and `createCount` both `שאַפֿן־צאָל`), `to-english` gives one of them twice without a
warning, and `verify` passes.

## Acceptance criteria

- Tests first. Tentative rule (to be recorded in DECISIONS.md when the work starts): a `--lexicon` is
  checked after respelling exactly as the real lexicon is checked at load, and the command refuses it,
  naming both entries, when two entries end with the same written word.
