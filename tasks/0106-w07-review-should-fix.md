+++
id = "0106"
title = "W07 review: smaller points (CGFloat as Double, the form check, Latin letters in a name, the constant-range rule, host assumptions)"
status = "open"
waypoint = "W08"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0105"]
created = 2026-11-29T22:19:56Z
updated = 2026-11-29T23:36:11Z
evidence = ["evidence/W07/review.md"]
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
- From review 14 (D-0059): step 4 of check W07.8 refuses a wrapper of a disfavored original only for
  functions, initializers and subscripts; it must read computed properties too (three such wrappers pass
  that cross-check today), and the step needs minimums on its own counts. A reviewed lock change.
