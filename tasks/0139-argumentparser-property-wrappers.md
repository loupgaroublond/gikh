+++
id = "0139"
title = "ArgumentParser property wrappers: the wrappedValue label, whole initializer families, NameSpecification members (plan P4)"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0110"]
created = 2026-12-01T09:30:00Z
updated = 2026-12-01T09:30:00Z
evidence = ["evidence/W07/0110-0125-implementation-report.md"]
closed_reason = ""
+++

## Acceptance criteria

The cli app's 11 Mode C compile errors (`evidence/W07/0110-0125-apps/errors-after-cli.txt`): `extra argument 'wrappedValue' in call`, `generic parameter 'Value' could not be inferred`, `extra argument 'הילף' in call` (4), `cannot infer contextual base in reference to member 'צוגעפּאַסט־לאַנג'`, `extra arguments at positions #2, #3`, and three `does not conform to protocol 'Decodable'` that are expected to follow from the others. Plan item P4 (`docs/w09-test-plan.md` §1.1, Q12).

- When the generator wraps the initializer of a property-wrapper type, the label `wrappedValue` stays English: the compiler calls `init(wrappedValue:…)` by that name for `@Option var top = 3`.
- The `Option`, `Flag` and `Argument` initializers the cli uses are selected as whole overload families (D-0084), with their `help:` and name parameters; `NameSpecification.Element.customLong(_:withSingleDash:)` and `.shortAndLong` are selected.
- Tests first. After the fix the cli app's per-file type check has 0 errors, or each remaining one has its own task.
