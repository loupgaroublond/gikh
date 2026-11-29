+++
id = "0082"
title = "Example apps: Yiddish product names; stale notes in the CLI's symbol list"
status = "open"
waypoint = "W09"
kind = "feature"
priority = 2
owner = ""
depends_on = ["0078"]
created = 2026-11-29T02:28:06Z
updated = 2026-11-29T02:28:06Z
evidence = []
closed_reason = ""
+++

From the preparation report (`evidence/W09/string-translations-report.md`, "English that remains at run
time" and "Unsure" 2, 12; QUESTIONS H2). The apps' bundle and executable names come from `PRODUCT_NAME`
in each `project.yml` and are what the menu bar and the Dock show. W01.8 proved a Yiddish product name
builds and launches.

## Acceptance criteria

- Each example's `project.yml` gives its product a Yiddish name (the CLI's `commandName` follows its
  executable's name); the bundle identifier stays ASCII; the W09 checks pass with the new names.
- `cli/SYMBOLS.md` and the CLI's Mode A report no longer mention the removed `#if DEBUG` block.
