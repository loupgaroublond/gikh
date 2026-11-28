# Task 0018: the build system's "no rule to process file '….gikh'" warning

Investigated by spike-0018 (claude-opus), 2026-11-28. All experiments ran on copies of the
fixtures and the root package under the job's scratch directory (`…/spike-0018/repo/`), never in
the repository. Toolchain: Swift 6.4.2 (swiftlang-6.4.2.1.9), SwiftPM tools 6.4, Xcode 27.2
(27B52). In the outputs below, `$S` stands for that scratch copy of `Spikes/`.

## 1. The warning today

**SwiftPM** (`swift build`; in 6.4 the default build system is `swiftbuild`, per `swift build --help`):

```
warning: no rule to process file '$S/plugin-hello/Sources/hello/main.gikh' of type 'file' for architecture 'arm64'
```

**Xcode** (`Spikes/xcode-hello/build.sh`, clean DerivedData). The output has exactly two `warning:` lines:

```
2026-11-28 14:18:56.612 appintentsmetadataprocessor[28425:19642485] warning: Metadata extraction skipped, no AppIntents.framework dependency found
warning: no rule to process file '$S/xcode-hello/Sources/hello.gikh' of type 'text' for architecture 'arm64' (in target 'XcodeHello' from project 'XcodeHello')
```

(Building from a copied `.build/` adds hundreds of `warning: Stale file … is located outside of the
allowed root paths` lines. That is an artefact of copying a build directory, not of the fixture,
so every result below comes from a clean `.build/`.)

## 2. Where the warning is emitted, and what suppresses it

The open-source swift-build (`swiftlang/swift-build`), used by both SwiftPM 6.4 and Xcode:

- `Sources/SWBTaskConstruction/TaskProducers/BuildPhaseTaskProducers/SourcesTaskProducer.swift`,
  `addTasksForUngroupedFile`: every file in a target's **Sources build phase** that no build rule
  matches gets
  `context.warning("no rule to process file '…' of type '…' for architecture '…'")`. The only
  exemptions are header file types and a build file whose `shouldWarnIfNoRuleToProcess` is false.
  The code comment says that flag is for "a file that's already been handled by a package plugin".
- `shouldWarnIfNoRuleToProcess` is a PIF key (`PIFKey_BuildFile_shouldWarnIfNoRuleToProcess`,
  default `true`). The code search finds nothing in `swiftlang/swift-package-manager` that sets it,
  and SwiftPM's PIF builder (`Sources/SwiftBuildSupport/PackagePIFProjectBuilder+Modules.swift`,
  "Add a source file reference for each of the source files") adds every file of
  `module.sources` as a plain `BuildFile`. The Xcode project that xcodegen writes doesn't turn the
  flag off either: the warning appears, with type `text`.
- A file stays out of the Sources phase, and so gets no warning, if it is not in the phase
  (SwiftPM: not in `sources`) or if `EXCLUDED_SOURCE_FILE_NAMES` filters it out.

SwiftPM (`swiftlang/swift-package-manager`):

- `Sources/PackageLoading/TargetSourcesBuilder.swift`, `computeRule`: a file named in
  `sources:` gets the `.compile` rule whatever its extension (tools ≥ 5.3), so `main.gikh` goes
  into the Sources phase, which gives the warning above. A file that is *not* declared and has an
  unknown extension gets rule `.none` (an "other" file).
- `Sources/SwiftBuildSupport/PIFBuilder.swift`, the "unhandled files" check: SwiftPM warns
  `found N file(s) which are unhandled; …` for "other" files, **but first subtracts every
  `inputFiles` path of the target's build-tool plugin `buildCommand`s**. An undeclared `.gikh`
  that GikhPlugin lists as an input therefore gets neither warning. This is the path SwiftPM
  intends.
- `Sources/PackageLoading/PackageBuilder.swift`:
  `if sources.relativePaths.isEmpty && resources.isEmpty && headers.isEmpty { return nil }`.
  This runs before any plugin, so plugin-generated Swift doesn't count. A target with no
  compile, resource or header file is **dropped** (with `Source files for target … should be
  located under …`). This is the obstacle: the one place a `.gikh` file is silent is a place
  where it doesn't keep the target alive.
- There's no way to give a SwiftPM target a build setting such as `EXCLUDED_SOURCE_FILE_NAMES`. The
  manifest has no generic setting, `swift build` has no `-X` flag for build settings, and
  `SwiftBuildSystem.swift` sets its overrides from fixed parameters only.

## 3. Approaches tried

### SwiftPM

