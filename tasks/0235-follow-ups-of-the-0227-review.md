+++
id = "0235"
title = "Follow-ups of the 0227 review (Yiddish macro declarations)"
status = "open"
waypoint = "W11"
kind = "chore"
priority = 3
owner = ""
depends_on = []
created = 2026-12-16T21:00:00Z
updated = 2026-12-16T21:00:00Z
evidence = []
closed_reason = ""
+++

From `evidence/W11/0227-review.md`, non-blocking; the user's known-issues list for the first release (D-0191) leaves them open.

## Acceptance criteria

- F1: `sil_parity.py`'s `#` branch never fires (`#Predicate` is one `pound` token); drop it or match `pound` tokens.
- F2: restrict the renamed `@X`/`@Y` pairs to dictionary 5's `library-macros:` and print them.
- F3: warn in B→C when a file declares one of the five macro names.
- F4: the SDK's diagnostic text inside a Yiddish macro still says `@Model`; rewrite it through the source map.
- F5: B→C's ordered-subsequence rule reads dictionary 2, not the declared macro overloads, and does not check defaults.
- F6: a check that `library-macros:` names agree with the generated declarations.
- F7: amend the design (D-0178 or a successor): the library also holds macro declarations naming `#externalMacro`.
- F9: Yiddish property names alone also abort an on-disk SwiftData store (a fact for task 0214).
- F8 and F10 are the orchestrator's (W00.7 count files; screen runs) and are not part of this task.
