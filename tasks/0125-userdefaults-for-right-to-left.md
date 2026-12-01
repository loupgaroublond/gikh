+++
id = "0125"
title = "Select and wrap UserDefaults for the apps' right-to-left line; words for Defaults and set"
status = "done"
waypoint = "W09"
kind = "feature"
priority = 1
owner = "orchestrator"
depends_on = ["0106"]
created = 2026-11-30T17:50:00Z
updated = 2026-12-01T10:00:00Z
evidence = ["evidence/W09/rtl-report.md", "evidence/W07/0110-0125-implementation-report.md", "evidence/W07/build-tests-and-W07.9-9bc1e0a.log", "evidence/W07/gen-round-review.md"]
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

## Notes (translator, 2026-11-30)

- The word: `defaults` געוויינטלעכקייטן (suggested, low confidence; QUESTIONS C11). Prepared files
  `$CLAUDE_JOB_DIR/tmp/translate-d/lexicon/{suggested,candidates}.yaml`, SHA-256 `1e31f014…` and
  `8a99ad8f…` (these replace the task 0123 hashes; a pure append).
- The sense of `set` is chosen in `bibliotek/selection.yaml`, not the lexicon:
  `{namespace: Foundation, english: UserDefaults}`,
  `{namespace: Foundation.UserDefaults, english: standard}`,
  `{namespace: Foundation.UserDefaults, english: "set(_:forKey:)", senses: {set: assign}}`.
- `set(_:forKey:)` is an overload family (Object, Integer, Float, Double, Bool, URL): the sense
  choice must reach every member that D-0084 item 1 adds.
- `navigationSplitViewColumnWidth(min:ideal:max:)` is already selected and wrapped.

Also for this lane (W09 checks finding F2, task 0130): select and wrap `CGPoint.y` if the scan still
reports it, and `DismissAction.callAsFunction()`.

## 2026-12-01

`UserDefaults`, `UserDefaults.standard`, `set(_:forKey:)` and `DismissAction.callAsFunction()` are selected and wrapped (merged at `6a1ae4c`, `81e37b2`); the four `UserDefaults` compile errors of the apps are gone. The W08 goldens change with it under a reviewed lock change. Waits for the independent review.

## 2026-12-01: after the independent review

Independent review (`evidence/W07/gen-round-review.md`): AGREES WITH FOLLOW-UPS, no finding against this task. The goldens follow under lock change D-0108.
