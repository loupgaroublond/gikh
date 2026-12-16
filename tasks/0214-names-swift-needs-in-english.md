+++
id = "0214"
title = "Names Swift needs in English are translated: a custom main, CodingKeys, ArgumentParser option names, SwiftData model names"
status = "open"
waypoint = "W10"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- A custom `main` entry point and a custom `CodingKeys` enum work in a `.gikh` program as in English (today silently ignored).
- ArgumentParser option and command names: the user-typed name is what the spec of the program says, or the tool reports that it became Yiddish.
- A SwiftData `@Model` type with a Yiddish name does not crash at run time.
- Reproductions: `evidence/WR/review.md`. Held tests first. How each is solved in Mode B (which must stay Yiddish) is a design question: write the options into DECISIONS.md before implementing.

## Notes

D-0163.
