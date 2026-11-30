+++
id = "0113"
title = "Base-name tests do not pin full case folding"
status = "closed"
waypoint = "W09"
kind = "test-gap"
priority = 2
owner = ""
depends_on = ["0016"]
created = 2026-11-30T05:45:00Z
updated = 2026-11-30T05:45:00Z
evidence = ["evidence/W04/0016-review.md"]
closed_reason = "Tests locked at 2d261f5: 32 pairs, each against a fixed answer and against the volume probed at test time; a lowercased() prototype fails 10 pairs (evidence/W04/0113-tests-report.md). The optional plugin constant is left."
+++

The reviewer of task 0016 found that an implementation comparing with `lowercased()` would pass
the 11 locked tests, yet let `ß.gikh` and `ss.gikh` overwrite each other's generated file. The
merged implementation is right: the reviewer compared 23 hard pairs against APFS directly and it
agreed on every one.

## Acceptance criteria

- New tests (new files, not a lock change) pin the pairs of the review: `ß`/`ss`, `ﬁ`/`fi`,
  `Σ`/`ς`, Turkish `İ`/`ı` and the others listed there, each asserted to match what the file
  system does.
- Optional, from the same review: the plugin uses `GikhBaseNames.reservedStem` instead of its own
  constant.
