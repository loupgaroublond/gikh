+++
id = "0131"
title = "An @autoclosure parameter with a generic or function result is reachable by a trailing closure (rule H2 is wrong)"
status = "open"
waypoint = "W07"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0106", "0110"]
created = 2026-12-01T03:40:00Z
updated = 2026-12-01T03:40:00Z
evidence = ["evidence/W07/0106-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W07/0106-review.md` (must-fix). D-0074 item 4 says an `@autoclosure` parameter is never a trailing closure; that is false when the autoclosure's result type is a generic parameter or a function type. Reproduction in the review: with the library imported, `var f: [String: () -> Int]; f["z"] { 5 }` fails with `ambiguous use of 'subscript'`; plain Swift compiles it to `subscript(_:default:)`.

- Tests first (a tests author, then an implementer). The rule: an `@autoclosure` last parameter is reachable by a trailing closure when its result type is a generic parameter or a function type; a concrete one such as `() -> Bool` is not.
- The generator follows the rule (the wrapper gets `@_disfavoredOverload` back where the rule says so); the English and the Yiddish call behave alike.
- D-0074 item 4 is amended; `scripts/checks/W07.8.sh` `reachable_params` changes under a second reviewed lock change (D-0075 encodes the wrong rule).
- W07.9 fixture cases 14 and 15 (D-0084 says they assume H2) are checked against the new rule; any change to them is a reviewed lock change.
- Not required for the `w07-done` tag (D-0097); required before `w09-done`.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
