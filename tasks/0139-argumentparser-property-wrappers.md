+++
id = "0139"
title = "ArgumentParser property wrappers: the wrappedValue label, whole initializer families, NameSpecification members (plan P4)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0110"]
created = 2026-12-01T09:30:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/0138-0141-review.md", "evidence/W07/gen2-tests-report.md", "evidence/W09/W09.0-with-target-facts-8cb0992.log"]
closed_reason = "D-0111 item 2, D-0115; independent review agrees with follow-ups; the cli's per-file type check has 0 errors"
+++

## Acceptance criteria

The cli app's 11 Mode C compile errors (`evidence/W07/0110-0125-apps/errors-after-cli.txt`): `extra argument 'wrappedValue' in call`, `generic parameter 'Value' could not be inferred`, `extra argument 'הילף' in call` (4), `cannot infer contextual base in reference to member 'צוגעפּאַסט־לאַנג'`, `extra arguments at positions #2, #3`, and three `does not conform to protocol 'Decodable'` that are expected to follow from the others. Plan item P4 (`docs/w09-test-plan.md` §1.1, Q12).

- When the generator wraps the initializer of a property-wrapper type, the label `wrappedValue` stays English: the compiler calls `init(wrappedValue:…)` by that name for `@Option var top = 3`.
- The `Option`, `Flag` and `Argument` initializers the cli uses are selected as whole overload families (D-0084), with their `help:` and name parameters; `NameSpecification.Element.customLong(_:withSingleDash:)` and `.shortAndLong` are selected.
- Tests first. After the fix the cli app's per-file type check has 0 errors, or each remaining one has its own task.

## 2026-12-01: implemented

Implemented by impl-gen2 (merged at `2932c63`, regenerated at `8cb0992`; D-0111, D-0115). The cli app's per-file type check has 0 errors in the orchestrator's run. Check W07.8 needs the reviewed lock change D-0112 for the single-name parameter. Waits for the independent review.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: `wrappedValue` stays English; the Option/Flag/Argument families and NameSpecification members are selected; tests first; the cli's per-file type check has 0 errors. Tests first: `evidence/W07/gen2-tests-report.md`; `evidence/W09/W09.0-with-target-facts-8cb0992.log` line 1 `cli … 0 errors in the per-file type check`; review `evidence/W08/0138-0141-review.md:7` (0139 agrees with follow-ups; F3 is task 0165, done).
