# Review of task 0016: two `.gikh` files with one base name are refused (D-0067)

**Reviewer:** claude-opus-5-5, independent of the tests author and the implementer.

**What I reviewed:** the main checkout at `61dee24` (the merge) and the next commit, `59af0af`. I read:
- the task file and D-0067;
- both reports;
- the code: `Sources/GikhCore/GikhBaseNames.swift`, `Plugins/GikhPlugin/GikhBaseNames.swift`, `Plugins/GikhPlugin/GikhPlugin.swift`, `Sources/gikh/BuildCommands.swift` and `docs/b-to-c.md` §8.1 and §9.1;
- the locked tests, fixtures and `scripts/checks/W04.10.sh`.

**What I ran:** no package build and no app.
- One file-system probe, in a temporary directory under the job's scratch space on this APFS volume.
- The implementation's `key` function, copied verbatim into a stand-alone `xcrun swift k.swift`, run in the same scratch directory.

## 1. Does the code do what D-0067 says, and no more?

Yes.

**The shared check** (`problems(inGikhFiles:)`, `GikhBaseNames.swift:40-58`):
- The stem is the last path component without a trailing lower-case `.gikh`. Folders are ignored, as the test "folder names do not matter" requires.
- The comparison key is NFD, then Foundation `.caseInsensitive` folding, then NFD again.
- Each group of two or more clashing files becomes one `sameBaseName` problem. Its paths are kept as given and in input order.
- A file whose stem is the reserved one in any case is reported as `reservedName` and is not also grouped.
- Problems are ordered by the position of their first path.
- Every description is one line and names every path.

**Where it is called:**
- **The plugin** (`GikhPlugin.swift:16, 111`) runs the check on the target's `.gikh` inputs before any command exists, for both SwiftPM and Xcode. On any problem it throws one error, with one problem per line. Nothing is generated, not even the implicit-imports command. This matches D-0067 and its confirmed reading.
- **`gikh transpile-for-build`** (`BuildCommands.swift:118-122`) runs the check on its one input before reading it, so in effect only the reserved stem is refused. This also matches the confirmed reading.

**Generated names stay `<stem>.swift`.** The renaming of D-0066 is not built.

**The two copies** in `Sources/GikhCore/` and `Plugins/GikhPlugin/` are byte-identical (`cmp`), as D-0067 requires and W04.10 part D checks.

**One addition beyond D-0067:** `gikh compile` now runs the same check, so its reserved-name check is case-insensitive. See §4.

## 2. Do the tests pin the behaviour?

**Mostly yes.** The 11 unit tests in `W04_10_BaseNames.swift` pin:
- the grouping, including a file at the top of the target against a nested one, and three files in one group;
- the ordering of several groups and of reserved and same-name problems together;
- the reserved stem in three spellings of case;
- names close to the reserved one, which must not clash;
- the message: it names every path and is one line;
- folders not mattering, and stems that are prefixes of each other;
- Hebrew marks: different marks differ, two orders of the same marks are equal, and the presentation form U+FB31 equals its decomposition;
- NFC against NFD, and Latin É/é.

`W04.10.sh` adds real builds:
- **SwiftPM:** `x`/`x`, `x`/`X`, NFC/NFD, and `_gikhImplicitImports`;
- **Xcode:** `x`/`x`;
- **`transpile-for-build`:** `_GIKHimplicitImports`;
- the nested-names fixture builds and runs through both SwiftPM and Xcode with warnings as errors, and an error is reported at its `.gikh` line.

**An implementation these tests would wrongly pass.** If `key` used `lowercased()` (or simple case mapping) together with NFD instead of Foundation's full case folding, all 11 unit tests and the W04.10 builds would still pass. I measured how this APFS volume compares names (create one name, test whether the other exists):

| Pair | APFS | The implementation's `key` |
|---|---|---|
| `ß` / `ss` / `SS` / `ẞ` | equal | equal |
| `ﬁ` / `fi`, `ﬀ` / `ff` | equal | equal |
| `ſ` / `s`, Kelvin `K` / `k`, `Å` (U+212B) / `å`, Ohm / `ω` | equal | equal |
| `Σ` / `ς` / `σ`, `ǅ` / `ǆ` / `Ǆ`, `ᾳ` / `ᾼ`, `ŉ` / `ʼn`, `Ⅰ` / `ⅰ`, `Ａ` / `ａ`, `ⓐ` / `Ⓐ` | equal | equal |
| `İ` / `i` + U+0307 | equal | equal |
| `İ` / `i`, `ı` / `I`, `ı` / `i` | distinct | distinct |

All 23 pairs agree, so the implementation is right on this volume. The tests do not pin it, though: a `lowercased()` implementation would differ on `ß`, `ﬁ`, `ſ` and `Σ`/`ς`. For those names the generated files would overwrite each other on disk while the check stayed silent. That is the very collision D-0067 exists to prevent.

