+++
id = "0172"
title = "W09b.11, W09b.12, W09c.11: the first comparison of swiftui and charts (11 and 23 lines; 2 witnesses)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T12:33:00Z
updated = 2026-12-16T11:25:00Z
evidence = ["evidence/W09/0184-report.md", "evidence/W09/0184-review.md"]
closed_reason = "D-0168: the lists are merged and locked; the one unlisted charts line is task 0169; the lists are brought to empty by task 0185"
+++

## Acceptance criteria

First run after tasks 0146 and 0151 (`evidence/W09/0151-merged-checks.log`): W09b.11 11 lines (first: `ShapeStyle.bar` against `Material.bar`, the class of task 0157), W09c.11 23 lines (first: the key path `#MonthlyAverage.month` against `#MonthlyAverage.חודש`, an OWN member whose name differs only by translation: an artefact the helper should map), W09b.12 2 requirements (first: the conformance `SectionCard<Content>: View` exists only in Mode A).

- Classify every line as the diagnosis of task 0147 did, after tasks 0156 to 0158 are merged; proposed helper rules go through a lock-change review with the fixtures of task 0162.
- W09b.12 explained: a missing conformance in Mode C would be a real bug.
