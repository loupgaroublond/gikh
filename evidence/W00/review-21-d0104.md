# Review 21: lock change D-0104, `scripts/examples/w09-0.sh` (check W09.0)

Reviewer: reviewer-d0104 (independent; did not write the change). Date: 2026-12-01.

- Current file: `scripts/examples/w09-0.sh`, SHA-256 `06b39b8510fbcb41cbcb889497ff62e49df06d546418a670ab05e7318c4262c2`.
- Proposed file: `…/tmp/lockchange-d0104/scripts/examples/w09-0.sh`, SHA-256 `34d8458ce1969b33b32b61b20efef666f56cce04e0548e5742a41de9f1e9a4d8`.
- `diff`: lines 66-67 only. `cd "$ORIG" && find . … swiftc -typecheck` becomes
  `mkdir -p "$W/objects"; ORIG_ABS="$(cd "$ORIG" && pwd)"` and
  `cd "$W/objects" && find "$ORIG_ABS" … swiftc -c`. Nothing else differs.

Method: in scratch I ran both versions of the lines verbatim (`LIB`, `SWIFT_FLAGS` and module names
as the script and `lib.sh` set them, `-I .build/debug`, the cli app's `ArgumentParser.swiftmodule`
copied as the script does) on all five originals in `.mode-a/<app>/Sources`, then on small
synthetic projects. Swift 6.4.2, SDK MacOSX27.2. No `swift build`.

**Not measured:** `gikh scan` itself. The `gikh` in `.build/debug` is from 29 November and has no
`scan` command, and I did not rebuild. The scan results in `evidence/W08/0130-tests-report.md` §2
(1 false `+` line before, 6 real ones after) are therefore the tests author's, unverified by me. What
I verified is the cause (the store's contents) and, by reading the code, how the scan maps paths.

## 1. Is the claim about the current lines true? Yes.

"Own units" are the units that are not `.pcm-`, `.swiftmodule-` or `.swiftinterface-` units of the
SDK (the store also holds about 50-100 of those in both versions).

| app | sources | current lines: own units, file named | proposed lines: own units | time old / new |
|---|---|---|---|---|
| cli | 7 | 1 (`--PN2EFZHB2R3Y`): `TextTool.swift` | 7 | 2 s / 4 s |
| swiftui | 8 | 1 (`--356PHT6UP01G1`) | 8 | 6 s / 10 s |
| charts | 8 | 1 (`--24KNEE10D69XM`): `WeatherStore.swift` | 8 | 7 s / 10 s |
| swiftdata | 10 | 1 (`--2MU3B2PWQ0I69`) | 10 | 8 s / 17 s |
| viewer | 9 | 1 (`--WJYOCJR87Q3X`): `Workspace.swift` | 9 | 15 s / 12 s |

With the current lines each app has one unit, and it names one source file: the last in sort order
(read from the unit files of cli, charts and viewer). The charts unit name is the one the tests
author reports. So the scan in W09.0 sees one file per app, and "no `+` line" could pass while the
uses in the other 37 files are never looked at. The locked file is wrong, not the code under test.

## 2. Do the proposed lines give one unit per source file? Yes.

- All five apps: one `<File>.o-<hash>` unit per source, 42 units for 42 sources (table above),
  exit 0, empty `index.log`.
- Subdirectories, spaces and Yiddish names (synthetic project `מיין פּראיעקט/Sources` with
  `App.swift`, `Sub dir/Helper.swift`, `Sub dir/טיף/טיף.swift`, work directory `w 1 ווערק`): 3 units,
  each recording its file's own absolute directory (`…/Sources`, `…/Sources/Sub dir`,
  `…/Sources/Sub dir/טיף`). A relative `ORIG` (`Sources`, from the project directory) also gives 3.
- Paths and the later `--built`: the units record the source directory as `ORIG_ABS`, e.g.
  `/Users/…/gikh/.mode-a/charts/Sources` + `ComparisonScreen.swift`. The script passes the scan
  `"${ORIG%/Sources}" --built "$W/built"`. The scan makes recorded paths relative with
  `IndexStorePaths.rootPrefixes` (`Sources/GikhCore/ToolingIndex.swift:198`): the root as given,
  its symlink-resolved form, and the `/private` variants. `cd "$ORIG" && pwd` is the logical path,
  which equals the root as given in both branches (`$MODE_A/<app>/Sources`, and
  `$W/a/Sources` where `WORK` is already `pwd -P`). So the mapping holds by construction; `pwd`
  rather than `pwd -P` is the right choice here.
