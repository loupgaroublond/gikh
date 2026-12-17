+++
id = "0178"
title = "A program with two @Model classes and an own initializer on ModelContainer crashes in Mode C (NSUnknownKeyException on a Yiddish class name)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T17:12:00Z
updated = 2026-12-02T17:12:00Z
evidence = ["evidence/W08/0172-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Probe r4 (`evidence/W08/0172-probes/r4`, report §7 and §11.5): the English runs; Mode C crashes at run time at the head. Loud, not understood.

- Reduce it; name the cause; tests first; fixed, or a documented limit with the reasoning. A condition of `w09-done` at least as far as the cause is known.

2026-12-16: diagnosed (`evidence/W09/0178/diagnosis.md`, D-0179). Core Data refuses entity and attribute names that are not ASCII; the example app itself aborts at launch (W09d.8). Not a stale store. The fix is task 0214 (ASCII names in Mode C for a `@Model` class and its stored properties, with a Yiddish alias); this task closes with it.

2026-12-16: the fix is merged (D-0184); the model layer opens a store headless. Closes when W09d.8 passes at the screen.

2026-12-16: done. W09d.8 passes at the screen: the Yiddish swiftdata app launches and stays up.
