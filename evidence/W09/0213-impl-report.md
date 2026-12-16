# Task 0213: implementation report (the facts of a target see all its Swift sources)

Lane: implementation. Base `nsuzkztr` (the held tests, a child of `toxtsomn`; `toxtsomn` itself
does not hold `Tests/Fixtures/T0213/`, so the work starts on its child). D-0163 item 5.

Status: done; every item of "Done means" run, results below.

## What changed

- `Sources/GikhCore/ModeCTargetFacts.swift`: `TargetFacts.scan(_:swiftFiles:dictionaries:)` takes
  the target's plain Swift files (English, or Mode C) besides the `.gikh` files; they give their
  imports only. `TargetFacts.swiftImports(_:)`: the first path component of every `import` of a
  Swift text (plain, `@testable`, `import struct M.X`, `M.Sub`, inside any `#if` clause), backticks
  removed.
- `Sources/gikh/BuildCommands.swift`: `gikh target-facts` accepts `.swift` files among its inputs,
  named one by one or found in a directory (collected as `.gikh` files are: recursive, skipping
  dot directories); `gikhInputs` (used by `compile`, `implicit-imports`) is unchanged in effect.
- `Sources/gikh/TranspileCommands.swift`: `to-hybrid` first reads every input and runs A→B on the
  Mode A ones, then computes the facts from the `.gikh` files AND the Mode B text of every Mode A
  input (whole facts, not only imports: see choice 2), and the imports of every Mode C input;
  then B→C.
