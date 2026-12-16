+++
id = "0079"
title = "One index-store reader for W06 and W08"
status = "done"
waypoint = "W06"
kind = "chore"
priority = 1
owner = "impl-w06 (opus), as part of task 0087"
depends_on = []
created = 2026-11-29T01:59:10Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W06/implementation-report.md", "evidence/W08/tests-update-report.md"]
closed_reason = "D-0064 item 5: two public occurrence types over the one internal reader IndexStoreLibrary; the reason is recorded"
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

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: one `CIndexStore` target and one low-level reader; W08 adjusted to it; the two occurrence types merged or the reason for keeping two recorded. `Sources/CIndexStore` is the one target (referenced in Package.swift), `Sources/GikhCore/IndexStoreLibrary.swift` the one reader used by `CompilerIndex.swift` and `ToolingIndex.swift`; `evidence/W06/implementation-report.md:18` and `:232` (the one layer, W08's loader form). W08's tests were adjusted before the lock: `evidence/W08/tests-update-report.md:13`. The reason for two types: D-0064 item 5 ("`CompilerIndexOccurrence` and `IndexOccurrence` stay two public types over the one internal reader (`IndexStoreLibrary`)… task 0079's one reader is met at that level"); both types exist (`CompilerIndex.swift:20`, `SymbolResolution.swift:64`). Reviewed with W08: `evidence/W08/review.md:516`.
