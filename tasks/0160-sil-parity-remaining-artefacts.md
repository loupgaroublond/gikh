+++
id = "0160"
title = "W09x.11: the remaining artefact rules (P5) and the last three cli lines (P6)"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T07:05:00Z
updated = 2026-12-02T07:05:00Z
evidence = ["evidence/W09/0147-0153-diagnosis-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Diagnosis report §5 and §8 items 6 and 7: P5 (Optional/bridging/line-attribution noise, 20 lines) is described, not written; after it and tasks 0156 to 0158 swiftdata and viewer are clean and cli has 3 lines left (WITNESS-DISPATCH, `iso8601`), for which P6 proposes a known-differences file.

- P5 as its own tests-first lock change (self-tests that a real difference on such a line is still reported).
- Decide P6: a known-differences file, or more wrappers; W09a.11, W09d.11, W09e.11 pass.
