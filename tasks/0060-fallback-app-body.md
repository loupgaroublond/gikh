+++
id = "0060"
title = "Fallback: SwiftUI App's body requirement is written in English in Mode C"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T21:11:40Z
updated = 2026-12-16T17:00:00Z
evidence = ["evidence/W11/wontfix/0060/repro.swift", "evidence/W11/wontfix/0060/compiler.txt", "evidence/W11/wontfix/0060/attempts.txt", "evidence/W11/wontfix/0060/README.md"]
closed_reason = "The Yiddish route fails (\"type 'ו' does not conform to protocol 'App'\"); the one route that compiles, `@_implements` with `Body` and `body`, writes 4 English names in Mode C where today it writes 1, and fails with `some Scene`."
+++

A type that conforms to `App` must implement `body` under that English name. B→C writes the
member's Yiddish name as `body` in conformance context (docs/b-to-c.md §4). Recorded as a bug, as
the design doc requires for every fallback. Referenced by the W04 build fixtures'
`gikh-fallbacks.yaml` (W04.2).

Known limits of the W04 rule, to be addressed with this fallback: only direct conformance is seen
(not through an inherited protocol, a typealias, a composition, or a plain extension), and
references to the member by its Yiddish name are not renamed.

## Acceptance criteria

- W11.1: Mode C has no English `body` for `App` conformers, or the task is `wontfix` with a
  minimal reproducer and the compiler error showing Yiddish is impossible there.
