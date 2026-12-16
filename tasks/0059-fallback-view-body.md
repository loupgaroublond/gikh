+++
id = "0059"
title = "Fallback: SwiftUI View's body requirement is written in English in Mode C"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T21:11:40Z
updated = 2026-12-16T17:00:00Z
evidence = ["evidence/W11/wontfix/0059/repro.swift", "evidence/W11/wontfix/0059/compiler.txt", "evidence/W11/wontfix/0059/attempts.txt", "evidence/W11/wontfix/0059/run.txt", "evidence/W11/wontfix/0059/README.md"]
closed_reason = "The Yiddish route fails (\"type 'ו' does not conform to protocol 'View'\"); the one route that compiles, `@_implements(…, body)` with `@_implements(…, Body)`, writes 4 English names in Mode C (`_implements` twice, `Body`, `body`) where today it writes 1, needs a written body type (`some View` fails with the same error), and uses an underscored attribute (D-0172 follow-up ruling)."
+++

A type that conforms to `View` must implement `body` under that English name. B→C writes the
member's Yiddish name as `body` in conformance context (docs/b-to-c.md §4). Recorded as a bug, as
the design doc requires for every fallback. Referenced by the W04 build fixtures'
`gikh-fallbacks.yaml` (W04.2).

Known limits of the W04 rule, to be addressed with this fallback: only direct conformance is seen
(not through an inherited protocol, a typealias, a composition, or a plain extension), and
references to the member by its Yiddish name are not renamed.

## Acceptance criteria

- W11.1: Mode C has no English `body` for `View` conformers, or the task is `wontfix` with a
  minimal reproducer and the compiler error showing Yiddish is impossible there.
