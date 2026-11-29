+++
id = "0078"
title = "Prepare the five English originals for conversion: Yiddish strings, sense choices, the #if block"
status = "done"
waypoint = "W09"
kind = "feature"
priority = 0
owner = "prep-apps (opus)"
depends_on = ["0068"]
created = 2026-11-29T01:58:36Z
updated = 2026-11-29T02:28:06Z
evidence = ["evidence/W09/string-translations-report.md", "evidence/W09/prepared/cli-transcript.txt", "evidence/W09/prepared/only-strings-and-comments-changed.txt", "evidence/W09/prepared/swiftui-build-tail.log"]
closed_reason = "252 strings and 69 comment lines translated in the five English originals; the #if DEBUG block removed; three project dictionaries added. Verified by the orchestrator: all five rebuild with zero compiler warnings, the CLI transcript matches, and of 42 files only two differ outside strings and comments (the removed block; a string nested in an interpolation). The translations are drafts for the user (QUESTIONS.md section H). Launch and screenshots: task 0056"
+++

From the W06 design (`evidence/W06/design-report.md` section 7 item 6; D-0041; QUESTIONS G3, G5).
Before `gikh to-yiddish` runs on the apps:

- translate every user-visible string in the Mode A sources into Yiddish (SF Symbol names stay);
  the translations are drafts for the user's review, listed in a report with the English beside them;
- remove the `#if DEBUG` block in `cli/Sources/FileLoader.swift` (or follow the user's answer to G3);
- give each app its `לעקסיקאן.yaml` with its sense choices (`evidence/W06/apps/*.yaml`: charts 3,
  swiftdata 3, viewer 2);
- rebuild each app in English with zero warnings; re-run the CLI transcript with its new expected output.

## Acceptance criteria

- Each app builds; the CLI transcript matches; W09x.2's log (and, when the GUI hold lifts, screenshot) is
  taken from this prepared original.
