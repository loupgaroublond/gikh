+++
id = "0099"
title = "Fallback: `#selector` members are written in English"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:07:53Z
updated = 2026-11-29T20:07:53Z
evidence = []
closed_reason = ""
+++

`#selector` needs the Objective-C method: "argument of '#selector' refers to instance method 'ענדיקן' that is not exposed to Objective-C" (E18). The type part may stay Yiddish. No example app uses one today.

Class `selector` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- B→C writes the selector member in English (W07_6 tests).
- A way to keep the Yiddish member (or a decision that none exists) is recorded.

## 2026-12-16 (task 0228)

An `@objc` forwarding method compiles but its selector is `ענדיקן:`, not `terminate:` (evidence/W11/wontfix/0099/): a behaviour question for task 0229. Left open.
