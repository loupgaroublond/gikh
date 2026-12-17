# Proposed lock change (task 0224): three files under Tests/Fixtures/W08/apps/swiftdata/

The English original's `ContentView.swift` changed (tag modifier after the badge), so the W08.1 goldens of swiftdata change:

| File | Change |
|---|---|
| `sources.sha256` | `Sources/ContentView.swift` e165f79015b24a6d672da5196e00dba6a0c6f3f7a20106e77559375ac375bc9b -> c21f18a8908a933a529cdf7527e52cfe30c7faf827ba139cef95aa016fe3f85b |
| `scan.table.txt` | row `SwiftUI.View tag(_:includeOptional:)`: uses 5 -> 6 |
| `scan.yaml` | the same symbol's comment: `uses: 5` -> `uses: 6` |

`scan.diff` is unchanged. `tag-row-repin.patch` is `jj diff --git` of the directory (6 changed lines; apply with `git apply`).
Not committed under `Tests/` (locked); needs the orchestrator's reviewed lock change. With it applied in the working copy,
W08.1 passes byte for byte (the goldens are exactly what `gikh scan` prints of the edited original).
