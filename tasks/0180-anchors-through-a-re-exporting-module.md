+++
id = "0180"
title = "A target that reaches tag or task through its own re-exporting module gets no anchors and fails at link"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T17:12:00Z
updated = 2026-12-02T17:12:00Z
evidence = ["evidence/W09/review-28-0146-0151-0163.md"]
closed_reason = ""
+++

## Acceptance criteria

Review 28 F7. No silent case found; the link error is obscure.

- Either the anchors are found through the re-export, or the build stops earlier with a message that names the cause; a test pins it.