- `docs/b-to-c.md` §4.9a (`unknownImports`: the `.swift` files count, imports only), §4.18 ("any
  file" is every Swift source shown to Gikh; the limit of files another build plugin generates;
  limit 4's sentence "Inside one target with the facts no silent case is known" corrected as the
  review asked, naming R1, the remaining by-design case and the finding of choice 5), §8 usage,
  §8.4 (`target-facts` inputs), §8.5 (`to-hybrid` and `.swift` inputs; the two-step equivalence
  now holds when no input is in Mode A), §9.1a (the plugin's prepass arguments and inputs);
  `docs/a-to-b.md` §8.4 one sentence.
- `Plugins/GikhPlugin/GikhPlugin.swift`: the prepass command gets the target's `.swift` source
  files (SwiftPM `sourceFiles(withSuffix: "swift")`; Xcode `inputFiles` with extension `swift`)
  as arguments and `inputFiles`.
- Tests: the three held files of `Tests/Fixtures/T0213/held/` copied to `Tests/GikhCoreTests/`
  without `.txt`, `cmp` identical.

## Choices (for DECISIONS.md)

1. **In `target-facts` (the build path) a `.swift` file gives its imports only.** It is compiled
   as it is: its declarations keep their English names and labels, so a label §4.18 restores
   names it exactly as the English program does. Making an own `drop(while:)` of a `.swift` file
   stand the rule back would leave the Yiddish label, which names nothing in Mode C: a compiler
   refusal of a program that is right today. Shown by probe P4 below.
2. **In `to-hybrid` a Mode A input gives the whole facts of its Mode B text** (as if it were the
   `.gikh` file A→B makes of it). `to-hybrid` converts it: its declarations are Yiddish in Mode C.
   Probe P1 shows the silent case on the base tool: an own `drop(while:)` in a Mode A `Glue.swift`
   becomes `drop(בשעת:)` in Mode C, the call in `main.gikh` was restored to `while`, and the
   English program's own member is replaced by the library's. A Mode C input (copied through) gives
   its imports only, as a `.swift` file of `target-facts`.
   Consequence: `to-hybrid <paths>` and `target-facts <paths>` + `to-hybrid --target-facts` agree
   for `.gikh` and Mode C inputs; with a Mode A input they describe two different programs (the
   `.swift` file converted, or compiled as it is) and may differ.
3. `target-facts` collects `.swift` files in a directory as it collects `.gikh` files (no
   exception for `Package.swift`: as `to-hybrid`; a package manifest is not a source of a target).
4. The plugin does not see `.swift` files another build plugin generates (recorded limit, D-0163
   item 5).

5. **New finding, outside the rule, not fixed** (probe G3): an English `.swift` file of a target
   that calls a member of a module converted from Gikh by its English labels gets, in Mode C, the
   library's member when the module's member is Yiddish there (`xs.drop(while:)` in `main.swift`,
   ZzLib's own member is `drop(בשעת:)` in Mode C): English prints ZzLib's, the build prints
   `[1, 2]`. No label is restored (nothing converts that file); the base tool gives the same.
   Not a case of §4.18 nor of the facts; recorded in §4.18 limit 4. A decision for the
   orchestrator: whether a mixed target (English `.swift` calling a Gikh module) needs a rule.

## Probes

Script `evidence/W09/0213-impl-probe.sh`, full output `evidence/W09/0213-impl-probes.log` (each
probe with the tool of this change, "new", and the tool built from `toxtsomn`, "base"). ZzLib is
the review's module (own `drop(while:)` on `Array`, plus `zzShow`, `Bag`), built once in English
and once converted (A→B, `to-hybrid`) to Mode C. Each probe: the English program; the plugin flow
(`target-facts t -o facts.txt` over the directory, `transpile-for-build --target-facts` per
`.gikh` file, the `.swift` files copied as they are); the `to-hybrid t` flow. Call in each:
`let xs = [3, 1, 2]` / `print(xs.drop(while: { $0 > 2 }))`.

| probe | target | English | plugin flow, new | to-hybrid, new | plugin flow, base | to-hybrid, base |
|---|---|---|---|---|---|---|
| P4 own member in `.swift` | `main.gikh` (call), `Glue.swift`: `extension Array { func drop(while test: …) -> [String] { ["own, in a .swift file"] } }` | own | facts `declared xs` only; Mode C `xs.drop(while:)`; prints own | facts from Glue's Mode B; Mode C `xs.drop(בשעת:)`, Glue `drop(בשעת פּראָבע:)`; prints own | own | **`[1, 2]`** (silent, fixed) |
| G1 `.swift` in a subdirectory | `main.gikh`, `Sub/Deeper/Glue.swift`: `import ZzLib` | ZzLib's | facts `unknown-import ZzLib`; Mode C `xs.drop(בשעת:)`; prints ZzLib's | same | **`[1, 2]`** | **`[1, 2]`** |
| G2a `@testable` | `main.gikh`, `Glue.swift`: `@testable import ZzLib` | refused (ZzLib not built for testing) | facts `unknown-import ZzLib`; call keeps `בשעת`; refused (same reason) | refused | refused | refused |
| G2b `import struct` | `main.gikh`, `Glue.swift`: `import struct ZzLib.Bag` | ZzLib's (a scoped import still brings the extension member) | facts `unknown-import ZzLib`; prints ZzLib's | same | **`[1, 2]`** | **`[1, 2]`** |
| G3 import in `.gikh`, call in `.swift` | `Other.gikh`: `import ZzLib` / `let zzq = 1`; `main.swift` (call, English) | ZzLib's | facts `unknown-import ZzLib`; `main.swift` unchanged; **`[1, 2]`** (choice 5) | `main.swift` converted, label kept; prints ZzLib's | **`[1, 2]`** | ZzLib's |

## Runs

- Held tests copied: `cmp` identical for all three.
- `swift test --filter T0213`: 13 tests in 2 suites passed (log in scratch).
- `swift build`: complete, no warning. `swift build -Xswiftc -warnings-as-errors`: complete.
- `swift test` (whole, foreground wrapper, `evidence/W09/0213-impl-tests.log`): 1211 tests in 173
  suites; last line of the run `✘ Test run with 1211 tests in 173 suites failed after 207.941
  seconds with 76 issues.` Exactly 21 distinct tests fail, all in the suites `T0157_1` to
  `T0157_4`, `T0158_1` to `T0158_3` (red by design). Passed: `T0213_1`, `T0213_2`, `T0211_1`,
  `T0211_2`, `T0204_1`, `T0204_2`, `T0205_1`. (1198 tests before + the 13 of T0213.)
- `gikh verify Examples`: `verified 47 files: no problems`.
- The five apps: `gikh to-hybrid Examples/<app>/Sources -o … --fallback-report …` and `gikh
  target-facts Examples/<app>/Sources -o …`, with the tool built from `toxtsomn` and with this
  change: `diff -r` of all outputs (Mode C, source maps, fallback reports, facts files, and the
  tools' stderr) is empty for all five. No app has a `.swift` file under `Sources`, so no facts
  line is gained.
- B→A: `gikh to-english Examples/<app>/Sources` equals `.mode-a/<app>/Sources` of the main
  checkout, `diff -r` empty, for all five.
- The real plugin build (item 3): `evidence/W09/0213-impl-plugin-build.md`. English twin prints
  `["the program\'s own drop"]`; the Gikh package through `GikhPlugin` prints the same (facts
  `unknown-import ZzLib`, call keeps `בשעת`). The same package against the base tool (its five
  changed files restored from `toxtsomn`) prints `[1, 2]`: R1 reproduced and removed.
- `python3 -I scripts/testlock.py verify` after the tests commit: 22 "file is not locked" lines,
  all files of tasks 0204/0205/0211/0213 (`Tests/Fixtures/T0204|T0211|T0213/…`,
  `Tests/GikhCoreTests/T0204*|T0205*|T0211*|T0213*`), and the summary line; nothing else.
- `target-facts` refusal of another file: `gikh: not a .gikh or .swift file: <path>`, exit 1;
  `gikh compile` keeps `gikh: not a .gikh file: <path>`.

## Not verified

- The Xcode side of the plugin (`XcodeBuildToolPlugin`: `.swift` input files handed to the
  prepass): compiled only (the `#if canImport(XcodeProjectPlugin)` branch builds with the
  package), not run through `xcodebuild`.
- `@testable import` in a real program: the probe's English program is refused because ZzLib is
  not built for testing; only the facts line and the kept label are shown.
- A `.swift` file generated by another build plugin: not seen by design (recorded limit), not
  probed.
- `to-hybrid` now runs A→B on every Mode A input before the prepass: with a `.gikh` input that is
  not UTF-8 beside a Mode A input, the A→B warnings are printed before the prepass's error
  (nothing is written, exit 1, as before); before, only the error was printed. No test pins it.
- No mutation run of the new code (not asked). The `pluginFileList_*` test is the only one using
  the file-list interface; P4 (own member in a `.swift` file, plugin flow) is a probe, not a test.
