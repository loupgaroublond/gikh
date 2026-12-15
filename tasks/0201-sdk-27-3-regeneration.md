+++
id = "0201"
title = "Regenerate everything that is generated from the SDK against macOS SDK 27.3"
status = "review"
waypoint = "W09"
kind = "chore"
priority = 1
owner = "sdk273"
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T11:22:55Z
evidence = ["evidence/W09/0201-sdk-report.md"]
closed_reason = ""
+++

## Acceptance criteria

D-0154. The full check run of 2026-12-15 is `evidence/W09/2026-12-15-full-check-run.txt`.

- Each of W07.1, W07.9, W08.1, W08.4, W09a.10 to W09e.10 is traced to its cause; what is not the SDK is reported as its own defect.
- The wrapper library, the manifest, the compiled tables and the goldens are regenerated against 27.3; locked files change only as a proposed lock change with every file and reason listed.
- A report of what the 27.3 interfaces changed (added, removed, re-marked declarations) and what that changes in the five apps' Mode C.
- Those checks pass again; `swift test` has only its red-by-design tests red.

## Notes

Report: `evidence/W09/0201-sdk-report.md`. The W08.1 goldens are a proposed lock change, not re-locked. Two defects found and not fixed (the report, "Defects found"): they need tasks.
