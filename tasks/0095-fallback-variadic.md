+++
id = "0095"
title = "Fallback: variadic functions (`print`) are written in English"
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

Swift cannot forward a variadic argument list; a wrapper compiles but prints `[1, 2]` for `print(1, 2)` (E15). `print(_:separator:terminator:)` is unwrapped with reason `variadic`; the swiftdata app's Mode C fails at `דרוקן` until B→C writes `print`.

Class `variadic` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- B→C writes every manifest symbol unwrapped as `variadic` in English, with a `fallback` source-map entry.
- swiftdata's Mode C error at LibraryStore.gikh:49:13 is gone.

## 2026-11-30 (task 0104)

The fallback now works: the `variadic` context is applied by B→C; all 15 `print` calls of the apps are written in English and compile. The English it writes stays a fallback to remove or justify at W11.
