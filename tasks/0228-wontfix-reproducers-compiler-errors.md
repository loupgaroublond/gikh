+++
id = "0228"
title = "Wontfix evidence for the fallbacks the compiler forbids: one reproducer and its compiler error per task"
status = "done"
waypoint = "W11"
kind = "chore"
priority = 2
owner = ""
depends_on = []
created = 2026-12-16T14:40:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W11/0228-report.md", "evidence/W11/0229-report.md", "evidence/W11/wontfix/README.md"]
closed_reason = "D-0172: the eleven tasks are wontfix with a reproducer and the compiler's output"
+++

For each task below write `evidence/W11/wontfix/<id>/repro.swift` (one file, the smallest program; it imports a
module built from `bibliotek/` only where a wrapper is part of the point) and `evidence/W11/wontfix/<id>/compiler.txt`
holding the exact command line, prefixed `$ ` and naming `xcrun swiftc` and the reproducer, followed by the
compiler's output with the `repro.swift:<line>:<col>: error: …` line. The forms are in `docs/w11-plan.md` §2.1:

| Task | Error expected |
|---|---|
| 0059 | type '…' does not conform to protocol 'View' (Yiddish `גוף`, forwarding `body`) |
| 0060 | type '…' does not conform to protocol 'App' |
| 0092 | type '…' does not conform to protocol 'Identifiable' (Yiddish `אײַדי`) |
| 0093 | method does not override any method from its superclass |
| 0094 | switch must be exhaustive; 'let' binding pattern cannot appear in an expression |
| 0095 | cannot pass value pack expansion to non-pack parameter of type 'Any' (S4) |
| 0099 | argument of '#selector' refers to instance method … that is not exposed to Objective-C |
| 0107 | ambiguous use of … (a disfavored wrapper beside its disfavored original); if no error, say so and leave 0107 to task 0230 |
| 0127 | unknown attribute '…' |
| 0128 | non-nominal type 'Any' cannot be extended |
| 0129 | cannot convert value of type '(offset: Int, element: String)' … |

Then set each task to `wontfix` with those two paths as `evidence` and a `closed_reason` that says why Yiddish is
impossible there (one sentence), and run W11.1 (only these tasks' lines must be clean).

## Acceptance criteria

- W11.1 prints no problem for the eleven tasks (or ten, with 0107 handed to 0230).
- `NO_COLOR=1 GIKH_ROOT=$PWD bash scripts/checks/W00.4.sh` passes.

## Notes

No library or B→C change; runs beside task 0227. SDK and toolchain in the first line of each `compiler.txt`.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: for 0059, 0060, 0092, 0093, 0094, 0095, 0099, 0107, 0127, 0128, 0129 the directory `evidence/W11/wontfix/<id>/` holds `repro.swift` and `compiler.txt` (0099 also `behaviour.txt` under D-0172 item 3); in this close-out each `compiler.txt` was opened and holds the `$ xcrun swiftc …` line and a `repro.swift:L:C: error:` line (e.g. 0059: type 'ו' does not conform to protocol 'View'; 0128: non-nominal type 'Any' cannot be extended), and each task file is `wontfix` with those paths as evidence. W11.1: `evidence/W11/0229-report.md:59-62` and `:70` record its problem list with none about these tasks (the remaining problems are other tasks). `W00.4` passes. W11.1 was not re-run in this close-out.
