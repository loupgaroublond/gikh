+++
id = "0105"
title = "W07 review: wrappers make ordinary calls ambiguous, six are doubled, one loses its setter, three types are missing"
status = "in_progress"
waypoint = "W07"
kind = "bug"
priority = 0
owner = "tests-w07 (opus), then impl-w07 (opus)"
depends_on = []
created = 2026-11-29T22:19:56Z
updated = 2026-11-29T22:19:56Z
evidence = ["evidence/W07/review.md"]
closed_reason = ""
+++

From the independent W07 review (`evidence/W07/review.md`; verdict: disagree). Rules in D-0057.

- F2: with ביבליאָטעק imported, `Text("a")`, `Spacer()`, `HStack { }`, `Button("a") { }` are ambiguous, in
  English and in Yiddish: an initializer wrapper whose labelled parameters all have defaults has the
  original's call shape. 87 initializers.
- F3: six Foundation wrappers are generated twice (the Swift and the Clang interface differ only in
  `__shared`), so every call to them is ambiguous.
- F4: the wrapper of `Dictionary.subscript(_:default:)` has no setter (the original is mutable through
  `_modify`).
- F1: `FileDocument.ReadConfiguration`, `WriteConfiguration` and `NSViewRepresentable.Context` (viewer app)
  have neither a wrapper nor a fallback; check W07.5's comparison with the examples never ran (the
  English originals are not in the tree) and its rule gives false alarms on the apps' own types.
- F1b: the implementation report counted 22 Mode C errors in the five apps; type-checking every file
  gives 158, of which 26 are these defects.
- F8: the test that runs dictionary 5 through B→C is not on the branch.

## Acceptance criteria

- Tests first, locked before the code: for F2, F3 and F4 a check that compiles real calls through the
  built library (the review's probes at least), and unit tests on the generator; the deferred
  dictionary-5 test joins the branch.
- Check W07.5 compares with the real English originals when they are present and has no false alarm
  (its script is locked: a reviewed lock change).
- The per-file Mode C error count of the five apps is measured again and recorded; none of its errors is
  caused by a wrapper.
