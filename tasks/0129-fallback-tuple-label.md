+++
id = "0129"
title = "Fallback: framework tuple labels (`offset`, `element`) are written in English in Mode C"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-30T21:50:00Z
updated = 2026-11-30T21:50:00Z
evidence = []
closed_reason = ""
+++

A tuple element label of a framework result type (`enumerated()` gives `(offset:element:)`) cannot be renamed by a wrapper without changing the type; B→C writes the English label for its Yiddish word.

Class `tuple-label` of dictionary 5 (`bibliotek/macros-and-selectors.yaml`); created by the W09 B→C work
(D-0082 items 6 and 8).

## Acceptance criteria

- B→C writes the English tuple label for the Yiddish word in a member access on, or a pattern over, such a tuple, and leaves a program's own tuple labels Yiddish.
- At W11: justified as permanent or removed.
