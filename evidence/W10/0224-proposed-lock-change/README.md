# Proposed change to locked W10 files (task 0224)

Apply with `git apply evidence/W10/0224-proposed-lock-change/0224-tuning.patch`, then relock. The patch is NOT applied in the tree (the files are in `Tests/tests.lock`). It was run as a working-copy edit in the GUI window of 2026-12-16 and then restored.

| File | Change | Why only a screen settled it |
|---|---|---|
| `scripts/examples/ui/w10ax.swift` | `texts` also reads `AXHeading` | The sidebar renders folder rows (`בליק`, `מאָדעל`) as `AXHeading` elements, not static text, cell or row. Before the change `texts_hold "$FOLDER"` of W10.4 never saw the folder. |
| `scripts/examples/ui/ui.swift` | `rowRoles` gains `AXHeading` | `click-row בליק` found nothing for the same reason. |
| `scripts/examples/check-w10.sh` (W10.4) | `ui_do key right` becomes `ui_do click-at "881,68"` | The `key right` (and `key left`, tried as RTL mirror) leave the folder collapsed; the screen shows the selected folder row unchanged. The chevron of the first sidebar row is at (881, 68) in window points (screenshot pixel 1763,137 at 2x). The next step still requires `״הױפּט־בליק.gikh` to be found and selected, so the check still proves the folder expanded. |

No assertion was weakened: no tolerance widened, no step removed. W10.4's `texts_hold` of folder and top file, the click on the inner file, `texts_hold` of the inner file and the screenshot all stay. The `AXHeading` additions only widen where the helper looks for a text the check already demands.

Not in the patch (defects of the app or of locked content, see `evidence/W10/0224-report.md`): W10.3's Yiddish harness failure and the keyword/string colour distance (dE 16.5 dark, 15.4 light, below 20). Both are non-screen steps that end W10.3 before its screen step; to run the screen step they were bypassed in a throwaway working-copy edit only.

Added by the review (`evidence/W10/gui-lock-changes-review.md`): the point is the triangle of the viewer's default 900×472 window (no saved frame). If the app's default size or sidebar width changes, the click misses and W10.4 fails at `click-row ״הױפּט־בליק.gikh` (shown by the review's negative controls); retune it then.
