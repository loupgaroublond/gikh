# Review 9: lock change D-0036 (two W04 app fixtures, two W01 spike fixtures, `Spikes/README.md`)

Reviewer: independent reviewer (claude-opus-5-5). I did none of the work under review.
Date: 2026-11-28.

## Content reviewed

The workspace `/Users/yankee/Documents/Projects/gikh/.worktrees/w04-impl` at HEAD `4e46e77`, with its uncommitted diff
(`git diff HEAD -- Tests Spikes` = the seven files below; modes unchanged, `build.sh` stays 755). The draft entry is
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0036-draft.md`.

| File | SHA-256 | git blob |
|---|---|---|
| `Tests/Fixtures/W04/builds/hello-app/project.yml` | `b978b731d5146602892dfb1998d53f22433d27222cd8e5dad2103f2f0065d132` | `b414ca96` |
| `Tests/Fixtures/W04/builds/hello-app/build.sh` | `dcfd770abf78d303c457b930f17b391fd6485430fcf47a91d28433c804167976` | `f35041df` |
| `Tests/Fixtures/W04/builds/error-app/project.yml` | `4f7b6729ada3f3b949fc6b7bee96e7d31965edae4deaf2532216c92d4d6bf2a9` | `367e8599` |
| `Tests/Fixtures/W04/builds/error-app/build.sh` | `964d6c2c01dacb818f8b782576372919328b8409a305b940c02c511658908f72` | `9bd5ade1` |
| `Spikes/plugin-hello/Sources/hello/main.gikh` | `ecb5e43c4f99a807871dd635556016802350eae505db3e0f0da1da7938687b5d` | `d7401201` |
| `Spikes/compile-hello/hello.gikh` | `01057ef33b0e4fa3b3656b7d330bc60d280e3acaa44d66b2292807e6bd7f2d21` | `975a2759` |
| `Spikes/README.md` | `87bbd90f024263b3206aae71e1977fd6bcb254a970cbbc1ef58e5e627de0da6e` | `03716173` |

**Scratch copy:** `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/r9/repo`.

- It is a `git clone` of the main repository at `4e46e77`, with tags fetched.
- The workspace's whole `git diff HEAD --binary` was applied to it (Sources, Plugins, docs, evidence and the seven files).
- `cmp` confirmed that every modified file is identical to the workspace's.
- The workspace has no untracked files.
- Nothing in the workspace or the main repository was modified.
- No app was launched. I did not run W04.4b, W01.6, W01.8, `launch-app.sh` or a full `check.sh`.

Scratch build:

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors` → `Build complete!`
- `NO_COLOR=1 swift test` → `Test run with 275 tests in 25 suites passed`

## (1) Are these genuine defects?

### App fixtures (paths, `--project-root`): yes, a fixture defect

I put the ORIGINAL four files (`git show HEAD:…`) into the scratch tree, alongside the implementer's code, and ran each
`build.sh` (`.build` cleared first).

- `hello-app/build.sh` exits 74.
- `error-app/build.sh` exits 74.
- Both print
  `xcodebuild: error: Could not resolve package dependencies: the package manifest at '…/r9/repo/Tests/Fixtures/Package.swift' cannot be accessed (… doesn't exist in file system)`.
- Neither log has a single compile step (`Compiling`/`CompileSwift`: 0).
- The generated pbxproj holds `relativePath = ../../../../..;` and `relativePath = ../wrapper;`. Resolved from
  `<fixture>/.build/xcode`, the first one names `Tests/Fixtures/`.

The failure is in package resolution, before any of the implementer's code runs, so the fixture is at fault.
xcodegen is 2.49.0.

### Spike `.gikh` files: yes, but it is not a locked W03 test that forces it

I ran the real `gikh transpile-for-build` from the scratch build on the HEAD versions:

- `orig plugin-hello main.gikh:7:16: error: Mode B writes an interpolation as /( , not \(` (exit 1)
- `orig compile-hello hello.gikh:14:16: error: Mode B writes an interpolation as /( , not \(` (exit 1)

Where the behaviour comes from:

