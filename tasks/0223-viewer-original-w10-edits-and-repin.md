+++
id = "0223"
title = "Make the viewer original's W10 edits in one change and renew everything that pins the original, once"
status = "open"
waypoint = "W10"
kind = "feature"
priority = 1
owner = ""
depends_on = ["0222", "0224"]
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

W10.3 fails on colour distance: keywords (`systemPink`) and strings (`systemRed`) are ΔE 15.4 (light) and 16.5 (dark) apart; the check requires 20 (docs/w10-test-plan.md §1, Q-C). Change one of the two colours in `.mode-a/viewer/Sources/SourceTextView.swift` (`SourceStyle.color(for:)`) so that every required pair is at least ΔE 20 apart in both appearances, and make in the same change every other edit task 0224's GUI run found necessary. Select the new colour symbol (none of `systemBrown`, `systemBlue`, `systemIndigo`, `systemYellow`, `systemMint`, `systemCyan` is selected) with its word (a suggestion; only the user writes canonical words).

Then, once (docs/w10-test-plan.md §3.3): build and launch the original in English; convert (`gikh to-yiddish`, `gikh fmt`); renew W08.1's goldens (`scripts/w08-goldens.sh`), `Examples/viewer/mode-a.sha256`, W09e.2's evidence (`GIKH_REBUILD=1`, GUI, screenshot looked at), `CHECKLIST.md` lines, `scripts/examples/known-differences/viewer.txt` (re-reviewed), PROGRESS.md's fallbacks row if it changes. The locked files change through one lock change: one DECISIONS.md entry, one manifest commit, one independent review (the D-0166 and D-0168 route).

**Two more edits of the original, from task 0222** (`evidence/W10/0222-report.md` §6). With the library of
0222 the harness builds in Yiddish and fails one case, as the English original does on the same inputs:

1. `Harness/main.swift`, the case `"#אויב #פֿאַרבאָרגן"`: write `#אױב` (ligature) in both places on that line
   (the input string and the expected keyword token), as the respelled `Resources/Keywords.txt` writes it
   (spelling pass, a29b077d). Evidence: the English harness (`.mode-a/viewer`, `swiftc -swift-version 6`)
   prints `FAILURES: 1` on `Examples/viewer/Resources/Keywords.txt` (115 words, `#אױב`), the same line as
   the Yiddish harness (`FAIL אינטערפּונקציע[#] נאָמען[אויב] …`; `evidence/W10/0222-harness.txt`), and
   `ALL PASS (14 cases, 4 sample files)` only on the stale list below.
2. `.mode-a/viewer/Resources/Keywords.txt` is stale (114 words, two-vav spellings such as `#אויב`,
   `#אַנדערשאויב`, `וואַרטן`): replace it with the in-tree `Examples/viewer/Resources/Keywords.txt`
   (`Examples/viewer/tools/make-keywords.py`), so the original and its conversion read the same list.

Lane: the app integrator, after 0224 and 0222.

## Acceptance criteria

- W10.3 passes its colour-distance step (`colour-distance.txt`) and, in the GUI queue, its pixel step.
- W10.3's harness step passes: `Harness/main.gikh` prints `ALL PASS` (the two edits above, from task 0222).
- W08.1, W09e.1–W09e.7 and W09e.10–W09e.12 pass on the new head; W09e.8 and W09e.9 pass in the GUI queue.

2026-12-16: the edit also takes: the pane minimum width (task 0233: the original aborts at a third pane in a 900 pt window), the English "Hide Sidebar" label, folders that do not expand from the keyboard, and the sidebar covering part of the second pane (`evidence/W10/0224-report.md`).

2026-12-16, D-0180 (the example programs need not be perfect): the edit is cut to what a check or an abort needs: the pane minimum width (task 0233), the two harness keywords, the stale `Keywords.txt`, and the two colours if that is one line. Not in it any more, kept as known limits of the viewer: folders that do not expand from the keyboard, the sidebar covering part of the second pane, the English "Hide Sidebar" label.

2026-12-16: the edit is made, reviewed and merged (D-0185). Open until the screen runs pass: W09e.2 rebuilt, W09e.8, W09e.9, W10.2 to W10.5.
