# Task 0223: proposed lock change (one file)

Apply: `jj`/`git apply evidence/W10/0223-proposed-lock-change/0223-repin.patch`, then relock under a reviewed
DECISIONS.md entry (`python3 -I scripts/testlock.py relock D-NNNN Tests/Fixtures/W08/apps/viewer/sources.sha256`).

| File | Why | Old → new |
|---|---|---|
| `Tests/Fixtures/W08/apps/viewer/sources.sha256` (W08.1 golden) | the viewer original was edited once (task 0223, `evidence/W10/0223/original-edit.patch`): three of its pinned files changed | `Harness/main.swift` 3955a990…a5cae79b → e201b7d3…aa86a5173; `Sources/PaneViews.swift` 1b1bc4d0…28904832 → 72de4af7…0f8735698; `Sources/SourceTextView.swift` 9408ceb9…31e333 → 26f38192…aefd8353 |

Manifest entry `Tests/tests.lock` for that file: e91b31ac247e054ca524a99b4dad730ecc4431b9f18285e4be779d14dcdbee55 →
69d504f938a01514cade5f2160f98793496c8a85305bf0b94295a56a7cd1a692.

Not changed, checked: `scan.table.txt`, `scan.yaml`, `scan.diff` (no symbol added or dropped: the colour edit swaps
two symbols already used, `systemRed` and `systemOrange`; the other edits change a number and a string literal);
`scripts/examples/known-differences/viewer.txt` (no line moved: every edit replaces a line by one line; its entries
are at FileTree, SourceDocument and SourceTextView:72/79/81, all unchanged); no check script or self-test.
