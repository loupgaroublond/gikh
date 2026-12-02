+++
id = "0173"
title = "W09e.1: the viewer's CHECKLIST.md cites lines that do not hold the name (CFBundleDocumentTypes)"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T12:33:00Z
updated = 2026-12-02T12:33:00Z
evidence = ["evidence/W09/0151-merged-checks.log"]
closed_reason = ""
+++

## Acceptance criteria

W09e.1 fails with 2 problems (`evidence/W09/0151-merged-checks.log`; first: `CFBundleDocumentTypes` is on none of the row's cited lines, `SourceDocument.gikh:7`, `project.yml:49,55`); task 0152 moved the document types into `Support/Info.plist`.

- The checklist rows cite where the names are; W09e.1 passes.
