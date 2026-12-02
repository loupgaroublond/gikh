+++
id = "0167"
title = "B→C: an own initializer on a library type declared through a typealias, or in another module, is still a silent change of meaning"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0163"]
created = 2026-12-02T07:49:00Z
updated = 2026-12-02T07:49:00Z
evidence = ["evidence/W08/0163-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

What D-0126 leaves open (the report's cases n6 and the other-module note):
`typealias Setup = ModelConfiguration; extension Setup { init(isStoredInMemoryOnly:) }` with a
call through the type's name reaches the own initializer in English and the framework's in
Mode C; the same is expected, not probed, for an initializer another module of the target's
dependencies declares on the library type.

- Probe the other-module case (two modules built).
- Tests first: each case is covered (Mode C reaches what the English reaches) or the
  conversion refuses it loudly. A condition of `w09-done`.
