# Task 0224 (tag row): report (in progress)

Edit of the English original `.mode-a/swiftdata/Sources/ContentView.swift:24`:
`.badge(tag.books.count)` followed by `.tag(LibraryFilter.taggedWith(tag.name))` (patch: `original-edit.patch`; backup of the
original in the lane's scratch). Yiddish `Examples/swiftdata/Sources/ContentView.gikh:24` regenerated with
`gikh to-yiddish <original>/Sources --project <copy of Examples/swiftdata/לעקסיקאן.yaml> --module Library` then `gikh fmt`
(0 names English, no untranslated word, dictionary copy unchanged); only that one line differs from the committed file.
Pins: `Examples/swiftdata/mode-a.sha256`, `evidence/W09/swiftdata/mode-a-sources.sha256` (equal), ContentView.swift
e165f790... -> c21f18a8...; locked `Tests/Fixtures/W08/apps/swiftdata/sources.sha256` proposed only
(`proposed-lock-change/`). Checks: to follow.
