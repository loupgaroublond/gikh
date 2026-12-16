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
