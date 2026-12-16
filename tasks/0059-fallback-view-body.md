+++
id = "0059"
title = "Fallback: SwiftUI View's body requirement is written in English in Mode C"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-28T21:11:40Z
updated = 2026-11-28T21:11:40Z
evidence = []
closed_reason = ""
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

## 2026-12-16 (task 0228)

`@_implements(…, body)` plus `@_implements(…, Body)` compiles with a written body type (evidence/W11/wontfix/0059/); it keeps `_implements`, `body`, `Body` in English. Decision needed. Left open.