- The rejection is thrown in `Sources/GikhCore/ModeBLexerCore.swift:458` (`.backslashInterpolation`).
- That file is W03 code. The implementer did not touch it: `git diff HEAD` lists no lexer file.
- It follows ML §5.3 with S0 in effect (mode-b-lexer §13 question 2).

**Correction to the brief's premise:** no locked W03 test pins this error. `W03_4_Strings.swift` lines 6–8 say the
`backslashInterpolation` cases were left out on purpose, pending the S0/S1 decision. What is locked is W03.3, which pins
that `/(` turns into `\(`, the direction the fix relies on.

The defect is still genuine and was not chosen by the implementer:

- The design fixed it before implementation: `docs/b-to-c.md` §9.5 at HEAD, and D-0030 item 8, require exactly these two
  edits.
- Under the other option, S1, `\(` in Mode B would mean a literal `/(`, so the original files would print the wrong text.

## (2) Minimal changes, and nothing weakened

### App fixtures, line by line

- Package paths `../../../../..` → `../../../../../../..` and `../wrapper` → `../../../wrapper`: the same targets, written
  relative to `.build/xcode`.
- Sources `Sources` → `../../Sources`: needed because `--project-root` rebases every spec path.
- Each `build.sh` gains only `--project-root "$FIXTURE/.build/xcode"`.

Nothing else changes. The scheme, target, dependencies, `SWIFT_VERSION`, xcodebuild flags and derived-data path are all
untouched.

**Built with the proposed files (scratch):**

- `hello-app/build.sh` exits 0 and prints the `.app` path.
  - Its only `warning:` is `appintentsmetadataprocessor … Metadata extraction skipped`. No `no rule to process` line.
  - The plugin's generated `main.swift` starts `#sourceLocation(file: "…/hello-app/Sources/main.gikh", line: 1)`.
- `error-app/build.sh` exits 65.
  - It has exactly one diagnostic `error:` line:
    `…/error-app/Sources/main.gikh:13:18: error: module '_פרוב_בליקן' has no member named 'ניט־דא'`.
  - Line 13 of the source is the deliberate `לאָז צאל = ״פרוב־בליקן.ניט־דא()`.
  - xcodebuild's "(3 failures)" are the build commands for that one error: SwiftCompile, SwiftEmitModule, and the
    project.

**Nothing written outside `.build/` (W04.6):**

- Before and after both builds I listed and SHA-hashed every file and directory under `Tests/Fixtures/W04/builds` and
  `Spikes`, pruning only `.build`. The two listings are identical.
- `git status --short --ignored` differs only by `hello-app/.build/` and `error-app/.build/`.
- `--project-root` therefore writes nothing beside the sources, and no `wrapper/.swiftpm` appeared.

**`EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` is not vacuous:**

- The code really comes from the `.gikh` file:
  - `HelloW04.app/Contents/MacOS/HelloW04.debug.dylib` contains the UTF-8 bytes of `שלום, גיך!` and of the type name
    `״באגריסונג`.
  - Those appear only in the fixture's `.gikh` sources (and `hello-package/expected-output.txt`), not in the wrapper or
    `Sources/`.
  - The `.app` holds no `.gikh*` file.
- The error app still fails on line 13 (above), so the `.gikh` is still compiled.
- Negative control: removing just those three lines from `hello-app/project.yml` brings back
  `warning: no rule to process file '…/hello-app/Sources/main.gikh' of type 'text'`. The setting therefore does what
  D-0031 item 1 decides, and D-0031 explicitly says that the fixtures get it through a reviewed lock change.

**Spikes:**

- For both changed files, the generated Swift after the `#sourceLocation` line is byte-identical (`diff`) to the ORIGINAL
  file. B→C turns `/(` back into `\(`, so what is compiled is unchanged except for the directive.
- `expected-output.txt` is untouched, so W01.4 and W01.5 prove the same thing as before.

**Checks in the scratch tree** (W04 scripts read-only from `.worktrees/w04-checks`, with `GIKH_ROOT` set):

| Check | Result |
|---|---|
| W04.4 | `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind` |
| W04.5 | `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13` |
| W04.6 | `all five fixture builds behaved as required and left every file outside .build/ unchanged` |
| W01.4 | `plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged` |
| W01.5 | `gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source` |
| W01.7 | `both builds failed and named the .gikh file and line of the deliberate error` |

