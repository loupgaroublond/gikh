+++
id = "0231"
title = "Generator: deprecated getters, a record of dropped setters, one Clang item per module"
status = "open"
waypoint = "W12"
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

Findings F1 to F3 of `evidence/W10/0222-review.md`:

- The rule for deprecated or unavailable accessors says what it does (setters only, or getters too), in the code's comment and in `docs/bibliotek-generator.md` §7.3.
- A setter the generator did not forward is recorded where a user can find it (the manifest, `--coverage` or the fallback report), so a Yiddish program that sets such a property gets a reason, not only a compiler error.
- Two Clang items for one module in `bibliotek/config.yaml` are refused, or get distinct labels.

## Notes

D-0174 item 5.
