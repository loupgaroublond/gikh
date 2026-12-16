+++
id = "0148"
title = "W09d.10 on swiftdata: the report row for the label `for`, and the fallback table in PROGRESS.md"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T04:10:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0148-trial.log", "evidence/W09/0148-lock-change-review.md", "evidence/W09/0204-impl-report.md"]
closed_reason = "D-0140: a keyword-table word used as an argument label is counted; the fallbacks table is in PROGRESS.md; W09x.10 pass"
+++

## Acceptance criteria

Check W09d.10 on the converted `Examples/swiftdata` (D-0117) has two problems. (1) The fallback report has a row `LibraryStore:37: for` (the label of `ModelContainer(for:configurations:)`, a variadic initializer, task 0140), and the check's independent tokenizer does not count `for` as a Latin token of Mode C because it is a keyword: 68 report tokens against 67 counted. (2) PROGRESS.md has no `<!-- W09-fallbacks:begin -->` table.

- Decide which side is right for a keyword used as an argument label and say why; fix the report, or propose a lock change to `scripts/examples/check-10.sh`, tests first either way.
- The orchestrator adds the table to PROGRESS.md from the check's own counts once (1) is settled (swiftdata today: requirement 10/2, variadic 3/3, macro 40/11, macro-argument 15/7).
- W09d.10 passes for swiftdata.

## Notes

2026-12-02: the same problem with other tokens on two more apps: swiftui has 3 report rows
(first `Styling:29: keyPath`), charts 5 (first `ExplorerScreen:35: keyPath`). `keyPath` is not a
keyword, so the cause may differ from the `for` row: look at each. cli and viewer fail W09x.10
only on the missing table in PROGRESS.md.

2026-12-02T17:42Z: the table is in PROGRESS.md (from the check's own counts, with the class `key-path` of D-0136); W09a.10 and
W09e.10 pass. Still failing on rows without a Latin token: swiftui 3 (`keyPath`), charts 5 (`keyPath`),
swiftdata 1 (`for`).

2026-12-02T18:20Z: cause found. The report is right; the check's tokenizer skips every word of the keyword table, so it
misses `for`, `keyPath` and `in` where they are argument labels reaching a framework API (`(for: …)`,
`[keyPath: …]`, and a requirement's declaration `func path(in bounds: …)`). Proposed lock change:
`evidence/W09/0148-proposed-lock-change/fallbacks.py.patch`. Trial from a scratch copy: all five apps
pass (`evidence/W09/0148-trial.log`). Its author is the orchestrator, so it needs an independent review
before it is applied (to be D-0140).

2026-12-14: independent review of the proposed lock change: APPROVE WITH CHANGES (`evidence/W09/0148-lock-change-review.md`). Required: (1) count a keyword label inside a compound name; (2) the script's header and the D-0140 text (amendment of test plan 2.2, the remaining miss, three loud false failures); (3) task 0197. Lane fb0148 prepares the second version of the patch.

2026-12-15: version 2 applied and locked (D-0140); W09a.10 to W09e.10 pass in the main checkout.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: decide which side is right and fix: the report is right, the check's tokenizer is changed by the reviewed lock change D-0140 (`evidence/W09/0148-lock-change-review.md:119` `VERDICT: APPROVE WITH CHANGES`, changes applied in version 2). The table is in PROGRESS.md between `<!-- W09-fallbacks:begin -->` and `:end` (lines 178-186). W09d.10 passes: `evidence/W09/0148-trial.log:16` (swiftdata, all five apps pass in the trial) and `evidence/W09/0204-impl-report.md:164-170` (W09a.10 to W09e.10 PASS after D-0140). Follow-up task 0197 is done.
