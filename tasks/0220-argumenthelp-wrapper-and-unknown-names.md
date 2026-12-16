+++
id = "0220"
title = "ArgumentHelp has no wrapper; to-yiddish writes a name the library lacks and reports no name left English"
status = "open"
waypoint = "W10"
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

- `ArgumentHelp` and its `init(_:discussion:valueName:visibility:argumentType:)` are selected in `bibliotek/selection.yaml` and generated, so `@Argument(help: ArgumentHelp(…, discussion: …))` builds in Yiddish.
- `to-yiddish` does not report "0 names stay English" for a file in which it wrote a Yiddish name that the library of the project does not declare; the name is reported, or stays English.

## Notes

Found by lane t0154 (2026-12-16): the Yiddish cli with the `discussion:` form fails with "cannot find '״אַרגומענט־הילף' in scope". Task 0154 took the form with a forced newline instead.
