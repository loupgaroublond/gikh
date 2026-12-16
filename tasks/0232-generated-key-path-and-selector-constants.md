+++
id = "0232"
title = "Generated key-path and selector constants: a library static per member and a B→C rewrite of the literal"
status = "open"
waypoint = "W12"
kind = "feature"
priority = 3
owner = ""
depends_on = ["0226"]
created = 2026-12-16T18:00:00Z
updated = 2026-12-16T18:00:00Z
evidence = []
closed_reason = ""
+++

Not started. Origin: finding F1 of `evidence/W11/0229-report.md` and the orchestrator's ruling that closed tasks 0168 and 0099 as `wontfix`.

A working sketch exists: `evidence/W11/wontfix/0168/attempt-1-static-constant.swift` (a static `KeyPath`, and a `WritableKeyPath where Root == EnvironmentValues, Value == …` implicit member; equal to the literal, also composed with `appending(path:)`) and `evidence/W11/wontfix/0099/alt-static-selector.swift` (a static `Selector`, equal to `#selector(NSApplication.terminate(_:))`). The library would emit one static per wrapped member and B→C would rewrite `\.x` and `#selector(…)` into references to it.

Known limits: new library surface, not a rename; B→C needs the root type of every `\.x` (D-0171; task 0226, the compiler index); a key-path VALUE does not convert to a function, so the KEYPATH-AS-FUNCTION positions (`filter(\.isWhitespace)`, `mapValues(\.count)`) need a closure rewrite (`evidence/W11/wontfix/0168/attempts.txt`, attempt 2). Key-path fallback rows: 14 of the five apps' 214 at the W11 baseline (11 are `@Environment`/`.environment`); selector rows: none.

## Acceptance criteria

- A design decision (a D-entry) on whether the design allows non-rename library statics; then, if yes, the generator emits them, B→C rewrites, and the example apps' key-path rows fall.
