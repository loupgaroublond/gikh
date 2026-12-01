+++
id = "0110"
title = "A Yiddish call can silently take a sibling overload when the one English would choose is not wrapped"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0108"]
created = 2026-11-30T04:01:23Z
updated = 2026-12-01T10:00:00Z
evidence = ["evidence/W07/review-3.md", "evidence/W07/0110-0125-implementation-report.md", "evidence/W07/build-tests-and-W07.9-9bc1e0a.log", "evidence/W07/gen-round-review.md"]
closed_reason = ""
+++

From the third independent W07 review (`evidence/W07/review-3.md`, H1; should-fix). Rule in D-0065
(tentative). `Text("a").overlay(Color.red)` resolves to `overlay(_:ignoresSafeAreaEdges:)`;
`Text("a").איבערלײג(Color.red)` resolves to `overlay(_:alignment:)`, because only that overload is in the
selection. It compiles without a warning and means something else. The selection wraps symbols by full
signature, while a call that leaves defaulted labels out reaches every overload of the base name. The
reviewer names ten more families where it can happen (`fill`, `badge`, `help`, `toolbar`, `transition`,
`searchable`, `confirmationDialog`, `navigationTitle` and others). The five apps do not hit it.

## Acceptance criteria

- Tests first: for every base name with a wrapped overload, every overload of that base name on the same
  type that a call without its defaulted labels could reach is wrapped too, or the generator refuses the
  selection and names the missing overloads (D-0065); a check compiles the reviewer's pair and requires
  the Yiddish call to resolve to the wrapper of the declaration the English call resolves to.
- `gikh scan` or `gikh bridge` lists the families that are incomplete.

## 2026-12-01

Implemented by gen-0110 and merged at `6a1ae4c` with the regenerated library (`81e37b2`); the held suite `W07_11_Families` is active. The orchestrator's run at `9bc1e0a`: 941 tests pass; W07.9 passes with the reviewed lock change D-0105. Choices: D-0106. Waits for the independent review.

## 2026-12-01: after the independent review

Independent review (`evidence/W07/gen-round-review.md`): AGREES WITH FOLLOW-UPS, no must-fix. D-0106 choice 2 gave no wrong answer in the manifest or in three constructed attempts; choice 1 skips exactly the three `Slider` initializers. The follow-up is task 0142.
