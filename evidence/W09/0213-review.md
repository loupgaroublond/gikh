# Task 0213 review: the third round on task 0204

Reviewer: independent; wrote none of the code under review. Workspace `rev-0213`, on `rzrnnklm`.
Under review: held tests `nsuzkztr`, activation `tltkoouq`, implementation `rzrnnklm` (D-0159,
D-0161, D-0163 item 5). The two earlier reviews (`0204-review.md`, `0211-review.md`) are not
repeated. `<scratch>` below is a scratch directory outside the repository, deleted at the end.

Status: in progress.

## What I ran and what I only read

Ran: the tool of this change (`swift build --product gikh` in this workspace) and the tool of
`a387fab4` (its `Sources`, `Plugins`, `Tests/GikhCoreTests`, `Package.*`, `bibliotek`, `lexicon`
taken with `jj file show -r a387fab4` into scratch, built there); my own SwiftPM packages built
with `swift build` against this workspace's package by path (one Gikh, one English twin, 16
executable targets each) and once against the `a387fab4` copy; one Xcode project generated with
`xcodegen` and built with `xcodebuild` (no GUI); `to-hybrid`/`target-facts` probes; `cmp` of the
held tests; `testlock.py verify`; the mutation run; the whole `swift test`;
`swift build -Xswiftc -warnings-as-errors`; `gikh verify Examples`; the five apps against
`a387fab4`. Read only: the implementer's probes log and plugin-build record (not rerun as
written; my packages replace them).

## Point 1: R1 on the real build path

### SwiftPM (`swift build`, my packages)

Library `QqLib`: English `extension Array { public func drop(while test:) -> [String] {
["QqLib's own drop"] } }` and `public struct Box`, in the Gikh package as `QqLib.gikh`
(`gikh to-yiddish` of the English; its member is `drop(בשעת:)` in Mode C) plus a comment-only
`Anchor.swift`. Every executable target `v<x>`: `Run.gikh` (`gikh to-yiddish` of `func run() {
let xs = [3, 1, 2]; print(xs.drop(while: { $0 > 2 })) }`), `main.swift` calling it (`run()` in
English, `לױפֿן()` in the Gikh package: the name is Yiddish in Mode C, see G3), and the variant
below. Each target depends on `QqLib` (and `ביבליאָטעק` in the Gikh package).

| target | where the import is | English | Gikh (plugin) | facts (besides `declared`) | call in generated Run.swift |
|---|---|---|---|---|---|
| vtop | `Glue.swift`: `import QqLib` | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vsub | `Sub/Deep/Glue.swift` | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vifc | `#if canImport(QqLib)` / `import QqLib` / `#endif` | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vifelse | `#if os(Linux)` `import Foundation` `#else` `import QqLib` `#endif` | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vexp | `@_exported import QqLib` | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vscoped | `import struct QqLib.Box` | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vtestable | `@testable import QqLib` (debug build enables testing) | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vexcl | `Glue.swift` excluded (`exclude: ["Glue.swift"]`) | `[1, 2]` | `[1, 2]` | none | `drop(while:)` |
| vres | `Res/notes.txt` (`resources: [.copy("Res")]`) | `[1, 2]` | `[1, 2]` | none | `drop(while:)` |
| vresswift | `Res/Extra.swift` as a copied resource | `[1, 2]` | `[1, 2]` | none | `drop(while:)` |
| vmain | `main.swift`: `import QqLib` then the call of run | QqLib's | QqLib's | `unknown-import QqLib` | `drop(בשעת:)` |
| vnone | nowhere (control) | `[1, 2]` | `[1, 2]` | none | `drop(while:)` |
| vown | `Own.swift` declares its own `drop(while:)` (P4) | own | own | none | `drop(while:)` |

All 13: English output == built output. R1 is closed on the SwiftPM path for every form asked.

