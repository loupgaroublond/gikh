+++
id = "0104"
title = "gikh compile does not link ביבליאָטעק, though the design says it always does"
status = "done"
waypoint = "W09"
kind = "feature"
priority = 1
owner = ""
depends_on = []
created = 2026-11-29T21:33:42Z
updated = 2026-11-30T17:00:00Z
evidence = ["evidence/W04/0104-implementation-report.md", "evidence/W04/0104-review.md"]
closed_reason = "Implemented (D-0078), verified by the orchestrator, independently reviewed: accept with follow-ups (task 0120)"
+++

From the W07 implementation report (§6 item 7, §9). `docs/bibliotek-generator.md` §16.1 item 3 says
`gikh compile` always links ביבליאָטעק and adds the implicit import; W04's `gikh compile` knows nothing of
the library, and adding the import would break the hello programs of checks W01.5 and W04.7, which are
built without it. Also from §9: B→C does not yet apply the `override`, `enum-case-pattern` and `variadic`
fallback contexts the manifest records (fallback tasks 0093 to 0095).

## Acceptance criteria

- A recorded decision on how `gikh compile` finds the built library (an option, a search next to the
  tool, or only through a package), then tests first, then the implementation.
- A one-file Yiddish program that uses a wrapped framework name compiles and runs through `gikh compile`.