**The other cases asked about:**
- **Paths with a trailing slash.** A path ending in `/` gets an empty stem. The plugin only passes file URLs, and `transpile-for-build` normalises its input through `URL.path`, so this cannot happen in practice.
- **The extension `.GIKH`.** Both plugin paths select inputs only with the exact extension `gikh` (`sourceFiles(withSuffix:)` and `pathExtension == "gikh"`). So a file named `x.GIKH` is never an input and cannot collide.
- **A stem equal to the reserved one only after folding.** The key is applied to the reserved stem as well, and the tests cover three case spellings.

## 3. Was anything bent?

No.
- `git diff --stat 32791d7 HEAD -- Tests scripts Spikes` is empty: no locked file changed after the lock commit.
- `scripts/testlock.py verify --tree-only` reports "658 locked file(s) verified".
- The active test `Tests/GikhCoreTests/W04_10_BaseNames.swift` is byte-identical to the held `Tests/Fixtures/W04/same-name-held/held/W04_10_BaseNames.swift.txt` (`cmp`). Both have the same hash in `tests.lock`.
- The test file was locked against stubs that called `fatalError`, before the fix, so no lock change was needed.

I did not rerun `swift test` or W04.10; the brief asked me to avoid builds. The implementer's report records both passing, with `NO_COLOR=1` for W04.10. The colour dependence is task 0111 and is outside this verdict.

## 4. Is the implementer's extra choice sound (`gikh compile`)?

The choice itself is sound. `gikh compile` writes only `main.swift` in a private temporary directory, so in compile itself the reserved name cannot collide. Refusing the same names as the plugin keeps the two commands consistent: a file that compiles alone, but that the plugin would refuse, would confuse users. The change only makes the check stricter. Before, `compile` refused just the exact `_GikhImplicitImports`. No locked test asserted the old message; the implementer grepped, and so did I.

**But it is a behaviour change that D-0067 does not decide.** It is disclosed only in the implementation report (§2.4). It should be recorded in `DECISIONS.md`, as one sentence under D-0067. No test pins it.

## 5. Is the documentation accurate?

`docs/b-to-c.md` §8.1 and §9.1 match the code:
- the plugin checks before any command exists, and SwiftPM and Xcode behave alike;
- one error, with one problem per line;
- the key is canonical decomposition plus case folding;
- the reserved stem is refused in any case;
- `transpile-for-build` sees one file and refuses only the reserved stem, before reading;
- the two identical copies exist, and W04.10 compares them.

**One loose word.** §9.1 says "`swiftc` likewise refuses one file name used twice". `swiftc` compares names exactly, so it accepts `X.swift` beside `x.swift`; D-0067 itself notes this. The word "likewise" can be read as claiming more. Suggested wording: "`swiftc` refuses one exact file name used twice; the check is stricter".

## 6. Other observations, not part of this verdict

- **A duplicated constant.** `GikhPlugin.implicitImportsName` (`GikhPlugin.swift:30`, used for the generated file's name) and `GikhBaseNames.reservedStem` are two constants with the same value. If one changes without the other, the check would guard a name the plugin no longer writes. The plugin could use `GikhBaseNames.reservedStem`, which it already compiles.
- **A `.gikh` stem equal to a hand-written `.swift` in the same target** (`x.gikh` beside `x.swift`). `swiftc` rejects this with "filename used twice", naming only `x.swift`. D-0067 does not cover it. The error is loud but does not name the `.gikh` file; consider it for a later task.
- **The implementer's "smaller doubt"** (report line 108). The compiler's snippet for `B/y.gikh:4:5` shows the `func` line. That is consistent with `swiftc` printing the snippet from the generated buffer at the presumed line, which is one line off because of the directive line at the top of the Mode C file. The position the check requires (line 4) is correct. This is cosmetic, comes from W04, and is not task 0016's.
- **Colour.** W04.10 fails under coloured diagnostics unless `NO_COLOR=1` is set. That is known, and task 0111 covers it.

## Follow-ups

1. **New tests for full case folding.** Add unit tests where these pairs clash:
   - `ß` with `ss`;
   - `ﬁ` with `fi`;
   - `ſ` with `s`;
   - Kelvin `K` with `k`;
   - `Σ` with `ς`;
   - `İ` with `i` + U+0307.

   And where these pairs do **not** clash:
   - `İ` with `i`;
   - `ı` with `i`.

   APFS behaves this way on this machine (table above). These would be new files, not a lock change.
2. **Record the `gikh compile` change in `DECISIONS.md`**, under D-0067, and optionally add a test for it.
3. **Tighten "likewise"** in `docs/b-to-c.md` §9.1.
4. **Optionally, let the plugin use `GikhBaseNames.reservedStem`** instead of its own constant.

VERDICT: ACCEPT WITH FOLLOW-UPS