| # | Change (to the fixture's `Package.swift` / files) | Result |
|---|---|---|
| S0 | today: `sources: ["main.gikh"]` | builds and runs; `warning: no rule to process file …main.gikh' of type 'file'` |
| S1 | `--build-system native` with S0 | **fails**: the native build system hands `main.gikh` to **clang** (`-MF …/hello.build/main.gikh.d`, `error: unable to open dependencies file`), with about 20 `clang: warning: argument unused` lines and `warning: '--build-system native' has been deprecated` |
| S2 | delete `sources:` (`.gikh` undeclared) | target **dropped**: 2× `warning: 'a1': Source files for target hello should be located under 'Sources/hello', …`; no `hello` built |
| S3 | `exclude: ["main.gikh"]` (the W04 designer's attempt) | same as S2: target dropped, same 2 warnings, no `.build/debug/hello`. Locating the file from the plugin would not help, because the target is gone before any plugin runs |
| S4 | `resources: [.copy("main.gikh")]`, no `sources:` | builds and runs, **no warning at all**, but creates `.build/debug/plugin-hello_hello.bundle` holding the `.gikh` file: **violates "not a bundled resource"**. (`swift package describe`: such a target is a `ClangTarget`) |
| S5 | `resources: [.embedInCode("main.gikh")]`, no `sources:` | `error: 'a1': embedding resources in code not supported for C-family language target hello` (with no Swift source, SwiftPM classifies the target as C-family). It would also embed the bytes in the binary |
| S6 | `EXCLUDED_SOURCE_FILE_NAMES='*.gikh' swift build` (environment) with S0 | not honoured: same warning |
| S7 | `prebuildCommand` instead of `buildCommand` | not run, for two reasons read from the source: a prebuild command cannot run an executable built from source (`gikh`), and it has no `inputFiles`, so an undeclared `.gikh` would also get the "unhandled files" warning |
| S8 | undeclared `.gikh` + committed **header** stub `Sources/hello/_gikh.h` (comment only) | clean build reports `Build complete!` but **produces no `hello` executable** (header-only ClangTarget): fails |
| S9 | undeclared `.gikh` + committed **comment-only `.swift` stub** `Sources/hello/_gikh.swift`, no `sources:`, no plugin change | **works, zero warnings**. Full verification in §4 |
| S10 | `swift build --quiet` | rejected without running: it hides every warning, including real build-system ones, so it would hide the check's failures instead of fixing them |

Not separately tested: a zero-byte stub instead of a comment-only one. SwiftPM classifies by
extension, so it should behave like S9.

### Xcode (xcodegen + xcodebuild)

| # | Change (to `project.yml`) | Result |
|---|---|---|
| X0 | today: `sources: - path: Sources, buildPhase: sources` | builds; `warning: no rule to process file …hello.gikh' of type 'text'` and the appintents line |
| X1 | add to the **app target**: `settings: base: EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` | **works**. The `.gikh` stays in the Sources phase, so `XcodeTarget.inputFiles` still hands it to GikhPlugin (`PhaseScriptExecution gikh transpile-for-build hello.gikh`, `SwiftCompile … Compiling hello.swift`), and swift-build filters it out before looking for a rule. Only the appintents line remains. Full verification in §4 |
| X2 | `buildPhase: none` for `Sources` | no warning (not even appintents), because no `transpile-for-build` step runs and nothing is compiled: an **empty app**. This matches the W01 spike's finding |

Not tried, because X1 already works: an Xcode `buildRules` entry for `*.gikh`, and an xcodegen
`fileTypes` mapping. Both would add a script phase or rule beside the plugin.

## 4. Verification of the working candidates

### Xcode, X1 (no placeholder file, no plugin change)

`xcode-hello` (SwiftUI app, build only), clean DerivedData:

```
$ ./build.sh > x1.log 2>&1; echo status $?
status 0
$ grep -n "warning:" x1.log
273:2026-11-28 14:19:44.157 appintentsmetadataprocessor[31138:19655375] warning: Metadata extraction skipped, no AppIntents.framework dependency found
$ grep -n "transpile-for-build\|Compiling hello.swift" x1.log
229:PhaseScriptExecution gikh\ transpile-for-build\ hello.gikh …
237:SwiftCompile normal arm64 Compiling\ hello.swift …/BuildToolPluginIntermediates/XcodeHello.output/XcodeHello/GikhPlugin/hello.swift
```

- The product holds no `.gikh` and has no Resources directory. `find XcodeHello.app -type f`:
  `Info.plist`, `PkgInfo`, `_CodeSignature/CodeResources`, `MacOS/__preview.dylib`,
  `MacOS/XcodeHello.debug.dylib`, `MacOS/XcodeHello`. `XcodeHello.debug.dylib` contains the
  string `שלום, גיך!`, so the `.gikh` code was compiled in.
- Incremental: changing the string in `hello.gikh` and rebuilding put the new string in the dylib
  (`new string in dylib: True`). The only `warning:` was the appintents line.
- Generated Swift lives only under `.build/DerivedData/…/GikhPlugin/hello.swift`. Files outside
  `.build/` and the gitignored `.xcodeproj` are unchanged: `project.yml`, `build.sh`,
  `Sources/hello.gikh`. (`project.yml.orig` is my backup in the scratch copy.)
- `xcode-error` with the same change: `status 65`. The only `error:` lines:
  `…/xcode-error/Sources/error.gikh:16:23: error: cannot convert value of type 'String' to specified type 'Int'`
  (line 16 is the `// DELIBERATE-ERROR` line). No `warning: no rule` line.

### SwiftPM, S9 (needs a committed placeholder `.swift` file)

`plugin-hello` copy (`a2`): `sources:` line deleted, `Sources/hello/_gikh.swift` added with one
comment line. Clean `.build/`:

```
$ swift build > a2-h2.log 2>&1; echo status $?
status 0
$ grep -n "warning:" a2-h2.log; echo "grep exit $?"
grep exit 1
$ ./.build/debug/hello | diff - ../plugin-hello/expected-output.txt && echo OUTPUT-OK
OUTPUT-OK
$ ls .build/debug | grep -ci bundle
0
$ find . -path ./.build -prune -o -type f -print
./Package.resolved  ./Package.swift  ./Sources/hello/main.gikh  ./Sources/hello/_gikh.swift
```

- GikhPlugin needs no change. SwiftPM passes undeclared files to plugins in
  `sourceFiles(withSuffix: "gikh")` (type `unknown`), and listing the file in `inputFiles` is
  what stops the "unhandled files" warning.
- Incremental: editing `main.gikh` and running `swift build` again printed the new text. The
  rebuild had no `warning:` line.
- `plugin-error` copy (`b2`), same change, clean build: `status 1`, error at
  `…/b2/Sources/hello/main.gikh:7:19: error: cannot convert value of type 'String' to specified type 'Int'`
  (line 7 is the `// DELIBERATE-ERROR` line). No `warning:` line.

## 5. Recommendation

**Xcode (no conflict with any constraint).** In every xcodegen app or target whose sources
include `.gikh` files, add to the target's settings:

```yaml
targets:
  XcodeHello:
    …
    sources:
      - path: Sources
        buildPhase: sources        # unchanged: the plugin only sees files in the Sources phase
    settings:
      base:
        EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"   # task 0018: keeps swift-build from looking for a rule
    buildToolPlugins:
      - plugin: GikhPlugin
        package: gikh
```

Put it on the target, not the command line: a command-line setting also reaches package targets.
(Putting it in project-level `settings.base` should also work, but I only tested it on the
target.) No plugin change is needed. The appintents line stays, and the acceptance check already
exempts it.

**SwiftPM (no solution under the constraints with this toolchain).** The `.gikh` file is silent
only when it is *not* in `sources:`, and then SwiftPM drops the target unless it has another
compile, resource or header file (`PackageBuilder.swift`). Every other option fails:

- a resource either makes a bundle containing the `.gikh` (S4) or is rejected (S5);
- a header-only stub builds no executable (S8);
- there is no manifest, command-line or environment route to `EXCLUDED_SOURCE_FILE_NAMES` (S6);
- swift-build's own exemption flag, `shouldWarnIfNoRuleToProcess`, is never set by SwiftPM.

The only zero-warning SwiftPM layout is S9: drop `sources:` and commit one comment-only `.swift`
file beside the `.gikh` (for example `Sources/<target>/_gikh.swift`). That breaks the rule "a
target's only source is the `.gikh` file" and puts a non-Yiddish file in a Mode B package. It is a
decision for the user and belongs in `DECISIONS.md`; I have not adopted it. The other way out is
upstream: SwiftPM could set `shouldWarnIfNoRuleToProcess = false` for declared sources that a
build-tool plugin lists in `inputFiles`, or stop dropping targets whose plugins produce sources.
If the stub is accepted, the edits are:

```swift
// Package.swift of a .gikh package: delete the `sources: ["main.gikh"]` line (D-0015 point 1 is reversed)
.executableTarget(
    name: "hello",
    plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
),
```

plus the committed `Sources/hello/_gikh.swift` (a comment saying why it exists), and the
`Spikes/README.md` contract and the W01 checks updated, because they require that "no `.swift`
file exists in the fixture apart from `Package.swift`". No change to `GikhPlugin.swift`.

VERDICT: SOLVED FOR XCODE ONLY — EXCLUDED_SOURCE_FILE_NAMES="*.gikh" on the xcodegen target removes the warning with the plugin unchanged. SwiftPM 6.4 has no zero-warning layout without a committed placeholder .swift file in the target (a target with only an undeclared .gikh is dropped before plugins run; a declared one always gets the swift-build warning), so that needs the user's decision.
