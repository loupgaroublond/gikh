+++
id = "0076"
title = "The wrapper generator cannot choose a word's sense for a selected symbol"
status = "done"
waypoint = "W07"
kind = "feature"
priority = 0
owner = "design-w07 (opus) amends the design; the tests' author then amends the held tests"
depends_on = ["0049"]
created = 2026-11-29T01:58:36Z
updated = 2026-12-06T20:45:00Z
evidence = ["evidence/W07/design-amendment-1.md", "evidence/W08/check-non-gui-486d64c.log"]
closed_reason = "Design amended (D-0044), tests amended, W07 implemented and tagged w07-done at 486d64c"
+++

From the W06 design (`evidence/W06/design-report.md` section 6 item 1 and section 7 item 3; D-0041).
W07 leaves a symbol unwrapped when one of its words has several senses, so `Swift.Set`,
`Binding.init(get:set:)`, `setAttributedString(_:)` and every framework symbol with `open` or `reading`
would stay English. Proposed: an optional `senses: {set: collection}` on a `selection.yaml` item, applied
as the lookup filter of the generator's name conversion.

## Acceptance criteria

- `docs/bibliotek-generator.md` and `docs/w07-test-plan.md` say how a sense is chosen; the held W07 tests
  are amended by their author before they are locked (the selection loader today accepts exactly two
  keys per item); the three named symbols get Yiddish wrappers.

Design amended and accepted (D-0044; `evidence/W07/design-amendment-1.md`). Still to do before this
closes: the held W07 tests and check scripts amended by their authors (its section 5); then the W07
implementation.

2026-12-06T20:45:00Z: Status corrected on 2026-12-06; the file had been left as it stood before the tag.
