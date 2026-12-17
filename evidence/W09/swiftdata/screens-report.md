# W09d.9 (swiftdata): step tuning at the first GUI run

Run on 2026-12-16 (screen unlocked, GUI lock taken for each probe and run). `screens.tsv` is not locked; the changes are committed normally.
How the rows were probed: the Yiddish app built as check-8 builds it, launched with `--in-memory`, its accessibility tree listed with a scratch tool (titles, values, descriptions, positions), each step tried by hand with `scripts/examples/ui/ui.swift`. The English original (`.mode-a/swiftdata`, read-only; a copy of its built `Library.app` was run) was driven the same way for rows 4 and 13.

## Per row

| row | cause | result |
|---|---|---|
| 04 filter-tag | DEFECT, same in the English original (not a Yiddish-build defect). A click or the arrow keys on a tag row selects nothing; the filter stays as it was. `click-row קלאַסיק` finds the right row (its text carries the tag name as description, the count as value) and clicks it; the click is simply ignored by the app. Cause (confirmed by a rebuilt scratch copy of the English source): the sidebar row is `row(for: .taggedWith(name)).badge(count)`, and `row` applies `.tag(filter)` inside; `.badge` after `.tag` makes the row lose its tag. With `.tag(...)` applied after `.badge(...)` the same click filters correctly (title `קלאַסיק`, 4 books). The Yiddish source has the same order (`ContentView.gikh`: `שורה(פֿאַר: .עטיקעטירט־מיט(עטיקעט.נאָמען)).אָפּצײכן(...)`). | Step left as it is; the row keeps failing ("equals the previous one"). Evidence pair: `defect-tag-row/yiddish-click-tag-no-effect.png`, `english-click-tag-no-effect.png`; the fixed English scratch build: `english-with-tag-after-badge-works.png`. The fix is in the app source (put the tag modifier after the badge), outside this lane. |
| 05 search-query | `key cmd+f` does not focus the search field; a click on the field does (toolbar search field, in the window at about x 95..422, y 7..45). Also, with the filter left on "לאַנגע ביכער" by row 3, the search `אָסטין` finds nothing, because the predicate of the favorites, long-books and tag filters matches the title only, the all-books filter title and author (same in the English source, `LibraryFilter.swift`; not a Yiddish defect). | `click-row אַלע ביכער ; click-at 250,26 ; type אָסטין` (two books shown). |
| 06 search-empty | same: the field needs a click first. | `click-at 250,26 ; key cmd+a ; type zzz` (empty-search view). |
| 07 sort-order | the sort picker is a menu-style pop-up button in the toolbar with no title (value `טיטל`, description `chevron.popup`, as in the English app); `click-button סאָרטירן לויט` cannot find it. Clicking it opens a menu whose items are found by `click-button`. Also the search from row 6 had to be cleared. | `click-at 250,26 ; key cmd+a ; key delete ; click-at 553,26 ; click-button צאָל זײַטן ; wait 1` (all five books, page count descending, picker shows `צאָל זײַטן`). |

SCREENS.md quotes no step text, so it is unchanged.

## Findings outside the four rows (no change made)

- Rows 11 (undo-delete) and 13 (delete-key): the screenshots are byte-identical to row 2. Pressing the delete key in the list does nothing, in the Yiddish app and in the English one (book count stays 5 and no sheet appears; tried by hand in both). Row 11 is delete then undo, so it looks the same either way; row 13 does not show a deletion. The check still passes them because it compares only with the previous screenshot. Not investigated further (the `key delete` step may need another key code or focus; a tool matter).
- Row 8 shows 6 books in the footer: the app inserts the new book into the store when the sheet opens (the source does the same in English).

## Runs of `W09d.9`

Run 1 (before the fixes, in the first round of the lane): 9 of 13 rows. Run a1 after fixing rows 5, 6, 7: 1 missing (row 4). Run a2 after also adding the `click-row אַלע ביכער` to row 5: 1 missing (row 4). The check cannot pass while row 4 is a defect of the app; no further runs.

## Screenshots

`evidence/W09/swiftdata/screens/`: the 12 of run a2 (all rows but 04), every one looked at: each shows only the app's window (sheets and dialogs of the app's own); no file panel, desktop, other app or notification. Row 04 has none (see above). The log: `screens.log`.

## Remaining

- Fix the tag order in `ContentView.gikh` (and, for the English original, the Mode A source); then rerun `W09d.9` (row 4's step `click-row קלאַסיק` should then work as it is) and copy `04-filter-tag.png` after looking at it.
- Optional: rows 11 and 13 (delete key), see above.
