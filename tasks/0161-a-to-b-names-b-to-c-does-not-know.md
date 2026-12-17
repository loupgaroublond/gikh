+++
id = "0161"
title = "A→B gives Yiddish names that B→C does not know: type(of:) and TaskPriority.background"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T07:05:00Z
updated = 2026-12-02T07:05:00Z
evidence = ["evidence/W09/0146-0155-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Met by the tests author of tasks 0146 and 0155 while writing fixtures: `gikh to-yiddish` writes
`type(of:)` as `טיפּ(פֿונעם:)` and `TaskPriority.background` as `.הינטערגרונט`, and the Mode C of
that source does not compile (`cannot find 'טיפּ' in scope`; `type 'TaskPriority' has no member
'הינטערגרונט'`). The round trip is a silent trap: A→B succeeds and says no name stays English.

- Say for each why A→B translates what the library does not wrap (`type(of:)` is a builtin with
  special type-checking that cannot be wrapped; `background` may be a word of another namespace
  applied to a member the selection does not hold), and whether more names are in the same
  position (a sweep: every name A→B can produce against what B→C can resolve).
- Tests first; either the library wraps it, or A→B leaves it English and reports it as a
  fallback. No example app uses either today.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
