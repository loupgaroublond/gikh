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

2026-12-16: now the cause of a failing check (W09d.8, the swiftdata app aborts at launch; `evidence/W09/0178/diagnosis.md`, D-0179). The `@Model` part comes first and must cover stored property names as well as type names; the ASCII name is the user's question L1 (default: the English name where the names table has one, else a fixed ASCII spelling).

2026-12-16: the `@Model` part is merged (D-0179 item 6, D-0183, D-0184): ASCII names with Yiddish forwarders; the store proof passes without the screen. Open: the review's follow-ups, and the user's look at D-0183.
