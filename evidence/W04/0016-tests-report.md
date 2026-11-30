# Task 0016 tests (D-0067: refuse same base names), written before the fix

Workspace: `.worktrees/t0016`. I only added new files; locked files, `Sources/`, `Plugins/`, `Spikes/` and the docs are untouched. I ran no jj or git command that writes, launched no GUI, and did not build inside `Tests/` or `Spikes/`: every fixture build ran on a temporary copy. I removed the files of the withdrawn D-0066 encoding:
- `Tests/Fixtures/W04/generated-names/`;
- the old `same-name/` fixture;
- the old `W04.10.sh` and checksum file.

None of them had been locked.

## 1. What the tests require (D-0067)

- **The plugin refuses a target**, through SwiftPM and through Xcode, when two or more of its `.gikh` files have the same base name.
  - Base names are compared after canonical decomposition (NFD) and case folding.
  - It fails with one error that names every clashing file by its real path. Nothing is generated for the target, and the build fails.
  - A stem `_GikhImplicitImports` in any case is refused the same way.
- **Generated names stay `<base name>.swift`**, with `<base name>.gikhmap` beside each.
- **A target with nested folders and different base names builds** with zero warnings (beyond the allowed SwiftPM `.gikh` one, D-0031), and all its files' code runs.
- **`gikh transpile-for-build` refuses the reserved stem in any case** and writes nothing.

## 2. Where the check lives, and the API I assume

A plugin cannot import GikhCore, so I assume one small file that exists **byte-identical** in two places. Today the plugin's exact-case `rejectReservedName` does part of this; the new check replaces it.
- `Sources/GikhCore/GikhBaseNames.swift`, which the unit tests reach as `GikhCore`.
- `Plugins/GikhPlugin/GikhBaseNames.swift`, which the plugin calls with the `.gikh` paths of the target before it creates any command. On any problem it throws one error whose description is the problems' `description`s, one per line.

`W04.10.sh` checks that the two copies are identical. The file needs only Foundation.

```swift
public enum GikhBaseNameProblem: Hashable, Sendable, CustomStringConvertible {
    case sameBaseName([String])   // the clashing paths, as given, in input order
    case reservedName(String)     // a path whose stem is _GikhImplicitImports in some case
    public var description: String  // one line; names every path; sameBaseName says "same base name",
                                    // reservedName mentions "_GikhImplicitImports"
}
public enum GikhBaseNames {
    /// Ordered by the input position of each problem's first path; empty when all is well.
    public static func problems(inGikhFiles paths: [String]) -> [GikhBaseNameProblem]
}
```

**How `transpile-for-build` learns of the sibling files: I propose it does not.**
- It takes one input, and the plugin refuses the target before any `transpile-for-build` command exists. A sibling check in the tool would therefore never run in a build.
- The tool runs `GikhBaseNames.problems(inGikhFiles: [input])`. That catches the reserved stem in any case; the sibling clash stays with the plugin.
- If the orchestrator wants the tool to check siblings too, a repeated `--target-file <path>` argument could be added later. I did not test one.
- This reading narrows D-0067's "the build plugin and `gikh transpile-for-build` refuse a target with two files" to the plugin for the sibling case. **Please confirm.**

## 3. Held unit tests: `W04_10_BaseNames`, 11 functions

The file is `Tests/Fixtures/W04/same-name-held/held/W04_10_BaseNames.swift.txt`. To activate it, copy it unchanged to `Tests/GikhCoreTests/W04_10_BaseNames.swift` together with the fix; that is a lock change, and `scripts/test-counts` then needs an entry of 11. Paths and messages are compared through scalar fingerprints, never with `String ==`.

