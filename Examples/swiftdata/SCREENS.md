# Screens and features for later screenshots (W09d.9)

The app is `Library.app` in Mode A and `״ביכערײַ.app` in Mode B. `screens.tsv` holds the steps of each row (the sheet and dialog rows 8, 9, 10 and 12 are flagged, D-0095).

Launch with `--in-memory` (or `LIBRARY_IN_MEMORY=1`) for a deterministic store seeded with 5 books, 4 authors and 5 tags.

| # | Screen or feature | How to reach it |
|---|---|---|
| 1 | Main window, three columns, nothing selected (`ContentUnavailableView` in the detail) | Launch |
| 2 | Book detail (form with facts, status, tags) | Click a book in the middle list |
| 3 | Sidebar filter: באַליבטע, לאַנגע ביכער (Favorites, Long Books) | Click the row in the sidebar |
| 4 | Sidebar filter by tag | Click a tag under עטיקעטן (Tags) (the count badge shows the to-many relationship) |
| 5 | Dynamic search query | Type in the search field, for example `אָסטין` or `הונט` |
| 6 | Empty search result (`ContentUnavailableView.search`) | Search for `zzz` |
| 7 | Sort order | Toolbar sort picker: טיטל, צאָל זײַטן (Title, Page Count) |
| 8 | New book editor sheet | Toolbar plus button |
| 9 | Edit book sheet (Form, pickers, steppers, date picker, tag toggles) | Select a book, toolbar pencil button |
| 10 | Delete confirmation dialog | Select a book, toolbar trash button |
| 11 | Undo of a delete | After a delete, Edit menu, Undo |
| 12 | Library summary sheet (`fetchCount`, `fetchLimit`) | Toolbar chart button |
| 13 | Swipe or key delete in the list (`onDelete`) | Select a row and press the delete key |
