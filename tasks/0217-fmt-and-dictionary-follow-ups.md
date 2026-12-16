+++
id = "0217"
title = "Follow-ups of the last review of part 2 of the spelling pass"
status = "open"
waypoint = "W11"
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

Findings F2 to F7 of `evidence/W09/0212-review.md`:

- A `fmt` call with a file it cannot read or lex writes no file, and that file is named.
- `gikh lexicon --add` does not write a dictionary entry the tool refuses (D-0160 item 4); the refusal says what to do.
- Comments (`acceptedByTheBuild`, `joinedNames(in:)`) and `docs/fmt-and-verify.md` no longer say the build refuses a non-final last letter; the docs state the rule of D-0164 item 4.
- The docs say what `to-hybrid` accepts and that a write error can leave some files written.

## Notes

D-0165 item 5.