**What I could not test:** W04.4b, the GUI check on the Xcode path, was not run, as instructed. The xcodebuild part of
that path is covered by the hello-app build and the binary-content check above.

## (3) The README hunks

Keep all three.

- The first is the sentence BC §9.5 asks for.
- The second replaces "is otherwise the file's contents" with "followed by the file's B→C output". The old sentence
  became false with the real B→C (it is true only up to the `/(` flip), and the new one is accurate.
- The third drops "stub", which is false now.

The README is the contract between the fixtures and the W01 checks. Leaving two statements in it that are now false would
be worse than two small extra hunks, and neither changes what any check asserts.

**Note:** the first-line comments of the two changed `.gikh` files still say "Mode C". This is cosmetic and was rightly
left alone to keep the diff minimal.

## (4) Draft D-0036 text

The draft names all seven locked paths, and its items 1–3 match the diffs exactly: the three paths, `--project-root` in
both `build.sh` files, the three-line setting, the two `\(` → `/(` edits and the three README hunks. "Nothing else …
changes" and "No assertion of any test or check is changed" both hold.

Two text corrections (should-fix, wording only):

- **Item 1, direction.** "so Xcode looked for the packages two levels too high" should be "two levels too deep (in
  `Tests/Fixtures/` instead of the repository root)". From `.build/xcode`, `../../../../..` stops at `Tests/Fixtures`,
  which is two levels below the root, not above it.
- **"Why", item 2.** The `EXCLUDED_SOURCE_FILE_NAMES` setting did not stop W04.5 or W04.6 from passing. It is required by
  D-0031 and asserted by W04.4b. Say so, instead of folding it into "Each of these stopped an acceptance check …".

## (5) Commit and relock sequence

Replayed with plain git in the scratch copy:

1. The D-0036 entry appended to `DECISIONS.md` (`Reviewed by:` filled for the simulation), committed alone.
2. The four `Tests/Fixtures/W04/builds/…` files, committed alone.
3. The three `Spikes/` files together with the rest of the implementer's non-test changes (Sources, Plugins, docs,
   evidence).
4. `python3 -I scripts/testlock.py relock D-0036 <the seven paths>` → `233 entries`, then the manifest committed alone
   with `Lock-Change: D-0036` (7 lines changed).

Results:

- **Current verifier:** `lock: 233 locked file(s) verified`, exit 0.
- **`check.sh --only W00.3`:** PASS LOCK, PASS W00.3, PASS LOCK-AFTER. **FAIL LOCK-PINNED**, for a reason that predates
  D-0036 (next point).
- **Pinned `w03-done` verifier:** 6 problems.
  - 5 × `uncommitted new file under a locked directory: Tests/Fixtures/W04/builds/wrapper/Sources/״פרוב־בליקן/בליקן.swift`
    and similar paths.
  - 1 × a rule-7 false positive on commit `1890416` (quoted non-ASCII name).
  - These are the non-ASCII quoting bugs that D-0028's `-z` fixed.
  - The problem list is **byte-identical** before D-0036 (at `4e46e77`) and after the replay, so D-0036 adds nothing.
  - **It is also red on the current main line:** in a fresh clone of main at `8a50f79`, the pinned verifier reports the
    same 6 problems, while the current verifier reports `240 locked file(s) verified`.
  - LOCK-PINNED stays red until a `w*-done` tag carries the D-0028 verifier. The orchestrator should know this, but it is
    not a defect of D-0036.

## Findings

- **Blocking:** none.
- **Should-fix (text):** the two D-0036 wording corrections in (4).
- **Notes:**
  - The premise "locked by W03's tests" is not right. The `\(` rejection is W03 lexer behaviour under ML §5.3 (S0), and
    it was prescribed for these files by BC §9.5 and D-0030 item 8, but W03.4 deliberately does not pin it.
  - LOCK-PINNED is red on the main line for a reason that predates D-0036 (see (5)).
  - The "Mode C" first-line comments in the two spike files are stale.

## Sign-off

D-0036 is signed off for the seven files with the SHA-256 values above, and for the draft entry with the two wording
corrections in (4).

VERDICT: SIGN-OFF — D-0036
