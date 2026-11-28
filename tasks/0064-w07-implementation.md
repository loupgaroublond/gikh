+++
id = "0064"
title = "W07 implementation: the generator, modules, manifest, dictionaries 2 and 5, SDK diff"
status = "open"
waypoint = "W07"
kind = "feature"
priority = 1
owner = ""
depends_on = ["0063","0046"]
created = 2026-11-28T22:29:02Z
updated = 2026-11-28T22:29:02Z
evidence = []
closed_reason = ""
+++

Implement `docs/bibliotek-generator.md` against the locked tests; make the changes to existing files
listed in `evidence/W07/design-report.md` section 1; create one `fallback` task per fallback class of
its section 5.

## Acceptance criteria

- Every W07 locked test passes; the generated library builds warning-free; regeneration is byte-identical.