**Incremental build** (same `.build`, no clean, only `.swift` files touched, then `swift build`):
`vnone/main.swift` gains `import QqLib` (an existing `.swift` file changed): facts re-run, gain
`unknown-import QqLib`, call becomes `drop(בשעת:)`, prints QqLib's (= English). `vresswift` gains a
new `Glue.swift` with `import QqLib`: same. `vtop/Glue.swift` loses its import: the line goes,
the call is restored to `while`, prints `[1, 2]` (= English). No stale Mode C.

The plugin's declared inputs (`Plugins/GikhPlugin/GikhPlugin.swift:128-134`, read): the prepass
`gikh target-facts` has `inputFiles: inputs + swiftSources + fallbackFiles` (every `.gikh` file,
every `.swift` source file of the target, the fallback files) and `outputFiles: [stamp]`; each
per-file `transpile-for-build` has `inputFiles: [input, fallbacks?, stamp]` and
`outputFiles: [<stem>.swift]`. The stamp is written only when the facts change
(`writeFileIfChanged`), so a changed `.swift` file reruns the prepass, and a changed fact reruns
every per-file command. This is what the runs above show.

### Xcode (`xcodegen` + `xcodebuild`, my project)

Static library `QqLib` (`QqLib.gikh`, `Anchor.swift`), tool targets `xtop` (`Glue.swift`:
`import QqLib`), `xnone` (no import), `xexcl` (`Excl.swift`: `import QqLib`, excluded with
`EXCLUDED_SOURCE_FILE_NAMES: "*.gikh Excl.swift"`, the way the example apps exclude `.gikh`
files); each with `ביבליאָטעק` and `GikhPlugin`.

- `xtop`: facts `unknown-import QqLib`, prints QqLib's (= English). R1 closed on the Xcode path.
- `xnone`: prints `[1, 2]` (= English). Then `xnone/main.swift` gains `import QqLib`, `xcodebuild
  build` again without cleaning: the log shows `gikh target-facts` and `transpile-for-build
  Run.gikh` re-run for `xnone`, facts gain the line, prints QqLib's (= English). No stale Mode C.
- `xexcl`: see finding F2 (refused; English prints `[1, 2]`).

## Findings (most severe first)

### F1 (G3; outside §4.18, exists at `a387fab4`; size it, not a blocker of this chain): an English `.swift` file that calls a Gikh-written declaration by its English name and label silently reaches a library member

Reproduced on the real plugin path (SwiftPM), my package:

- `vg3` (across modules): `main.swift` = `import QqLib` / `func g3() { let xs = [3, 1, 2];
  print(xs.drop(while: { $0 > 2 })) }` / `g3()`; target has no `.gikh` file. English: `["QqLib's own
  drop"]`. Gikh package: **`[1, 2]`**. QqLib's member is `drop(בשעת:)` in Mode C; the English
  call names the standard library's `drop(while:)`.
- `vg3b` (ONE target): `Own.gikh` (`gikh to-yiddish` of `extension Array { func drop(while
  test:) -> [String] { ["own, in a .gikh file"] } }`) and `main.swift` = `print([3, 1,
  2].drop(while: { $0 > 2 }))`. English: `["own, in a .gikh file"]`. Gikh package: **`[1, 2]`**.
- `vg3c` (one target, no library homonym): `Greet.gikh` (`func greet(name: String)`, Mode C
  `greet(נאָמען:)`), `main.swift` = `greet(name: "x")`. Gikh package: compiler error `incorrect
  argument label in call (have 'name:', expected 'נאָמען:')`. Loud.
- Same package against the tool and plugin of `a387fab4`: `vg3` prints `[1, 2]`, `vg3b` prints
  `[1, 2]`. Independent of §4.18 and of the facts: no Gikh command touches the `.swift` file.

