+++
id = "0154"
title = "W09a.8: one help line of the Yiddish cli wraps at another place than the English one"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T05:35:00Z
updated = 2026-12-16T12:10:00Z
evidence = ["evidence/W09/0154-report.md", "evidence/W09/0154-review-2.md"]
closed_reason = "D-0169"
+++

## Acceptance criteria

The Yiddish cli runs its whole transcript (22 commands, the English transcript's exit codes,
W09a.9 passes). W09a.8 finds one place that is not a derived name: in
`$ טעקסט־געצײַג פֿאַרוואַנדלען --help`, line 7, the argument's help text is wrapped after
`נידעריקער, טיטל,` in the English build and after `נידעריקער,` in the Yiddish one. ArgumentParser
wraps help by column, and the derived names before the text have another length.

- Decide: the comparison in the locked `scripts/examples/transcript_names.py` joins wrapped help
  lines before comparing (a lock change with its reasoning), or the original's help text is
  shortened so that neither build wraps there (an edit of `.mode-a/cli` as under D-0102, then
  convert again and redo the cli's English evidence). Prefer the one that does not weaken the
  check.
- W09a.8 passes.
