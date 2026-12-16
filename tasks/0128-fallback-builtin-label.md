+++
id = "0128"
title = "Fallback: the built-in subscript label `keyPath:` is written in English in Mode C"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-30T21:50:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W11/wontfix/0128/repro.swift", "evidence/W11/wontfix/0128/compiler.txt", "evidence/W11/wontfix/0128/attempts.txt", "evidence/W11/wontfix/0128/README.md"]
closed_reason = "The `keyPath:` subscript belongs to every type, and a library cannot extend `Any` (\"non-nominal type 'Any' cannot be extended\"); a protocol extension serves only the types that adopt it."
+++

The `keyPath:` label of the built-in key-path subscript belongs to no declaration that can be wrapped; B→C writes the English label for its Yiddish word.

Class `builtin-label` of dictionary 5 (`bibliotek/macros-and-selectors.yaml`); created by the W09 B→C work
(D-0082 items 6 and 8).

## Acceptance criteria

- B→C writes `keyPath:` for the Yiddish label in a subscript call, and leaves the same word alone as a name elsewhere.
- At W11: justified as permanent or removed.
