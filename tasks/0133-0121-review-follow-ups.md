+++
id = "0133"
title = "Follow-ups of the 0121 review: the audit exit-2 wording; A→B and the name in a macro declaration"
status = "open"
waypoint = "W08"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0121"]
created = 2026-12-01T03:40:00Z
updated = 2026-12-01T03:40:00Z
evidence = ["evidence/W08/0121-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From `evidence/W08/0121-review.md` (should-fix).

- The `gikh audit` exit-2 message "not the build directory" misleads plugin users, for whom `.build` is the right answer; the replacement wording is in the review. The locked test pins only `gikh: ` and `Mode C`.
- A→B applies the `#`-keyword test only where a name directly follows `#` (`AToBConverter.swift:251`), not to the name in a `macro` declaration, so word-by-word translation can still write the declaration in Yiddish and every use in English. A→B checks macro declarations too; the refusal message of `lexicon --add` is made precise. Tests first.