- `$W/built` still holds exactly one store (`$W/built/index`); the objects are in `$W/objects`,
  outside `--built` and outside the scan root, so the scan's "several index stores" refusal and its
  project-file listing are unaffected.

## 3. Does the change weaken the check? No; it is stricter in one respect.

- **Stricter:** `-c` runs the SIL diagnostics and code generation as well. A file with
  `let x: Int; print(x)` and `func f() -> Int { }` passes the current lines (exit 0) and fails the
  proposed ones (`error: constant 'x' used before being initialized`). I found nothing the old
  lines catch that the new ones do not. The five originals pass both.
- **Duplicate file names** in different subdirectories fail in both versions with the same error
  (`filename "Util.swift" used twice`), so the flat objects directory adds no new collision.
- **Warnings:** a warning-only file passes both, with the same 2 `warning` lines in `index.log`.
  The log goes to `$W/index.log` either way and is only read on failure.
- **Failure message:** unchanged text, "the original does not type-check"; after the change it can
  be printed for a file that type-checks and fails later. See §5.
- **Object files:** 7, 8, 8, 10, 9 `.o` files in `$W/objects` and nowhere else; `$W` is under
  `$WORK`, which `w09_cleanup` removes on exit. Nothing is written beside the sources.
- **Tree unchanged:** names, sizes and modification times of everything under `.mode-a` (without
  `cli/.build`) were identical before and after my ten compiles. The new lines no longer even `cd`
  into the originals.
- **Cost:** 53 s instead of 38 s for the five apps on this machine.

## 4. Side effects on the rest of the script: none found.

- `W` and `ORIG` are not changed. `ORIG_ABS` is new, assigned before its one use (safe under
  `set -u`), and used nowhere else; line 68 still uses `${ORIG%/Sources}`.
- Quoting: `"$W/objects"`, `"$ORIG_ABS"`, `find … -print0 | sort -z | xargs -0`; measured with
  spaces and Hebrew letters in both the source and work paths.
- If `cd "$ORIG"` failed, `ORIG_ABS` would be empty, `find ""` fails, and `pipefail` (set in
  `lib.sh`) sends the script to the existing failure branch.
- `bash -n` passes on the proposed file and on the corrected file below.

## 5. What else should change in the same lock change

Two wording changes, no change of behaviour, so the script is not reopened for them:

1. Line 62, the comment `swiftc -typecheck with indexing (no build output)`, becomes false: the
   lines now run `swiftc -c` and do write objects. A comment in a locked check that contradicts
   the command is how the next reader "restores" the bug.
2. Line 71, `the original does not type-check, so …` becomes `the original does not compile, so …`
   (see §3). Nothing in the repository matches on this message (searched scripts, docs, evidence).

Corrected full file: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/review-d0104/scripts/examples/w09-0.sh`,
SHA-256 `5ef35d2c62e5fc29d189845a13437dbbf95b9a886eb6ce294b23d518ae1142e2`. Against the proposed file it
differs only in:

```
62c62,63
<     # The index store of the original, for the scan: swiftc -typecheck with indexing (no build output).
---
>     # The index store of the original, for the scan: swiftc -c with indexing, one unit per source file
>     # (D-0103); the object files go to $W/objects, inside the work directory.
72c73
<         note_failure "$APP: the original does not type-check, so it has no index store for the scan"
---
>         note_failure "$APP: the original does not compile, so it has no index store for the scan"
```

Left alone on purpose (already so in the current file, not part of this change): the header's
"index stores from swiftc" is still true; `grep -E 'error:' | head -n 3` can print one diagnostic
twice in the compiler's new output style.

After the change W09.0 is expected to fail on the scan until the six real missing symbols of
`evidence/W08/0130-five-apps-scan-with-complete-stores.diff` are selected. That is the check
working, and the orchestrator should confirm it with a real run, since I did not run the scan.

Scratch: everything I built is deleted; only the corrected script remains.

VERDICT: APPLY WITH CHANGES — also correct the comment on line 62 (it still says `swiftc -typecheck … (no build output)`) and the failure message on line 71 ("does not type-check" → "does not compile"); corrected file SHA-256 5ef35d2c62e5fc29d189845a13437dbbf95b9a886eb6ce294b23d518ae1142e2
