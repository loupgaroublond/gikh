+++
id = "0099"
title = "Fallback: `#selector` members are written in English"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:07:53Z
updated = 2026-12-16T18:00:00Z
evidence = ["evidence/W11/wontfix/0099/repro.swift", "evidence/W11/wontfix/0099/compiler.txt", "evidence/W11/wontfix/0099/repro-behaviour.swift", "evidence/W11/wontfix/0099/behaviour.txt", "evidence/W11/wontfix/0099/README-0229.md"]
closed_reason = "Behaviour proof under D-0172 item 3 (orchestrator ruling on finding F1 of evidence/W11/0229-report.md): the compiler rejects #selector of the Yiddish method (compiler.txt: not exposed to Objective-C); with @objc it compiles and the selector is ענדיקן:, not terminate: (behaviour.txt, DIFFERENT: lines). The equal route (a generated static Selector constant plus a B→C rewrite) is not a rename and no example app has a row; follow-up task 0232."
+++

`#selector` needs the Objective-C method: "argument of '#selector' refers to instance method 'ענדיקן' that is not exposed to Objective-C" (E18). The type part may stay Yiddish. No example app uses one today.

Class `selector` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- B→C writes the selector member in English (W07_6 tests).
- A way to keep the Yiddish member (or a decision that none exists) is recorded.

## 2026-12-16 (task 0228)

An `@objc` forwarding method compiles but its selector is `ענדיקן:`, not `terminate:` (evidence/W11/wontfix/0099/): a behaviour question for task 0229. Left open.

## 2026-12-16 (from task 0229)

Behaviour proof in `evidence/W11/wontfix/0099/` (`repro-behaviour.swift`, `behaviour.txt`, `README-0229.md`): selector `ענדיקן:` against
`terminate:`, and a lookup by Apple's name misses the menu item (`DIFFERENT:`, `-Onone` and `-O`). Left OPEN on purpose:
`alt-static-selector.swift` compiles and the selector is equal to Apple's (a generated static `Selector` constant plus a B→C rewrite
of `#selector(…)`; not a rename). The orchestrator decides (`evidence/W11/0229-report.md` F1).
