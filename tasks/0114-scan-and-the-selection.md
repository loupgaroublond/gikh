+++
id = "0114"
title = "gikh scan and the selection: the enclosing-types flag, the Harness, C math functions, symbols that need no rename"
status = "open"
waypoint = "W09"
kind = "feature"
priority = 1
owner = ""
depends_on = ["0109"]
created = 2026-11-30T06:20:00Z
updated = 2026-11-30T06:20:00Z
evidence = ["evidence/W08/implementation-report.md"]
closed_reason = ""
+++

From the W08 implementation report §7 and §9; rule in D-0069 (tentative).

## Acceptance criteria

- Tests first: `gikh scan --format yaml --enclosing-types` adds every ancestor type of a used
  member, in selectable groups only; the default output is unchanged.
- The 31 types the flag proposes over the five apps are reviewed one by one: selected (with
  words from the translator) or recorded as not needed, with the reason.
- `viewer/Harness/main.swift` is scanned (its own build that writes an index, or an Xcode
  target), so `CommandLine` and `FileManager.DirectoryEnumerator` keep their wrappers for a reason
  the scan can see.
- A recorded decision on `sin` and the other C math functions: a configured group for Darwin, or
  a mapping to the CoreGraphics group.
- The generator classifies `SwiftUI.App init()` and `SwiftUI.DismissAction callAsFunction()` as
  needing no rename, so the scan's diff against the selection can be empty.
- The stale selection item `Foundation FileHandle` is removed or justified.
- From the W08 handover (finding for W09): the cli app's `static let configuration` is translated
  to a Yiddish name, so the app silently uses ArgumentParser's default configuration; A→B must
  not rename a member that satisfies a protocol requirement of an unwrapped protocol, or the
  audit must report it.
- From the W05 full check run of 2026-11-30: check W04.5 does not keep the xcodebuild output when
  its xcodebuild step fails, so a failure cannot be diagnosed afterwards (a locked script: a
  reviewed lock change).

- From the regeneration of 2026-11-30: `Foundation.NSRange init(_:in:)` cannot be selected. `gikh bridge` refuses it as "in no interface": `NSRange` is a typealias and the initializer is declared on the underscored `_NSRange`. It needs a generator or selection rule (alias namespaces, or underscored types), not a word. D-0069 item 4 asked for it; until this is settled the apps' use of it stays a fallback.
