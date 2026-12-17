# Task 0224 (tag row): report

## The edit
English original `.mode-a/swiftdata/Sources/ContentView.swift:24` (patch `original-edit.patch`; backup of the whole original in
the lane's scratch `tsdtag/mode-a-swiftdata-backup/`; the only file that differs from it is ContentView.swift):

```
-    row(for: .taggedWith(tag.name)).badge(tag.books.count)
+    row(for: .taggedWith(tag.name)).badge(tag.books.count).tag(LibraryFilter.taggedWith(tag.name))
```

## Regenerated
`gikh to-yiddish .mode-a/swiftdata/Sources --project <copy of Examples/swiftdata/לעקסיקאן.yaml> --module Library`, then `gikh fmt`:
10 files, 0 names stay English, no untranslated word, the dictionary copy unchanged. Only `Examples/swiftdata/Sources/ContentView.gikh`
line 24 differs from the committed file (`…אָפּצײכן(עטיקעט.ביכער.צאָל).עטיקעט(״ביכערײַ־פֿילטרירן.עטיקעטירט־מיט(עטיקעט.נאָמען))`).

## Pins
- Updated and committed: `Examples/swiftdata/mode-a.sha256`, `evidence/W09/swiftdata/mode-a-sources.sha256` (equal): ContentView.swift
  e165f790... -> c21f18a8...
- Locked, proposed only: three files under `Tests/Fixtures/W08/apps/swiftdata/` (sources.sha256, scan.table.txt, scan.yaml), see
  `proposed-lock-change/`.

## Checks (foreground, 15-minute process-group wrapper, NO_COLOR=1, GIKH_MODE_A_DIR set, proposed lock change applied in the working copy)
LOCK, LOCK-PINNED and LOCK-AFTER fail in every run, as expected (locked files changed without a manifest update, uncommitted).

| Check | Line |
|---|---|
| W08.1 | PASS gikh scan on the Mode A source of each of the five example apps prints the pinned table, yaml and diff goldens byte for byte, and the yaml loads as a selection (needs all three locked files above; with only sources.sha256 it FAILed on the table, then on the yaml: uses 5 -> 6) |
| W09d.3 | PASS gikh to-english of Examples/swiftdata reproduces the Mode A originals byte for byte (mode-a.sha256), and to-yiddish plus fmt of that gives the committed .gikh files back |
| W09d.7 | PASS xcodebuild with warnings as errors builds the Yiddish .app from Examples/swiftdata's .gikh files, and the generated Mode C is gikh to-hybrid's |
| W09d.10 | PASS every English fallback in Examples/swiftdata's Mode C is reported by class and task, none is hidden, none is untranslated, and PROGRESS.md records the counts |
| W09d.11 | PASS every reference in Examples/swiftdata's Mode C reaches the declaration that the same line of Mode A reaches … except the lines its reviewed known-differences list names exactly (task 0184) |
| W09d.12 | PASS every protocol requirement of Examples/swiftdata is witnessed in Mode C by the declaration that witnesses it in Mode A, never by a protocol extension's default |
| W09d.2 (GIKH_REBUILD=1), W09d.8, W09d.9 | NOT RUN: the screen was locked (`CGSSessionScreenIsLocked` 1) when the GUI part began; no workaround |

## Screenshots
None taken. `evidence/W09/swiftdata/screens/` still holds the 12 of the earlier run (no `04-filter-tag.png`).

## What remains (screen unlocked, GUI lock free, no other W09/W10 check running; proposed lock change applied in the working copy)
```
NO_COLOR=1 GIKH_GUI_LOCK=<lock> GIKH_MODE_A_DIR=<main>/.mode-a GIKH_REBUILD=1 scripts/check.sh --only W09d.2
… --only W09d.8
… --only W09d.9     (twice in a row; row 4's `click-row קלאַסיק` should now filter; copy the 13 PNGs of the last passing run into evidence/W09/swiftdata/screens/ and look at 04-filter-tag.png)
```
W09d.2's evidence (build logs, `mode-a-main.png`) still shows the pre-edit original until that run.