How wide: every English `.swift` caller (in the same target or in any client module) of a
declaration written in a `.gikh` file, whenever the English spelling of the call also resolves to
something else: a library member of the same name and labels (an own overload or "shadowing"
extension member such as `drop(while:)`, `sorted(by:)`, `contains(where:)`), a protocol
requirement's default implementation when the own type's implementation is renamed in Mode C
(an own `Collection` whose `count` or `description` is Yiddish in Mode C: the English caller gets
the default, or no conformance witness at all if the requirement is wrapped), a global function
of the same name. Otherwise the call is a compiler error (`vg3c`). It also means a mixed target
cannot call its own `.gikh` functions from `main.swift` by English name at all (my harness had to
write `לױפֿן()` in `main.swift`). `to-hybrid` over the same directory converts the `.swift` file
(A→B→C) and gets the right result (`vg3`: `drop(בשעת:)`; `vg3b`: own `drop(בשעת:)`); see point 2.

Options (not designed): (a) record it as a limit: a `.swift` file of a Gikh target, or a client
of a Gikh module, must be Mode C, not English (the plugin cannot tell English from Mode C, but a
check could warn when a `.swift` file in a target that has `.gikh` files is Mode A); (b) the
plugin converts English `.swift` files of a target that has `.gikh` files A→B→C as `to-hybrid`
does (changes what "a .swift file is compiled as it is" means, and choice 1 with it); (c) emit,
for every Gikh-declared member, an English-named forwarding alias (`@_disfavoredOverload` or
not) so that English callers reach it (doubles the API, conflicts with Mode B being Yiddish); (d)
for a module, a generated English interface. Across modules only (b) does not help, since the
client is another package. Needs a decision by the orchestrator/user; not caused by this chain.

### F2 (Xcode; loud, not silent): a `.swift` file excluded with `EXCLUDED_SOURCE_FILE_NAMES` counts

`xexcl` above: `XcodeTarget.inputFiles` still lists a file that `EXCLUDED_SOURCE_FILE_NAMES`
removes from compilation (this is the very mechanism by which the plugin sees the apps' `.gikh`
files), so the excluded `Excl.swift`'s `import QqLib` gave `unknown-import QqLib`, the rule
stood back, and `xcodebuild` refused: `Run.gikh:3:14: error: no exact matches in call to
instance method 'drop'`. The English program prints `[1, 2]`. The brief says an excluded file
must NOT count. On SwiftPM (`exclude:`) it does not count (vexcl). The direction of the error is
the safe one: counting an import that is not compiled can only keep a Yiddish label that then
names nothing visible, a refusal (the module is not imported anywhere else, or it would count
anyway). Can follow: `XcodeTarget` gives the plugin no build settings, so it cannot honour
`EXCLUDED_SOURCE_FILE_NAMES` itself; record it as a limit in §4.18/§9.1a (an excluded `.swift`
file's imports count under Xcode; the outcome is a refusal, never a different output). Not
pinned by any test.

### F3: `to-hybrid <dir>` / `target-facts <dir>` over a package directory: `Package.swift` switches the rule off for the target (loud)

Package `pk1` (`Package.swift` + `Sources/app/Run.gikh`, the call only, nothing imported):
`gikh target-facts pk1` writes `unknown-import PackageDescription`; `gikh to-hybrid pk1` gives
`print(xs.drop(בשעת: …))`, which the compiler refuses (no `drop(בשעת:)` exists). Over
`pk1/Sources` the label is restored. The same holds for any directory holding a test target
(`import XCTest`/`Testing`) or another target's `.swift` files. Not silent (an extra stand-back
can only keep a Yiddish label that names nothing; see F2), and `to-hybrid` over a package root
also converts `Package.swift` itself into Yiddish Mode C (before this change too), so a package
root was never a sensible input. The five example apps have no `Package.swift` and no `.swift`
file under `Sources`; `scripts/checks/W09.13.sh` and the W09x.7 checks pass `Examples/<app>/Sources`;
the plugin never sees `Package.swift` (not a source file of a target). So: nobody in this
repository is affected; a user running `to-hybrid <package root>` gets refusals for every
library-only call with a no-wrapper label. Can follow: skip `Package.swift` in directory
collection (as `.build` is skipped), or document "give the target's source directory".

(further findings and points 2 to 6 follow)