| Test | What it asserts |
|---|---|
| `aTargetWhoseBaseNamesDifferHasNoProblem` (8 cases) | No problem for: nested folders with different stems (Hebrew, ״, ־); one file; no files; prefix stems (`x`, `xx`, `x.y`); pointed against unpointed letter; two different marks; folder names that differ only in case (they are irrelevant); names close to the reserved one. |
| `twoFilesWithOneBaseNameInDifferentFoldersAreOneProblem` | `A/x`, `B/x` → one `sameBaseName` holding both paths (main.gikh is not in it). |
| `aFileInTheTargetDirectoryAndANestedOneClash` | `x.gikh` and `A/B/x.gikh` clash. |
| `threeFilesWithOneBaseNameAreOneProblemNamingAllThree` | One problem for all three, in input order. |
| `caseDoesNotMakeBaseNamesDifferent` | These pairs clash: `x`/`X`, `Main`/`MAIN`/`main`, `a.B`/`A.b`, `É`/`é`. |
| `normalizationDoesNotMakeBaseNamesDifferent` | These pairs clash: NFC é / NFD e+◌́; dagesh+kamatz in either order; U+FB31 / ב+dagesh; `E`+◌́ / é. The paths come back exactly as given. |
| `yiddishBaseNamesClashWhenTheyAreTheSame` | `״טייל־ב.gikh` in two folders clashes. |
| `eachGroupIsItsOwnProblemInInputOrder` | Two groups give two problems, ordered by first path. |
| `theReservedStemIsRefusedInAnyCaseAndAnyFolder` | `_GikhImplicitImports`, `_gikhimplicitimports`, `_GIKHIMPLICITIMPORTS`, in the root or nested → `reservedName`, one per file. |
| `reservedAndSameBaseNameProblemsComeInInputOrder` | Mixed lists come back in input order. |
| `theMessageNamesEveryFileAndSaysWhy` | The message holds each path verbatim and "same base name", or the path and `_GikhImplicitImports`. Each is one line. |

**Status today:** held, so nothing of it is compiled. **With the prototype** (§6), all 11 pass.

## 4. Fixtures (`Tests/Fixtures/W04/builds/`)

Both packages:
- depend on the root package by path (`../../../../..`) and on the W04 `../wrapper`, like hello-package;
- build with `.treatAllWarnings(as: .error)` and GikhPlugin;
- have `.gikh` files written as raw Mode B with the real canonical `import`/`func`, put into build form by the real `gikh fmt` (`gikh verify`: no problems);
- list their folders in `sources:`, so the script can rename the files inside them;
- have an `xcode/` directory (`project.yml`, `build.sh`) that builds the same sources as an Xcode **command-line tool**. It is generated into `xcode/.build/xcode`, with `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` and warnings as errors, so the tool can be run without a GUI.

**`nested-names/`** is the positive case, target `nested`:
- `main.gikh`, `A/x.gikh`, `B/y.gikh` and `״טייל־ב/אינעווייניק/z.gikh`;
- each folder file prints one line, and `main.gikh` calls them all;
- `expected-output.txt` is `א`, `ב`, `טייל`.

**`same-name/`** is the refused case, target `same`: `main.gikh`, `A/x.gikh`, `B/x.gikh`. The script adds the case, NFC/NFD and reserved-name variants in its copy only, because a committed NFD file name could be recomposed by git on macOS.

**`Package.resolved`, both packages.** Each was generated by `swift package resolve` on a mirror of the workspace at the same relative depth. The pins equal hello-package's. I found that `originHash` is the SHA-256 of `Package.swift` (`same-name`: `bf3f88d1…`; `nested-names`: `6225680e…`). So any edit to a manifest, even a comment, needs a new `Package.resolved` in the same lock change.

## 5. `scripts/checks/W04.10.sh`

The check honours `GIKH_ROOT`, launches no GUI and removes its temporary directory on every exit path. It copies the three packages into `$WORK/root/Tests/Fixtures/W04/builds/`, where `$WORK/root` links every top-level entry of the repository except `Tests/` and the build state, so the relative package paths and committed `Package.resolved` files stay valid.

1. Builds `gikh` in the root package.
2. Takes a snapshot of the copies.
3. **nested-names:**
   - `swift build -Xswiftc -warnings-as-errors` succeeds with no other warning, and the program prints `expected-output.txt`.
   - The plugin work directory holds exactly `main`, `x`, `y`, `z` as `.swift` + `.gikhmap`. Each directive and map names its own `.gikh` by its own path.
   - A second build reruns nothing and leaves the generated files' hashes and mtimes unchanged.
   - A deliberate error (`ניט־דא()` in `B/y.gikh` line 4, re-`fmt`ed) is reported only at `…/Sources/nested/B/y.gikh:4:`. B/y.gikh is then restored.
   - `xcode/build.sh` succeeds with `-warnings-as-errors` and no warning; the tool prints `expected-output.txt`; DerivedData holds the same names.
