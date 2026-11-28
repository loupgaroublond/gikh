Six of the eight W01 criteria are MET. W01.6 and W01.8 are NOT MET only because their screenshots fail: the screen is locked. Both apps build and stay running past 10 seconds, so W01.8 is met in substance. W01.1 passes only through `-module-alias`, which is a decision for you to record. Nothing is committed. Your W01.1–W01.5 and W01.7 checks pass when run with `GIKH_ROOT=$PWD bash scripts/checks/W01.N.sh`.

| Criterion | Result | Command | Key output |
|---|---|---|---|
| W01.1 | MET (needs a decision, see 1 below) | `W01.1.sh` | `target ״פרוב־מאדול exists and is imported by name` |
| W01.2 | MET | `W01.2.sh` | `Date is available to פרוב through ״יסוד alone` |
| W01.3 | MET | `W01.3.sh` | `let דאטן and let ב are declared in one scope` / `printed exactly expected-output.txt` |
| W01.4 | MET | `W01.4.sh` | `plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged` |
| W01.5 | MET | `W01.5.sh` | `nothing left beside the source` |
| W01.6 | NOT MET: screenshot only | `W01.6.sh` | `still running after 10s` then `screenshot failed: the screen is locked` |
| W01.7 | MET, both halves | `W01.7.sh` | `main.gikh:7:19: error:` (swift build) and `error.gikh:16:23: error:` (xcodebuild) |
| W01.8 | NOT MET: screenshot only | `W01.8.sh` | builds as `״העלא־אפ.app`, `still running after 10s`, then the same locked-screen failure |

Run W01.6 and W01.8 again with the Mac unlocked and the display awake. My own launch logs confirm both apps stayed up 10 seconds and quit on SIGTERM. The Xcode path uses `GikhPlugin` through xcodegen's local package and `buildToolPlugins`; no fallback mechanism was needed. The generated Swift lands only under `<fixture>/.build/DerivedData/.../BuildToolPluginIntermediates/`.

**Files changed outside `Spikes/`:**
- `Package.swift`: adds the `GikhPlugin` plugin product and target.
- `Plugins/GikhPlugin/GikhPlugin.swift` (new): works with both SwiftPM and Xcode.
- `Sources/GikhCore/BuildOutput.swift` (new): adds the `#sourceLocation` header.
- `Sources/gikh/main.swift`: adds `transpile-for-build`, `compile` and `--version`.
- `evidence/W01/*.log`: 12 logs.

`swift build --build-tests -Xswiftc -warnings-as-errors` passes and `swift test` runs exactly 1 test (in `root-package.log`).

**Decisions for you to record:**
1. **Module names (W01.1).** SwiftPM turns ״ and ־ into `_` in module names, so the compiled modules are `_פרוב_מאדול` and `_יסוד`. `import ״פרוב־מאדול` only works through `-module-alias ״פרוב־מאדול=_פרוב_מאדול` (via `unsafeFlags`) on the importing target. Things that failed:
   - With no flags: `unable to resolve module dependency`.
   - `-module-name ״…` on the library: the file is still named `_….swiftmodule`, so the import isn't found.
   - That plus an alias: `cannot load module '״יסוד' as '״יסוד'`.
   - SwiftPM's `moduleAliases:`: `empty or invalid module alias`.
   - The deprecated native build system mangles the same way.

   This matters for ביבליאטעק: every consumer of a ״-named module needs these flags, and SwiftPM restricts `unsafeFlags` in packages used as dependencies.
2. **`sources: ["main.gikh"]`** has to be declared in the plugin fixtures. Without it SwiftPM sees no sources and drops the target (`no executable product named 'hello'`).
3. **No swift-argument-parser.** I parsed the CLI by hand so fixtures that depend on the root package (and the Xcode builds) resolve with no network and no `Package.resolved`.
4. **Plugin output naming.** Each output is `<basename>.swift`, so two `.gikh` files with the same name in different folders would collide.
5. **The Yiddish app** keeps an ASCII bundle ID (`org.gikh.spike.xcode-yiddish`), because bundle IDs can't contain Hebrew letters, ״ or ־.
6. **`build.sh` passes `-skipPackagePluginValidation`**, since a command-line build can't answer Xcode's plugin trust prompt.

**Toolchain findings for later waypoints:**
- **A warning that warnings-as-errors doesn't catch.** Every plugin build, in both `swift build` and `xcodebuild`, prints `warning: no rule to process file '…/X.gikh'`. It comes from the build system, not the compiler. Taking the file out of the build phase silences it, but then the plugin never sees the file and an empty app builds. This will hit W04's zero-warnings rule.
- **ANSI colours in `swift build`.** It emits colour codes even into a file; `NO_COLOR=1` turns them off. `xcodebuild` doesn't colour. I flagged this to you earlier, and the current W01.7 check handles it.
- **Native build system.** `--build-system native` treats `.gikh` as a C file and fails; only the default backend works.
- **Concurrent runs collide.** The checks `rm -rf` the fixtures' DerivedData. While the other agent ran W01.7 during my evidence pass, my xcodebuild was killed (`Killed: 9`) and later hit `disk I/O error`. Check runs on the same fixtures must not overlap.
- **Hebrew target and product names work in Xcode.** The bundle, executable and `CFBundleName` are all `״העלא־אפ`.
- **`gikh compile`** writes `main.swift` in a temporary directory and runs `/usr/bin/xcrun swiftc`; nothing is left next to the source.

No contract changes are needed.
