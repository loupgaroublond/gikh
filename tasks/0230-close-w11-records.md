+++
id = "0230"
title = "Close W11: the tasks with nothing left done, the after reports and PROGRESS.md's before/after table recorded, W11.1 to W11.3 run"
status = "open"
waypoint = "W11"
kind = "chore"
priority = 2
owner = ""
depends_on = ["0227", "0228", "0229"]
created = 2026-12-16T14:40:00Z
updated = 2026-12-16T14:40:00Z
evidence = []
closed_reason = ""
+++

1. **Done with evidence** (no English is written for them; `docs/w11-plan.md` Q5):
   0096 (`evidence/W11/0096-missing-words.txt`: `gikh bridge --missing-words`, empty), 0103
   (`evidence/W11/0103-keyword-word.txt`: the manifest has no `reason: keyword-word`), 0097
   (`evidence/W11/0097-foreach-range.txt`: a Mode B `״פֿאַר־יעדן(0..<3) { … }` built with `gikh compile`), and
   0107 if task 0228 found no compiler error (a Mode B unlabelled `״קנעפּל(…) { … }` built the same way).
2. Record the after reports: for each app, `GIKH_EVIDENCE_OUT=<outside> bash scripts/examples/check-10.sh <app>`,
   then copy `fallbacks.tsv` to `evidence/W11/after/<app>/fallbacks.tsv` with the workspace prefix removed (paths
   from `Examples/` on, as in `evidence/W11/baseline/`).
3. Paste the table W11.2 prints into PROGRESS.md between `<!-- W11-fallbacks:begin -->` and
   `<!-- W11-fallbacks:end -->` (a section "W11: English names before and after").
4. Run W11.1, W11.2 and W11.3 (W11.3 with `GIKH_W11_3_LOG` from a full run at the same commit, the screen
   unlocked if it can be); save the logs under `evidence/W11/`.

## Acceptance criteria

- W11.1 and W11.2 pass; W11.3 passes or fails only on GUI checks queued for the screen.

## Notes

Tasks 0214 and 0226 add English to Mode C; they are scheduled after W11's tag (question Q3).

## What remains to set for tasks 0098 and 0100 after task 0227 (from task 0229)

Evidence is ready in `evidence/W11/wontfix/0098/` and `evidence/W11/wontfix/0100/` (READMEs there). W11.1 does not look at report rows
for a `wontfix` task, so only the task files change, once 0227 has merged:

- `tasks/0098-fallback-macro.md`: `status = "wontfix"`; `closed_reason` = "task 0227 removed State, Observable, Model, Query (and the
  names `sort`, `cascade`, … only where it did); what remains is impossible: `@main` is an unknown attribute when Yiddish
  (compiler.txt), and SwiftData's Attribute, Relationship and Transient compile as Yiddish macro declarations but lose the
  constraint, the cascade rule and the transient exclusion (expansion.txt, run.txt; DIFFERENT: lines, D-0172 item 3)";
  `evidence` = `evidence/W11/wontfix/0098/{repro.swift, compiler.txt, repro-attribute.swift, expansion.txt, run-members.swift, run.txt}`.
- `tasks/0100-fallback-macro-argument.md`: `status = "wontfix"`; `closed_reason` = "the macro's name is task 0227's; a method inside
  the predicate is a compiler error (compiler.txt: function not supported in this predicate) and a property through its wrapper stops
  SwiftData's fetch (run.txt; DIFFERENT: lines, D-0172 item 3)"; `evidence` = `evidence/W11/wontfix/0100/{repro.swift, compiler.txt, run-properties.swift, run.txt}`.
- Re-run `bash evidence/W11/wontfix/run-0229.sh <scratch>` first if 0227 changed the wrapper modules, and diff against the recorded files.
- Write the D-entry that records the 0229 rulings (0168, 0099 wontfix on D-0172 item 3) if not yet written.

