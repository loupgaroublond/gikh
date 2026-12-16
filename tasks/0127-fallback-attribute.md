+++
id = "0127"
title = "Fallback: built-in attributes are written in English in Mode C"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-30T21:50:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W11/wontfix/0127/repro.swift", "evidence/W11/wontfix/0127/compiler.txt", "evidence/W11/wontfix/0127/attempts.txt", "evidence/W11/wontfix/0127/README.md"]
closed_reason = "Attributes are compiler syntax resolved from a fixed set, so a Yiddish attribute name is \"unknown attribute\" even with a typealias of that name."
+++

A built-in attribute (`@escaping`, `@autoclosure`, `@discardableResult`, `@Sendable`, `@unknown`) is compiler syntax with no declaration a wrapper could rename; B→C writes the English attribute for its Yiddish word.

Class `attribute` of dictionary 5 (`bibliotek/macros-and-selectors.yaml`); created by the W09 B→C work
(D-0082 items 6 and 8).

## Acceptance criteria

- B→C writes the English attribute for every Yiddish attribute word listed in dictionary 5, and nothing when a type of that name is declared in the file.
- At W11: each such attribute is either justified as permanent (compiler syntax) or removed.

## Notes (translator, 2026-11-30)

Words for `autoclosure`, `discardable` and `unknown` are prepared in
`$CLAUDE_JOB_DIR/tmp/translate-d/lexicon/{suggested,candidates}.yaml` (SHA-256 `c5aab842…`,
`4ad0b7f2…`; these replace the hashes named in tasks 0123 and 0125 and contain those words too).
`evidence/translations/families-words-report.md`; QUESTIONS C12.

## 2026-12-01

The attribute words the lexicon now has are in dictionary 5 (merged at `6a1ae4c`). The task stays open as the fallback task of the `attribute` class.
