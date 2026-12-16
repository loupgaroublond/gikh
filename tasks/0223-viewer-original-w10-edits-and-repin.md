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

Lane: the app integrator, after 0224 and 0222.

## Acceptance criteria

- W10.3 passes its colour-distance step (`colour-distance.txt`) and, in the GUI queue, its pixel step.
- W08.1, W09e.1–W09e.7 and W09e.10–W09e.12 pass on the new head; W09e.8 and W09e.9 pass in the GUI queue.
