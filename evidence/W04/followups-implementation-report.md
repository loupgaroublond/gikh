# W04 follow-up implementation (tasks 0072, 0073; D-0039)

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/w04-followups. Changed: `Sources/GikhCore/Diagnostics.swift`, `Sources/gikh/BuildCommands.swift`, `docs/b-to-c.md`, this report. Nothing under `Tests/`, `scripts/`, `Spikes/` was edited. (One read-only `jj st` was run; it snapshots the working copy, nothing else.)

## Task 0073 — Diagnostics.swift
In `DiagnosticRewriter.init`, per map, collect the `swiftText`s of `name` entries and of `keyword` entries. A keyword-table row is now merged into the file's names only if, as before, its English is not a fallback/module `swiftText`, **and** it is not (a `name` text and not a `keyword` text). Fallback/module rule and run scanning are unchanged. Per-file, so a name in one file does not affect another.

## Task 0072 — BuildCommands.swift
- swiftc runs with `currentDirectoryURL` = the caller's working directory (was the temporary directory), so `-I lib -L lib` after `--` resolve as written.
- swiftc links to `<tmp>/executable`; on status 0 gikh creates the `-o` file's directory, replaces any existing file, and moves the executable there. On failure nothing is written to the working directory. The temporary directory is still removed by the existing `defer`.
- Why the move: with only the directory change, W04.7 failed with `ld: open() failed, errno=2` for `cwd/out/hello` — the linker does not create `out/`, and the script expects `out/hello` to appear. Creating `out/` before linking would leave an empty directory on a failed build ("nothing may be left in the working directory"), so linking in the temp directory and moving on success satisfies both.

## docs/b-to-c.md
- §6.3 step 3.2: the exception (name entry and no keyword entry → left as written), with D-0039's two known limits.
- §8.2 step 2: swiftc runs in the caller's working directory, links to `<tmp>/executable`, moved to `-o` on success (directory created); nothing written on failure.

## Choices D-0039 did not settle
1. `gikh compile` creates the directory of `-o` (needed by W04.7's `-o out/hello`), and links in the temporary directory and moves the result, so a failed build leaves no directory or partial file. An existing file at `-o` is replaced. Should go into DECISIONS.md under D-0039 or a new entry (I did not edit DECISIONS.md; not in my brief).

## Results (NO_COLOR=1, foreground)
- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warnings.
- `swift test -Xswiftc -warnings-as-errors`, last lines:
  ```
  ✔ Suite W02_11_OtherInvisibleCharacters passed after 1.612 seconds.
  ✔ Test run with 287 tests in 26 suites passed after 1.613 seconds.
  ```
- W04.1 exit 0: `6 goldens type-check against the prelude modules`
- W04.2 exit 0: `negative control: problems.yaml was refused with exit 1`
- W04.3 exit 0: `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines`
- W04.4 exit 0: `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind`
- W04.5 exit 0: `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13`
- W04.6 exit 0: `all five fixture builds behaved as required and left every file outside .build/ unchanged`
- W04.8 exit 0: `12 W04_7_ tests ran and passed`
- **W04.7 exit 1**: `the working directory holds something other than lib/ and out/hello after gikh compile` (script defect, below)
- W01.4 / W01.5 / W01.7 (need `GIKH_ROOT` set; run with `GIKH_ROOT=$PWD`), all exit 0:
  `plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged` /
  `gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source` /
  `both builds failed and named the .gikh file and line of the deliberate error`
- Afterwards removed `Spikes/plugin-error/.build`, `Spikes/plugin-hello/.build`, `Spikes/xcode-error/.build` (left by W01.4/W01.7); `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d` prints nothing.
- `python3 -I scripts/testlock.py verify --tree-only`: exactly `file is not locked: scripts/checks/W04.7.sh`, `file is not locked: scripts/checks/W04.8.sh` (2 problems), nothing else.

```
6c3309a405da8c95f58921d9a4cd9580bad40ceb76ea3d6e5a45f297341f79be  scripts/checks/W04.7.sh
b6d493fb34130af6a437b6887d9671ee0844a99b00e090a61e6d2598709b0909  scripts/checks/W04.8.sh
```
(Same as in followups-tests-report.md.)

## Scripts I believe are wrong
**W04.7.sh line 43** (expected working-directory listing). The script's own wrapper build (line 29–31, `swiftc ... -emit-module -emit-module-path "$WORK/cwd/lib/_פרוב_יסוד.swiftmodule"`) writes, besides the two files the listing expects, `lib/_פרוב_יסוד.abi.json`, `lib/_פרוב_יסוד.swiftdoc` and `lib/_פרוב_יסוד.swiftsourceinfo` (Swift 6.4.2; reproduced on its own, without gikh, in a fresh directory). The diff it prints is exactly those three files; gikh writes none of them.

Fix I would make (either):
- add the three files to the `printf` on line 43:
  `printf '%s\n' ./lib ./lib/_פרוב_יסוד.abi.json ./lib/_פרוב_יסוד.swiftdoc ./lib/_פרוב_יסוד.swiftsourceinfo ./lib/_פרוב_יסוד.swiftmodule ./lib/lib_פרוב_יסוד.a ./out ./out/hello | LC_ALL=C sort > "$WORK/want.txt"`
- or, more robust across Swift versions: record `find . -mindepth 1 | LC_ALL=C sort` of `cwd` right after the wrapper build, and expect that listing plus `./out` and `./out/hello`.

With the first fix applied to a scratch copy (outside the workspace, run with `GIKH_ROOT` set to the workspace), every later step passes, including the TMPDIR-empty check:
`gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; only lib/ and out/hello are in the working directory and TMPDIR is empty`

Minor, not a failure: W04.8.sh line 2 (`# name:`) describes the withdrawn first version of D-0039 item 2 ("only when the file's source map has that keyword"); the script's checks are right.

VERDICT: NOT DONE — 287 tests pass and all other checks pass, but W04.7.sh fails at its line 43 listing (script defect: swiftc -emit-module's extra files in lib/), which I may not edit
