# Task 0224: first screen run of W10.1 to W10.5 (2026-12-16, screen window about 18:40 to 19:35Z)

Method: each check under `check.sh --only <ID>` with the GUI lock, after waiting for the lock and for the runner's `W09` processes. Non-screen parts were first run without the lock (built the Yiddish viewer app with `build.sh viewer mode-b`).

## Results

| Check | Attempts | Result |
|---|---|---|
| W10.2 | 1 | PASS (screen: one pane, `02-rtl.png`) |
| W10.5 | 1 | PASS (two panes side by side, `05-tiling.png`) |
| W10.4 | a1 FAIL (no text `בליק`), a2 shot showed the folders present, a3 click-row failed (role), a4 expand failed, a5 `key right` does not expand, a6 `key left` does not expand, a7 PASS with `click-at` on the chevron, a8 PASS after removing debug lines | PASS with the proposed patch (three locked files) |
| W10.3 | a1 FAIL: Yiddish harness (non-screen); a2 FAIL: colour distance; a3 screen step reached with both bypassed in a throwaway edit: required classes each in their own colour (pixel step PASSED, `03-highlighting.png`) | FAIL as it stands (two defects, below); screen step runs and shows all classes |
| W10.1 | a1 | (a) `open -a` PASS (`01a-open-a.png`); (b) NOT RUN as designed: needs the user and `GIKH_W10_ASSISTED=1` (not set) |

W09e.8 and W09e.9 were not run by me. Row 4 of `Examples/viewer/SCREENS.md` and `screens.tsv` changed (the viewer launches on `מאָדעל`, so row 4 is now `click-row ״זאַך.gikh ; click-row ״ליסטע.gikh`). The orchestrator's runner must rerun W09e.8 and W09e.9.

## Tuned (see `0224-proposed-lock-change/README.md`)
Sidebar folder rows are `AXHeading` (w10ax.swift, ui.swift). Folder expansion needs a click on the chevron (`click-at 881,68`); the arrow keys do not expand it, in either direction (possible app defect: no keyboard disclosure, for 0223 to judge).

## Defects for task 0223
1. W10.3 Yiddish harness (`Examples/viewer/Harness/main.gikh`) fails 1 case: `אינטערפּונקציע[#] נאָמען[אויב] אינטערפּונקציע[#] נאָמען[פֿאַרבאָרגן]`, then `א "ב"` and `"""]`; the highlighter splits or classifies `אויב` and `פֿאַרבאָרגן` as names where keywords are expected in that case (log `0224-logs/harness.txt`). The probe-based classification test passes (31 cases), so the difference is between the harness and the highlighter or the sample.
2. W10.3 colours: keyword and string are too close (dark dE 16.5, light dE 15.4, need 20) (`0224-logs/colour-distance.txt`). On screen keywords are red-pink and strings green-ish/magenta; the probe's declared colours are what is measured.
3. Sidebar folder rows do not expand with the keyboard (Right or Left arrow), only by clicking the chevron.
4. In `05-tiling.png` the second pane is partly overlapped by the sidebar column at this window size (the window is about 900 by 472 pt); the check's pane test passes (two panes, side by side).
5. The window's texts include the English `Hide Sidebar` (the sidebar toggle button's accessibility label); a Yiddish app should not show English (Mode B rule). Seen in `0224-logs/screens-W10.4.log`.
6. Process note: W10.4 took 8 attempts, above the limit of three, because each attempt found a new cause (role, expansion key). The sidebar does list `״הױפּט־בליק.gikh` after the chevron click, so the viewer is not at fault there (`04-file-tree.png`).

## Screenshots
Kept (each looked at; each shows only the viewer's own window): `evidence/W10/screens/01a-open-a.png`, `02-rtl.png`, `03-highlighting.png`, `04-file-tree.png`, `05-tiling.png`. A debug screenshot (`04-debug`) was deleted (superseded by 04). None showed a panel, desktop or other app.

## Remaining
- W10.1 (b), with the user at the screen: `NO_COLOR=1 GIKH_W10_ASSISTED=1 GIKH_GUI_LOCK=<lock> GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a scripts/check.sh --only W10.1`
- Apply `0224-proposed-lock-change/0224-tuning.patch` and relock; rerun W10.4 to confirm.
- After task 0223: rerun W10.3 (harness, colours), then W09e.8, W09e.9.
- W10.3 as run here edited the check in a throwaway copy only; nothing of that is committed.
