+++
id = "0106"
title = "W07 review: smaller points (CGFloat as Double, the form check, Latin letters in a name, the constant-range rule, host assumptions)"
status = "done"
waypoint = "W08"
kind = "bug"
priority = 2
owner = "orchestrator"
depends_on = ["0105"]
created = 2026-11-29T22:19:56Z
updated = 2026-12-01T03:40:00Z
evidence = ["evidence/W07/review.md", "evidence/W07/0106-review.md"]
closed_reason = ""
+++

From the independent W07 review (F5, F6, F7, F9, F10).

## Acceptance criteria

- F5: the wrappers of `CGPoint.x`, `CGSize.width` and `CGSize.height` have type `CGFloat`, as the originals.
- F6: `gikh bridge --forms` refuses a forwarding body whose call does not pass exactly the wrapper's own
  parameters in order.
- F7: a generated name with a Latin letter is refused (by `--lexicon-check` or check W07.4).
- F9: SwiftUI's constant-range overloads are recognised by the SDK's own attribute.
- F10: `docs/bibliotek-generator.md` says which host and SDK the generator assumes and how it fails on
  another.
- (Review 14's two points on step 4 of check W07.8 were closed by D-0062.)
- From the tests of task 0108 and review 15: check W07.2 compares the package's wrapper targets with the
  manifest but not their language mode; it should. A locked script: a reviewed lock change by its author.
- From the second W07 review (G4): the rule for step 2 of check W07.5 (count a backticked type name only
  when a configured interface declares it and the app's own sources do not), so that the comparison
  with the examples has no false alarm. A locked script: a reviewed lock change by its author.
- From the third W07 review (H2): a last parameter that is an `@autoclosure` is not a trailing closure; the
  reader of "reachable without a Yiddish label" must exclude it (`Dictionary.subscript(_:default:)` carries
  the attribute without needing it).

## 2026-11-30: the two check corrections are applied

D-0063, reviewed three times (`evidence/W00/review-16-d0063.md`). W07.5 now fails until the selection gains `Angle`, `AxisMarkValues`, `MarkDimension` and `AnnotationOverflowResolution.Strategy` (four, not three). Still open here: F5, F6, F7, F9, F10, H2.

## 2026-12-01: closed

Independent review: AGREES WITH FOLLOW-UPS (`evidence/W07/0106-review.md`). The must-fix (rule H2) is task 0131; the should-fix points are task 0132.