4. **same-name.** Each build below must fail with one error line that names every listed path. Paths are compared after NFD, because SwiftPM hands the plugin NFD paths; either the `/private/var` or `/var` spelling counts. The log must not contain "Multiple commands produce", "has already been registered", `#fileID` or "used twice". There must be no `<file>.swift:L:C: error:`, and no `.swift` or `.gikhmap` under any `GikhPlugin` directory.
   - **B1:** `A/x.gikh` + `B/x.gikh`.
   - **B2:** `A/x.gikh` + `B/X.gikh`.
   - **B3:** `A/é.gikh` (NFC) + `B/é.gikh` (NFD).
   - **B4:** `B/_gikhImplicitImports.gikh` alone. The log must also mention `_GikhImplicitImports`.
   - **B5:** Xcode (`xcode/build.sh`) with `A/x.gikh` + `B/x.gikh`. Xcode prints the plugin's message alone, under "Apply build tool plug-in", without an `error:` prefix. So the line is recognized by its own words ("same base name" or the reserved name) or by "error".
5. **CLI:** `gikh transpile-for-build` of an ordinary `x.gikh` still writes `x.swift` and `x.gikhmap`. Of `_GIKHimplicitImports.gikh` it exits non-zero, names the file and `_GikhImplicitImports`, and writes nothing.
6. `Sources/GikhCore/GikhBaseNames.swift` and `Plugins/GikhPlugin/GikhBaseNames.swift` exist and are identical.
7. No file outside `.build/` was added or changed, `Package.resolved` included.
8. `swift test --filter '\.W04_10_'` runs exactly 11 tests, all passing.

**Today it fails at step 4 (B1)** after 1 min 46 s. The nested-names part passes today, SwiftPM and Xcode alike. Last line: `same-name: two .gikh files named x.gikh were not refused with one error naming both (D-0067)`, preceded by `same-name (x.gikh twice): the build reached the collision ('Multiple commands produce') instead of refusing the target`. The underlying build error is `error: Multiple commands produce '…/same-name/.build/plugins/outputs/same-name/same/destination/GikhPlugin/x.swift'`.

**Through Xcode today** (`same-name/xcode/build.sh` on a temporary copy): it fails with `error: Build service could not create build operation: unable to load transferred PIF: PIFLoader: GUID '…/GikhPlugin/x.swift' has already been registered`. I recorded this in the earlier round with the same sources.

## 6. Validation against a prototype

The prototype is a throwaway copy of the workspace at `$CLAUDE_JOB_DIR/tmp/t0016/repo`. It adds:
- `GikhBaseNames.swift` as in §2, placed in both locations;
- in the plugin, `rejectBaseNameProblems` instead of `rejectReservedName` (both entry points);
- in `transpile-for-build`, `GikhBaseNames.problems(inGikhFiles: [input])`.

Results with the prototype:
- The 11 held tests pass.
- **`W04.10.sh` passes end to end in about 2 minutes**, every step, Xcode included.
- `W04.4.sh` still passes.

## 7. Decisions I made

1. **Only the plugin checks siblings**; `transpile-for-build` checks the reserved stem (§2). Confirmation is needed, because D-0067 names the tool too.
2. **The comparison key is the stem** (last path component without `.gikh`), decomposed with `decomposedStringWithCanonicalMapping` and folded with Foundation's `.caseInsensitive` folding. I kept the tests away from full-folding edge cases such as `ß`/`ss`, where Foundation's folding and APFS's may differ.
3. **Reserved-name files are reported as `reservedName` only** and are not also grouped as clashes.
4. **One problem per group** names all of the group's files, and several problems come in input order.
5. **The variants are made in the temporary copy** (case, NFC/NFD, reserved), not committed. This keeps NFD file names out of the repository and lets one SwiftPM build directory serve all four refusals.
6. **Xcode's message is recognized by its own words**, because Xcode does not prefix a plugin error with `error:`.
7. **The Xcode fixtures are command-line tools**, not apps, so they can run without a GUI.

