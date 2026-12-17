+++
id = "0219"
title = "Statics used through a concrete type reach the protocol's member; two gaps of check W07.8"
status = "open"
waypoint = "W11"
kind = "bug"
priority = 3
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

Notes N1 to N3 of `evidence/W09/0158-review.md`:

- The concrete types' own statics are wrapped too (as `Color.yellow` already is), so `HierarchicalShapeStyle.secondary` and `let m: Material = .bar` resolve as in English.
- W07.8 reads the `viaProtocol` form of a static function, and tells apart two disfavoured members of one protocol.

## Notes

D-0167 item 4.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
