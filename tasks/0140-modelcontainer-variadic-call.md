+++
id = "0140"
title = "swiftdata: ModelContainer(for:configurations:) has no exact match (the variadic overload beside the completed array overload)"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0110"]
created = 2026-12-01T09:30:00Z
updated = 2026-12-01T09:30:00Z
evidence = ["evidence/W07/0110-0125-implementation-report.md"]
closed_reason = ""
+++

## Acceptance criteria

swiftdata, `LibraryStore.gikh:37:24`: `no exact matches in call to initializer`. Before task 0110 the Yiddish call silently took the array overload; with the family completed (D-0084) the array overload is wrapped beside the variadic one, which cannot be wrapped, and the call no longer resolves (`evidence/W07/0110-0125-implementation-report.md` §11).

- Find which rule should carry the variadic call: the `variadic` fallback context of B→C (tasks 0093 to 0095, D-0071) applied to this initializer, or a generator rule; record the decision.
- Tests first. After the fix the swiftdata app's per-file type check has 0 errors and the call resolves to the declaration its English twin resolves to.
