+++
id = "0093"
title = "Fallback: overrides of open members and `required init` use the English name"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:07:53Z
updated = 2026-11-29T20:07:53Z
evidence = []
closed_reason = ""
+++

An `override` of an `open` member (`loadView()`) and a `required init` must use the English name: "method does not override any method from its superclass" (design-report E16). The manifest records the `override` context.

Class `override` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- B→C writes the English name in every `override` and `required init` of a manifest member with the `override` context.
- An example subclass of an AppKit class builds.

## 2026-11-30 (task 0104)

The fallback now works: the `override` context is applied by B→C (D-0071, D-0078); none of the five apps has an override, so it is proved only by unit fixtures. The English it writes stays a fallback to remove or justify at W11.
