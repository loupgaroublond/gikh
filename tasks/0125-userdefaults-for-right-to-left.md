+++
id = "0125"
title = "Select and wrap UserDefaults for the apps' right-to-left line; words for Defaults and set"
status = "open"
waypoint = "W09"
kind = "feature"
priority = 1
owner = ""
depends_on = ["0106"]
created = 2026-11-30T17:50:00Z
updated = 2026-11-30T17:50:00Z
evidence = ["evidence/W09/rtl-report.md"]
closed_reason = ""
+++

## Acceptance criteria

- `Foundation.UserDefaults`, `UserDefaults.standard` and `UserDefaults.set(_:forKey:)` are in
  `bibliotek/selection.yaml` and wrapped; so is `navigationSplitViewColumnWidth(min:ideal:max:)`
  if `gikh scan` of the recipe app shows it missing.
- A suggested-tier word for `Defaults` and a sense entry choosing שטעלן for `set` in this use
  (translator; the canonical lexicon is not touched).
- The line `UserDefaults.standard.set(true, forKey: "AppleTextDirection")` converts to Mode B
  with no English outside the string, and back byte for byte.
- Done by the library lane after task 0106 merges (one writer for the generator and `bibliotek/`).
