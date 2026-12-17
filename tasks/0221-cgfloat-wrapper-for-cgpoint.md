+++
id = "0221"
title = "A CGPoint built from CGFloat values goes through the Double wrapper"
status = "open"
waypoint = "W11"
kind = "bug"
priority = 3
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- The generator emits a `CGFloat` wrapper of `CGPoint.init(x:y:)` (and of the like initialisers of `CGSize`, `CGRect`), so the Mode C build reaches the same initialiser as English.
- The three CGFLOAT-DOUBLE entries of `scripts/examples/known-differences/swiftui.txt` are removed (reviewed lock change; task 0185).

## Notes

Finding of task 0184 (`evidence/W09/0184-report.md`, reproduction R3): results are bit-identical, so the lines are listed as a known difference for now.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
