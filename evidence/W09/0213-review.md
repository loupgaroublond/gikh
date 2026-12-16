# Task 0213 review: the third round on task 0204

Reviewer: independent; wrote none of the code under review. Workspace `rev-0213`, on `rzrnnklm`.
Under review: held tests `nsuzkztr`, activation `tltkoouq`, implementation `rzrnnklm` (D-0159,
D-0161, D-0163 item 5). The two earlier reviews (`0204-review.md`, `0211-review.md`) are not
repeated. `<scratch>` below is a scratch directory outside the repository, deleted at the end.

Status: complete.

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

### F4 (test gap; BLOCKS locking): the plugin's handing over of `.swift` files is pinned by nothing, and its removal is silent

Mutant M10 (the prepass loses `+ swiftSources.map(\.path)` in its arguments) and M11 (the
prepass's `inputFiles` lose `swiftSources`) survive the filtered suites, and no other test or
check reads `Plugins/GikhPlugin` for this (`grep`: the only test naming the plugin is
`W04_10_BaseNames`, about base names; the scripted checks W04.4, W04.10, W06.3, W06.4 build
packages with the plugin but none has an import in a `.swift` file). On my real package:
- M10: `vsub` (import in `Sub/Deep/Glue.swift`) prints **`[1, 2]`**, English prints QqLib's;
  facts lack the line. R1 is back, silently, with every test green.
- M11: `vres` built, then `main.swift` gains `import QqLib`, rebuilt without cleaning: prints
  **`[1, 2]`** (stale facts, no `unknown-import`); English prints QqLib's. After restoring the
  plugin the same rebuild prints QqLib's.
The T0213 tests pin `target-facts` given `.swift` files, not the plugin giving them. The fix of
R1 lives in four plugin lines that a later edit can drop with nothing turning red. A scripted
check (as W04.4 builds a package through the plugin) with a `.swift` import, plus an incremental
rebuild step, is needed before the chain is locked.

### F5 (test gap; BLOCKS locking): two survivors whose effect is silent

- M4 (`swiftImports` skips an `import` that has attributes: `@_exported`, `@testable`,
  `@preconcurrency`, `@_implementationOnly`): survives. On my package `vexp`
  (`@_exported import QqLib` in `Glue.swift`) prints **`[1, 2]`** with M4, QqLib's without.
  The held README says these forms are not covered; the code handles them, nothing pins it.
- M8 (`to-hybrid` gives a Mode A input's imports only, the original text, instead of the whole
  facts of its Mode B text: choice 2 undone): survives. `to-hybrid pgk/Sources/vown` (P4: own
  `drop(while:)` in a Mode A `Own.swift`, call in `Run.gikh`) gives `print(xs.drop(while: …))`
  beside `func drop(בשעת פּראָבע: …)`: the silent case of the implementer's probe P4 at base
  (`[1, 2]` instead of own). Choice 2 is a probe, not a test.

### F6 (minor, can follow): survivors whose effect is loud or nil

- M1 (`node.path.last` for `first`) and M2 (backticks not removed): only change the name written;
  any unknown name stands the rule back, so the effect is an extra stand-back (a refusal) for
  `import struct Foundation.URL` (writes `URL`) or ``import `Foundation` ``. Loud.
- M7 (`to-hybrid` ignores a Mode C input's imports): untested; effect silent only for a target
  given to `to-hybrid` with a Mode C `.swift` file that is the only importer of an unknown module.
  Rare (Mode C inputs come from Gikh itself); can follow with a test.
- M9 (the empty-facts guard without `swiftSources`): equivalent (with no `.gikh` and no Mode A
  input nothing is converted).

### F7 (doc, can follow)

§4.18 limit 4 and §9.1a should name F2 (Xcode's excluded files count) and F3 (a package root as
the directory). Choices 1 to 3 of the implementer and G3 (F1) are not in `DECISIONS.md` yet
(the implementer listed them "for DECISIONS.md"); the orchestrator records them.

## Point 2: the implementer's choices

1. **A `.swift` file gives imports only (plugin path).** Right. Reproduced on the real plugin path
   (`vown`): own `drop(while:)` in `Own.swift`, call in `Run.gikh`: facts have no line, the call
   is restored to `drop(while:)`, the program prints `["own, in a .swift file"]` = English. Its
   declarations keep their English labels in the compiled program, so the restored English label
   names them exactly as English does; making them stand the rule back would keep `בשעת`, which
   names nothing (refusal of a right program).
2. **`to-hybrid` converts Mode A inputs and takes their whole facts**, so the two paths describe
   different programs for a mixed directory. A program where they give different RUN results:
   `vg3b` (F1): `Own.gikh` declares `drop(while:)`, English `main.swift` calls it. `to-hybrid`
   converts `main.swift` (`print([3, 1, 2].drop(בשעת: …))`) and prints `["own, in a .gikh file"]`
   = English; the plugin compiles `main.swift` as it is and prints `[1, 2]`. Likewise `vg3`
   (`to-hybrid`: `xs.drop(בשעת: …)`, QqLib's; plugin: `[1, 2]`). `to-hybrid` is right; the
   plugin's result is F1, which predates the chain. I found no program where `to-hybrid` is wrong
   and the plugin right (P4 `vown`: both print own). The divergence is documented in §8.5 ("the
   two-step equivalence now holds when no input is in Mode A").
3. **`Package.swift` in a directory**: F3. It does switch the rule off (loudly: refusals) for
   anyone running `to-hybrid <package root>` or `target-facts <package root>`, and also for a
   directory holding test targets (`import XCTest`/`Testing`). The five example apps: no
   `Package.swift`, no `.swift` file under `Sources`, the scripts pass `Examples/<app>/Sources`;
   their outputs are unchanged (point 5). The plugin path never sees `Package.swift`.

## Point 3: G3 (F1)

Reproduced, independent of §4.18, present at `a387fab4` (plugin build against the `a387fab4`
copy: `vg3` and `vg3b` both print `[1, 2]`). Width: every English caller of a Gikh-declared API,
across modules AND within one target (a `.swift` file calling a function declared in a `.gikh`
file): silent when the English spelling also resolves to a library member (homonym overloads,
shadowing extension members, protocol default implementations), a compiler error otherwise
(`vg3c`: `incorrect argument label in call (have 'name:', expected 'נאָמען:')`; even a bare
`run()` fails, `run` is `לױפֿן` in Mode C). Options are listed under F1. Not a blocker of this
chain; a decision for the orchestrator and the user.

## Point 4: tests

- `cmp` of the three held files `Tests/Fixtures/T0213/held/*.swift.txt` with the active
  `Tests/GikhCoreTests/T0213*.swift`: identical (all three).
- Mutation run: each mutant applied by a script, `swift test --filter
  'T0213|T0211|T0204|T0205'` (57 tests in 7 suites, all pass unmutated: 174.7 s), then `jj restore
  Sources Plugins`; `jj diff --stat Sources Plugins` empty after each and at the end. No mutant
  failed to compile.

| mutant | where | change | result | tests that fail |
|---|---|---|---|---|
| M0 (control) | `TargetFacts.scan` | `for file in swiftFiles where false` | killed | the 4 `plugin*` tests of T0213_1 |
| M1 | `swiftImports` | `node.path.last` for `.first` | **survives** (loud effect, F6) | none |
| M2 | `swiftImports` | backticks kept | **survives** (loud effect, F6) | none |
| M3 | `swiftImports` | skip the children of every `#if` | killed | 4 `plugin*` |
| M4 | `swiftImports` | skip an `import` with attributes | **survives** (silent, F5) | none |
| M5 | `sourceInputs` | a directory gives `.gikh` files only | killed | 3 `pluginDirectory_*` |
| M6 | `sourceInputs` | a named `.swift` file dropped | killed | `pluginFileList_*` |
| M7 | `to-hybrid` facts | a Mode C input's imports ignored | **survives** (F6) | none |
| M8 | `to-hybrid` facts | a Mode A input gives imports only (choice 2 undone) | **survives** (silent, F5) | none |
| M9 | `to-hybrid` facts | empty-facts guard ignores `swiftSources` | survives (equivalent) | none |
| M10 | plugin | `.swift` files not in the prepass arguments | **survives** (silent, F4) | none |
| M11 | plugin | `.swift` files not in the prepass `inputFiles` | **survives** (silent on incremental build, F4) | none |
| M12 | `to-hybrid` facts | a Mode A input not scanned at all | killed | `toHybrid_anImportInASwiftFileIsSeen`, `toHybrid_theRuleStandsBack` |

- The plugin's handing over is pinned by nothing: F4.

## Point 5: regressions

- Whole `swift test` (foreground, 590 s limit): `✘ Test run with 1211 tests in 173 suites failed
  after 254.744 seconds with 76 issues.` 21 distinct failing tests, all in the suites
  `T0157_1..4`, `T0158_1..3` (red by design). Nothing else fails.
- `swift build -Xswiftc -warnings-as-errors`: `Build complete!`, 0 `warning:` lines (the build
  recompiled GikhCore, gikh and the wrapper modules).
- `gikh verify Examples`: `verified 47 files: no problems`.
- The five apps: `gikh to-hybrid Examples/<app>/Sources -o … --fallback-report …`, `gikh
  target-facts Examples/<app>/Sources`, with this tool and with the tool built from `a387fab4`:
  `diff -r` of Mode C, source maps, fallback reports, facts files and stderr: empty, all five.
  So the label rule restores no label in any example app.
- `gikh to-english Examples/<app>/Sources` == the main checkout's `.mode-a/<app>/Sources`
  (`diff -r` empty), all five.
- `python3 -I scripts/testlock.py verify`: only "file is not locked" lines (22 files of tasks
  0204/0205/0211/0213, the T0204 README listed twice) and the summary line; no locked file changed.

## Point 6: verdict on the whole 0204 chain

R1 is closed on the real build paths I tried (SwiftPM: 13 forms and three incremental edits;
Xcode: import, no import, incremental edit), the apps are unchanged, the regressions are clean.
What is not ready is the protection of that closure: the four plugin lines that close R1 and the
attributed-import and Mode A branches can each be removed with every test green and a silent
wrong program as the result.

**Blocking rule (orchestrator, after the run):** a finding blocks only if it affects the five
example apps or an ordinary program on the normal build path. Applied:

**Blocks:** nothing. The code under review gives English output or a compiler refusal in every
case I built. F4 and F5 are test gaps, not wrong output today. F1 does affect ordinary programs
(an English `.swift` file in a target or client of Gikh code), but it is identical at
`a387fab4` and this chain neither causes nor changes it. F2 and F3 are refusals, outside the
apps.

**Can follow as tasks (in this order):**
1. F4: a scripted check through `GikhPlugin` with the only unknown import in a `.swift` file,
   plus an incremental step (kills M10, M11). Do this before the chain's tests are locked; the R1
   fix otherwise rests on unpinned plugin lines.
2. F5: tests that kill M4 (`@_exported`/`@testable` import in a `.swift` file) and M8 (P4 through
   `to-hybrid`).
3. Choices 1 to 3 and F1 recorded in `DECISIONS.md`.
4. F1 (G3): its own decision and task (options under F1).
5. F2 as a documented limit; F3 (`Package.swift` skipped or documented); tests for M1, M2, M7.

Not run (skipped by the wrap-up order): nothing of the asked list was left unrun; the mutation
run is the 13 mutants above (no more were planned).

**For the user.** After three rounds the rule does one thing: a `.gikh` call of a library member
that has no Yiddish wrapper, with an argument label, in a target that imports only modules the
wrapper library knows, gets its English label back and compiles, instead of being a compiler
error. In the five example apps it restores nothing: their Mode C is byte-identical to the
tool before the chain. So it benefits only programs that use API the wrapper library does not
cover yet, and for those it turns a loud error into a working build. Its cost: a per-target
prepass that now reads every Swift source, a stand-back condition with its own limits (sources
generated by another plugin are not seen; Xcode counts excluded files), `to-hybrid` and the plugin
describing two different programs for mixed directories, three review rounds, and a correctness
argument that rests on plugin lines no test pins. Removing it leaves every such call a compiler
error that names the missing wrapper, which is honest, always loud, and fits "English in Mode B
means symbols are missing". I think keeping it is defensible only with the F4 and F5 tests; if the
wrapper library is expected to grow to cover the calls people write, removing the rule is the
simpler and safer choice, and loses nothing the example apps use.

VERDICT: APPROVE (nothing blocks under the orchestrator's rule; F4 and F5 should land before the tests are locked)
