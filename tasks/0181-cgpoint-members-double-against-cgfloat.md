+++
id = "0181"
title = "A Foundation-only English program sees CGPoint.x as Double, its Mode C as CGFloat"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T17:12:00Z
updated = 2026-12-02T17:12:00Z
evidence = ["evidence/W09/review-28-0146-0151-0163.md"]
closed_reason = ""
+++

## Acceptance criteria

Review 28 F9 (older, D-0074): overload choice can differ silently.

- Probes that show when the meaning differs; tests first; fixed, refused, or a documented limit recorded as a decision. A condition of `w09-done`.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
