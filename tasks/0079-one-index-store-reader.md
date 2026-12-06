+++
id = "0079"
title = "One index-store reader for W06 and W08"
status = "review"
waypoint = "W06"
kind = "chore"
priority = 1
owner = "impl-w06 (opus), as part of task 0087"
depends_on = []
created = 2026-11-29T01:59:10Z
updated = 2026-12-06T20:45:00Z
evidence = []
closed_reason = ""
+++

The W06 and W08 designs were written in parallel and each specifies a reader of the compiler's index
store through the toolchain's `libIndexStore.dylib` and a small C target `CIndexStore`: W06's
`CompilerIndex` (`Sources/GikhCore/CompilerIndex.swift`) and W08's `IndexStoreReader`
(`Sources/GikhCore/SymbolResolution.swift`). Both skeletons declared a type `IndexOccurrence`, which
broke the build when both were merged; W06's was renamed `CompilerIndexOccurrence` to restore it.

## Acceptance criteria

- One `CIndexStore` target and one low-level reader, implemented with W06 (which comes first); W08's
  design and held tests are adjusted by their authors to use it before they are locked; the two
  occurrence types are merged or the reason for keeping two is recorded.

2026-12-06T20:45:00Z: status corrected. One `CIndexStore` target and one reader (`Sources/GikhCore/IndexStoreLibrary.swift`, `CompilerIndex.swift`) exist and W06 and W08 are tagged. Not verified: whether the two occurrence types were merged or the reason for keeping two was recorded. That one point is to be checked before this closes.
