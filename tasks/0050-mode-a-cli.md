+++
id = "0050"
title = "Example 1 (CLI tool): the English original, built and run"
status = "done"
waypoint = "W09a"
kind = "feature"
priority = 1
owner = "app-a-cli (sonnet)"
depends_on = []
created = 2026-11-28T20:51:16Z
updated = 2026-11-28T20:57:50Z
evidence = ["evidence/W09/mode-a-cli-report.md", "evidence/W09/cli/transcript.txt", "evidence/W09/cli/mode-a-run-transcript.log", "evidence/W09/cli/SYMBOLS.md", "evidence/W09/cli/CHECKLIST.md"]
closed_reason = "texttool: 564 lines, six subcommands; builds with zero warnings; the 15-command transcript matches (orchestrator re-ran it)"
+++

W09 process step 1, done ahead: the Mode A original under `.mode-a/cli/` (gitignored), with its
checklist, symbol list and word list. The symbol list is the provisional list W07.5 needs.

## Acceptance criteria

- Builds with warnings as errors; the scripted transcript matches; `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md`.
