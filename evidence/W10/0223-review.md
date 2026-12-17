# Task 0223 review: the viewer original's edit and the re-pin patch (2026-12-16)

Reviewer: independent (claude-sonnet-5-5). Reviewed change yyvvtzvv (edit) and rmxvmolk (report); the working copy t0227 at `jj new rmxvmolk`.

## Findings

1. **The edit equals the patch.** `diff -ruN` of the lane's backup against the live `.mode-a/viewer` touches exactly four files (Harness/main.swift, Resources/Keywords.txt, Sources/PaneViews.swift, Sources/SourceTextView.swift). The set of changed lines equals `original-edit.patch`'s (sorted +/- lines compared, identical). Minimum width 260 to 120; string and number colours swapped; the harness case; Keywords.txt. Keywords.txt is byte-identical to `Examples/viewer/Resources/Keywords.txt` and `make-keywords.py --check` says current (115 words). Nothing else differs.
2. **Harness spelling is test-data repair, not a hidden miss.** `lexicon/canonical.yaml` gives `if` as `אױב` (U+05F1 ligature) with `variants: [אויב]`; the generated `CompiledKeywordTable` has `#if` as `#אױב`. The harness case and token are now exactly that, and the list holds only canonical spellings (no two-vav form anywhere in it). The old English harness passed only on its stale list; that is now fixed at both sources. Follow-up F1: the old two-vav spellings are lexicon variants (accepted as input by the transpiler) but the highlighter does not colour them as keywords, since the list is canonical-only. Not a regression (Mode B is written in the canonical spelling), not blocking.
3. **Colours.** W10.3's non-screen steps pass on the tree: classification 31 cases, negative control, Yiddish harness 14 cases and 4 samples, 105 probe tokens, "every required pair of class colours is at least ΔE 20 apart, in both appearances", Keywords.txt bundled. The check's threshold is ΔE 20 (the report's "25 asked" is a misquote, follow-up F2). I recomputed with the check's own formula the pair that was failing: keyword/string 55.4 light, 57.5 dark, as reported. The per-pair lines are not kept in the check log, so the other pairs are judged by the check's pass line, not by my numbers (F3: the check could keep them in its log).
4. **Re-pin.** For all three files, sha256 on disk equals the new value in `Examples/viewer/mode-a.sha256`, `evidence/W09/viewer/mode-a-sources.sha256` (the two files are identical) and `0223-repin.patch` (Harness e201b7d3…, PaneViews 72de4af7…, SourceTextView 26f38192…). The patch changes three lines of `Tests/Fixtures/W08/apps/viewer/sources.sha256` (numstat 3/3), nothing else. Applied in the working copy, then `jj restore Tests scripts`.
5. **Yiddish viewer.** `jj diff` of Sources, Harness and screens.tsv shows only the harness line, the width 260 to 120, the two colour symbols, and row 5 gaining one more add-pane + select step. `screens_rows.py` accepts the file (rc 0, 5 rows). SCREENS.md gains the known-limits section of D-0180.
6. **Commit hygiene.** Neither change of the lane touches `Tests/` or `scripts/`; the re-pin is only a proposed patch.

## Runs (foreground, process-group wrapper, NO_COLOR=1, mode-a dir set, re-pin applied)

| Check | Own line | LOCK lines |
|---|---|---|
| W10.3 (no re-pin, no screen) | non-screen steps PASS; screen step NOT RUN (no GUI lock) | FAIL (history problem of commit 79c82660a) |
| W08.1 | PASS | FAIL (uncommitted re-pin; 4 problems) |
| W09e.3 | PASS | FAIL (same) |
| W09e.7 | PASS | FAIL (same) |
| W09e.10 | PASS | FAIL (same) |
| W09e.11 | PASS | FAIL (same) |
| W09e.12 | PASS | FAIL (same) |

No window was launched. Nothing left running.

## Follow-ups

- F1 highlighter does not colour lexicon variants (two-vav spellings).
- F2 the report quotes 25 for the colour threshold; the check uses 20.
- F3 W10.3 does not log its per-pair distances.
- F4 W09e.2's evidence (build logs, screenshot) still shows the pre-edit original until the unlocked-screen run the report lists.

VERDICT (edit of the original and the regenerated Yiddish viewer): APPROVE
VERDICT (re-pin patch): APPROVE