## 8. Counts and verification

- **Workspace build:** `swift build --build-tests -Xswiftc -warnings-as-errors` exits 0 with no warning lines.
- **Tests:** `swift test --skip '\.W08_'` reports "Test run with 559 tests in 71 suites passed". No `.build` or `.swiftpm` is left under `Tests/`.
- **Lock:** `python3 -I scripts/testlock.py verify --tree-only` reports exactly the 18 new files as "file is not locked", and nothing else.
- **Checksums:** `evidence/W04/0016-tests-before-lock.sha256` lists the 18 files; `shasum -a 256 -c` gives 18 OK.

```
f63299e54aa7fb510bbd875f00ec3ea07ea104b44bfd72bbcf8b124d4da995a0  scripts/checks/W04.10.sh
96202342dc19f43601f2c046247264b1615911a2385223c0c8af67a420c2c8dc  Tests/Fixtures/W04/builds/nested-names/expected-output.txt
596730e9ee6c901a4b129284d639635fba65b7541a912e963ab6b102826b992d  Tests/Fixtures/W04/builds/nested-names/Package.resolved
6225680eb7da19e76188012fa103ef5ff016c2ce6a4d96d21c806aba07b5ddea  Tests/Fixtures/W04/builds/nested-names/Package.swift
835251c89be004f9d7e96bec0f975a775f8dcbebcb7bd2669177de6d4d9e7566  Tests/Fixtures/W04/builds/nested-names/Sources/nested/״טייל־ב/אינעווייניק/z.gikh
56fb5190de6e8f2b70179bb67355cec6225258e06382e65561f3e2588dee2b7f  Tests/Fixtures/W04/builds/nested-names/Sources/nested/A/x.gikh
a44f9383c6bb71f4814e1ec4823dd1f84e8e4c85d4fec495299ad69865aa72c0  Tests/Fixtures/W04/builds/nested-names/Sources/nested/B/y.gikh
4ac793bcb56679716ec50c7bc2558475ac2df1764ce750f6881d8601129df364  Tests/Fixtures/W04/builds/nested-names/Sources/nested/main.gikh
ed477967678bff8a7c80eb83b1125dfeb0ceb281b73ad9c6fc0fb9b796415a3b  Tests/Fixtures/W04/builds/nested-names/xcode/build.sh
270b81a73acc1115c76a01b535ab6f718aad32dd33f13e07cbd8208bcd6a7b09  Tests/Fixtures/W04/builds/nested-names/xcode/project.yml
447aff9ffbed88e8ebcf702983749e8a4134f192401360d97da9a8cf1f0088f5  Tests/Fixtures/W04/builds/same-name/Package.resolved
bf3f88d186b608d3d0dd0130d52123eb0a4f2924dedae1080673eb89c4e52e74  Tests/Fixtures/W04/builds/same-name/Package.swift
56fb5190de6e8f2b70179bb67355cec6225258e06382e65561f3e2588dee2b7f  Tests/Fixtures/W04/builds/same-name/Sources/same/A/x.gikh
a44f9383c6bb71f4814e1ec4823dd1f84e8e4c85d4fec495299ad69865aa72c0  Tests/Fixtures/W04/builds/same-name/Sources/same/B/x.gikh
be362687f4b623e541d091ba7f000755057adbe5c0ac671325e78d552f1c9959  Tests/Fixtures/W04/builds/same-name/Sources/same/main.gikh
06e2895dd1b9839ff438d8abd942fdad03100887230dc509e40c8f6df94fef58  Tests/Fixtures/W04/builds/same-name/xcode/build.sh
92b8165eae509d490597870d912fb0b226c7eee3094e59c52bd18d11559084c1  Tests/Fixtures/W04/builds/same-name/xcode/project.yml
29413d8b5fa544336596d0cd0e30fae0abba8b0aae4e1e49cc9afc4997535e1b  Tests/Fixtures/W04/same-name-held/held/W04_10_BaseNames.swift.txt
```

VERDICT: DONE
