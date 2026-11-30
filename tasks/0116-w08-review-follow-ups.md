+++
id = "0116"
title = "W08 review: the audit's initializer filter, the vacuous audit, keyword words in --add, generic specializations, argument labels counted as members"
status = "done"
waypoint = "W08"
kind = "bug"
priority = 0
owner = ""
depends_on = ["0109"]
created = 2026-11-30T06:40:00Z
updated = 2026-11-30T06:40:00Z
evidence = ["evidence/W08/review.md"]
closed_reason = "Implemented (D-0081), verified by the orchestrator (797 tests, all W08R_ pass), independently reviewed: accept with follow-ups (task 0121, D-0083)"
+++

From the independent W08 review (accept with follow-ups). Rules in D-0072 (tentative). None needs
a lock change.

## Acceptance criteria

- F1: `gikh audit` keeps an initializer call's row when the call spells an English label anywhere
  (trailing-closure labels; labels after a generic argument list with a comma).
- F2: `gikh audit` exits 2 when it finds no Mode C file (`--compiled` naming `.build` or the store
  root).
- F3: `gikh lexicon --add` refuses a keyword's Yiddish word as a name; docs/tooling.md §5.2.2 says so.
- F4: the syntactic scan sees a call through a generic specialization.
- F5: the scan does not report an initializer's argument label as a member of the type.
- F9: the respelling note and the D-0054 refusal of `--add` (D-0064 item 4) are either reachable and
  tested, or removed with the reason recorded.
- F10: tests for the wrong implementations the review lists as passing the 95 locked tests.
- F11, F12: the review's notes on the check scripts (W08.2 step 5 checks nothing while dictionary 4
  is empty; the W08.1 goldens are the implementation's own output apart from 16 anchor lines) and its
  small robustness points are each fixed or answered in writing.
