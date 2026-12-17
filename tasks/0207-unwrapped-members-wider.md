+++
id = "0207"
title = "Library members without a wrapper beyond task 0204: bare calls, base names with lexicon words, self.init"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- A bare call of an unwrapped free function or of an unwrapped type's initializer with labels compiles in Mode C, or is reported by the tool before the compiler refuses it.
- A library member without a wrapper whose base name has lexicon words (`prefix(while:)`, `.documentDirectory`, `type(of:)`) is not written in Yiddish throughout and refused.
- `self.init(id:name:)` inside an extension initializer of a memberwise type with a renamed property.
- Held tests first. From `evidence/W09/0204-tests-report.md`.

## Notes

D-0159. Not started.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
