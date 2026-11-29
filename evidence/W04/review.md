# W04 review: independent check of B→C, the build plugin and `gikh compile` at `e232bbe`

Reviewer: `reviewer-w04` (claude-opus), who did none of the W04 work. Tree: jj workspace
`.worktrees/w04-review` at `e232bbe`. Scratch: `$CLAUDE_JOB_DIR/tmp/w04-review/` (probe
templates, the generator `tools/mk.py`, the map verifier `tools/verify.py`, logs). GUI hold in
force: no `.app` was launched and no screenshot was taken. W04.4b, W01.6, W01.8,
`launch-app.sh` and the full `check.sh` were **not** run.

## 1. What I ran and what I saw

| Command (all with `NO_COLOR=1`, in the foreground, from the review tree) | Result |
|---|---|
| `swift build --build-tests -Xswiftc -warnings-as-errors` | exit 0, 0 `warning:` lines |
| `swift test -Xswiftc -warnings-as-errors` | exit 0, `Test run with 275 tests in 25 suites passed`, 0 warnings; suites W04_0, W04_1, W04_2, W04_3, W04_5 all passed |
| `bash scripts/checks/W04.1.sh` | exit 0: 9 W04_1_ tests passed; 6 goldens decoded and type-checked against the prelude modules |
| `bash scripts/checks/W04.2.sh` | exit 0: W04_2_ suite passed; `fallbacks --check` on `tasks/` and the tracked yaml files passed; the negative control (`problems.yaml`) was refused with exit 1 |
| `bash scripts/checks/W04.3.sh` | exit 0: 10 W04_3_ tests; a clean `swift build` of hello-package; map verified, 65 entries, every Mode C token mapped, 15 lines |
| `bash scripts/checks/W04.4.sh` | exit 0: swift build and `gikh compile` both printed exactly `expected-output.txt`; generated `main.swift` has `import _פרוב_יסוד`; nothing left behind |
| `bash scripts/checks/W04.5.sh` | exit 0: `gikh compile` gives `…/error-compile/main.gikh:4:23: error: module '״פרוב־יסוד' has no member named 'ניט־דא'`; xcodebuild gives `…/error-app/Sources/main.gikh:13:18: error: …` |
| `bash scripts/checks/W04.6.sh` | exit 0: all five fixture builds (swift build, 2× gikh compile, 2× xcodebuild) left every file outside `.build/` unchanged |
| `python3 -I scripts/testlock.py verify` (after the checks had cleaned up) | `lock: 240 locked file(s) verified`, exit 0 |
| `shasum -a 256 -c evidence/W04/check-scripts-locked.sha256` | all 7 scripts `OK` |
| `bash Tests/Fixtures/W04/builds/hello-app/build.sh` (the non-GUI half of W04.4b, built only) | exit 0; the last line is the `.app` path under `hello-app/.build/DerivedData`; `-warnings-as-errors` is on all 3 swift-frontend lines for `-module-name HelloW04`; the only `warning:` line is `appintentsmetadataprocessor … Metadata extraction skipped`; the generated `main.swift` starts with the `#sourceLocation` for `Sources/main.gikh`, has `import _פרוב_בליקן` and `var body:` on lines 5 and 15; `main.gikhmap` is beside it; no `.gikh` in Products. I removed `.build` afterwards, and the lock then verified again. |

During the check run, `testlock.py verify` (run at the same time) listed SwiftPM checkout files
under `Tests/Fixtures/W04/builds/hello-package/.build/` as "not locked". That is a race with a
build in progress. After each check's `cleanup_fixtures` trap it verifies clean. Nobody should
run the lock verifier and a fixture build at the same time.

## 2. The criteria

### W04.1: agree
- The locked suite compares all six goldens scalar for scalar and byte for byte. The check also
  type-checks every decoded golden with `swiftc -swift-version 6 -warnings-as-errors` against the
  prelude modules, so a golden that is wrong Swift cannot pass.
- **Circularity.** The goldens came from the designer's reference implementation. I read every
  golden against `docs/b-to-c.md` §2–§4. All of these match the rules:
  - keywords become English, names stay as written, and `_פרוב` replaces `״פרוב` only at the
    import and the qualification;
  - `״סארט` after a dot becomes `Type`, and in type position too;
  - the `body` fallback applies only in conformance blocks, `#if` clauses included;
  - the slashes are flipped back, and string, comment and regex text is untouched;
  - `crlf` keeps `\r\n` and the lone `\r`.
- I then ran the real tool on 17 inputs of my own, written with the real keyword table (§3). Every
  input that should compile did compile, ran, and printed the right output. So the corpus and the
  implementation do not agree only with each other.

### W04.2: agree
- **The fixture.** The suite and `fallback.gikh` cover all of these:
  - conformance by struct, class, enum and extension;
  - a member type (`״פרוב.״סצענע`);
  - `#if` and `#else`;
  - a nested type that does not conform;
  - parameter, label, local and global uses of the same word;
  - a member reference.
- **My probe (p11)** added these, and each behaved as the design says:
  - nested types that conform at two depths are renamed;
  - an outer non-conforming `var גוף` stays;
  - a local `let גוף` inside a conforming type's `body` stays;
  - `func גוף()` and a local in a non-conforming type stay;
  - an enum, a class and an actor that conform are renamed;
  - conformance through an extension is renamed;
  - a plain extension of a type that conforms elsewhere is not renamed. This is the documented
    limit (§4.3), and the compiler reports the missing `גוף` at the conformance line.
  - `זיך.גוף` stays and fails to compile. This is the documented limit too.
- **Task references.** `gikh fallbacks --check` passed on the tracked yaml files against
  `tasks/`. The negative control fails as it should.

### W04.3: agree
- **The directive.** There is exactly one directive, at Mode C line 1, and Mode B line L is
  Mode C line L+1. My verifier (`tools/verify.py`) checked every probe output against the map:
  - each entry's `swiftText` is at its byte column and each `gikhText` is at its scalar column;
  - `swiftLine == gikhLine + 1`;
  - every non-blank Mode C byte is covered;
  - the line-end count and kinds match.

  All 17 probes passed, including multi-line strings, block comments that span lines, CRLF, no
  final newline and an empty file. W04.3's script checks the same invariants on the real
  `.gikhmap` that the plugin writes into `.build/`, plus ten exact keyword and module entries
  written independently by the check writer.

### W04.4: agree pending GUI
- **`swift build` and `gikh compile`:** proven by W04.4. Then I proved that the plugin really
  compiles the `.gikh` file. In a scratch copy of hello-package (with the manifest paths made
  absolute) I changed the string to `"געענדערט /(נאמען) /(1 \ 1)?"`. `swift build` then printed
  `געענדערט גיך 1?`, so the interpolation and the division came through B→C. Next I put a
  deliberate unknown name on line 12. SwiftPM reported
  `…/plugcopy/Sources/hello/main.gikh:12:12: error: cannot find 'ניטאָ־באגריסונג' in scope`.
  I also added a second, differently named `.gikh` file to the target (`sub/other.gikh`, which
  imports the wrapper). The target built, and the call into it printed `צווייטע טעקע`. An error
  in it was reported at `other.gikh:3`.
- **`xcodebuild`:** the build half is proven, by W04.6 and by my run of `hello-app/build.sh` (§1).
  The launch, the 10 seconds alive and the screenshot are not proven yet.
- **W04.4b, read line by line.** Compared with W01.6, which was accepted, it does everything
  W01.6 does:
  - exactly one `.gikh` file and no `.swift` file in `Sources`;
  - a clean build;
  - `-warnings-as-errors` must appear in the log;
  - the `.app` named on the last line must exist inside the fixture;
  - `launch-app.sh … 10 <png>`: the app must start, still be running after 10 s, have an
    on-screen window, give a non-blank capture of at least 100×100 with 8 or more colours, and
    stop again;
  - a PNG sanity check;
  - with `GIKH_SAVE_EVIDENCE=1`, the screenshot is copied to `evidence/W04/hello-app.png`.

  It adds two things:
  - **no stray `warning:` line:** only the `appintentsmetadataprocessor` line is allowed;
  - **B→C really reached Xcode:** the generated `main.swift` under DerivedData names this
    `main.gikh`, imports `_פרוב_בליקן`, and has `var body:` on lines 5 and 15.

  It cannot pass vacuously: every step fails closed.

  Two weaknesses, which W01.6 shares:
  - the `-warnings-as-errors` grep is not tied to the app module, but I confirmed by hand that it
    is on `HelloW04`;
  - the screenshot's content is not checked.
- **What remains:** when the GUI hold lifts, run `GIKH_SAVE_EVIDENCE=1 bash scripts/checks/W04.4b.sh`.
  Then look at `evidence/W04/hello-app.png`: it must show a window with `שלום, גיך!`.

### W04.5: agree
- **Through `gikh`:** `4:23` is right. I counted the scalars by hand: RLM, four spaces, RLI,
  `לאָז`, a space, `רעזולטאט`, ` = `, then `״` at 23, where swiftc's byte column 28 points (the
  base of the member access). Both Yiddish names are in the message, and no line names
  `main.swift` or the temporary directory.
- **Through xcodebuild:** `main.gikh:13:…`.
- **My probes:** every column was right when counted by hand. They covered:
  - pointed letters and ײַ before the error;
  - markers;
  - an FSI before a string;
  - a column after a fallback rename (`גוף`→`body`) and after a module rename;
  - an error inside an interpolation in a multi-line string (`4:19`);
  - an escape error inside a multi-line string (it maps to the scalar after `\`, as swiftc
    points);
  - syntax errors (`2:16`, `2:12` from swiftc's `12`, `6`);
  - CRLF, no final newline;
  - a warning that quotes `try` (shown as `פּרובירן`).

  Mode C keywords quoted in messages come back in Yiddish (`'איז' test is always true`,
  `property … is 'הפֿקר'`). See finding S2 for the one wrong case.

### W04.6: agree
- The snapshot covers every regular file in the repository, ignored files included. Only `.git`,
  `.jj`, the top-level `.worktrees` and directories named `.build` are pruned. It is taken
  before and after all five builds, so it cannot pass vacuously.
- `gikh compile` is also checked with an empty working directory and an empty `TMPDIR`.
- `git status --short --ignored` in the review tree after everything showed only `.build/` and
  `.jj/`.

## 3. Probes

`«x»` is the real Yiddish keyword for `x`, from `CompiledKeywordTable.swift`. Each input was built
by `tools/mk.py` from explicit code points, run through `gikh transpile-for-build`, checked with
`tools/verify.py`, then compiled with `gikh compile` and run.

| # | Input | Expected | Got |
|---|---|---|---|
| p01 | Every keyword class the corpus lacks, in one program: `protocol`/`associatedtype`/`Self`/`get`/`set`/`willSet`/`didSet`, `enum`/`case`/`switch`/`default`/`where`/`fallthrough`/`nil`, `public final class`, `private`/`fileprivate`/`internal`, `lazy`, `weak`, `unowned`, `required`/`convenience` `init`, `deinit`, `subscript`, `typealias`, `extension`+`mutating`, `prefix`/`infix` `operator` + `precedencegroup`/`associativity`/`left`/`higherThan`, `actor`, `throws`/`rethrows`/`throw`/`guard`/`else`/`try`/`do`/`catch`, `inout`, `some`, `any`, `repeat`/`while`, `break`/`continue`, `for`/`in`/`where`, `defer`, `is`/`as`, `true`/`false`, `#if`/`#elseif`/`#else`/`#endif`, `#available` (64 lines) | compiles and prints the right values; map complete | compiled; output correct (`גרויס גאָרנישט גאָרנישט -5 12 2`, `פֿאַר 3`/`נאָך 4`, `מעק`, `פֿאַראַן`, …); 629 entries OK |
| p02 | Contextual keyword words as names: `«set»`, `«get»`, `«some»`, `«each»`, `«left»`, `«safe»`, `«package»`, `«actor»`, `«async»`, `«mutating»` as constants; `«in»`/`«for»` as argument labels; `«optional»` as a member; `«none»` as an enum case | compiles as Swift would | compiled and ran (`55 3 2`, `קײנס אַ`). `«var» «default»` fails exactly as `var default` does in Swift, with the message `keyword 'געוויינטלעך' cannot be used as an identifier here` |
| p03 | Strings: interpolation with nested string and division, `\t \\ \" \u{5D0}` escapes, a `/` in text, `#"…/#(א) /(א)"#`, `##"…/##(א)"##`, a multi-line string with interpolation and a `\` line continuation, a raw multi-line string, triple-nested interpolation | text unchanged except `/(`→`\(` | all correct; output exact. `/(` in raw-string text stays `/(` (as the design says) |
| p04 | A block comment over 3 lines with a nested comment and `/( \ /` inside; a multi-line string with interpolation; an error on line 8 | line L→L+1; error at 8:15 | correct (`8:15`) |
| p04′ | The same with markers on every line (my generator), so `"""⁩` puts a PDI after the opening delimiter | marker is string text (ML §4.1) | it is string text, and swiftc rejects it: `multi-line string literal content must begin on a new line`. See N3 |
| p05 | CRLF and a block comment over two lines; type error on line 4 | `\r\n` kept; 4:15 | correct; `od` shows `\r\n` kept, the directive line ends in `\n` |
| p06 | No final newline; error on line 2 | no added newline; 2:18 | correct |
| p07 | Empty file | the directive alone; compiles | correct; runs |
| p08 | Unknown name inside `/(…)` in a multi-line string | 4:19, Yiddish name | `4:19: error: cannot find 'ניטאָ־דאָ' in scope` |
| p09 | `אָ־בֿ` and `פֿײַן` (pointed, ײַ) before errors, an FSI before a string | 2:24, 2:31, 2:37 | exactly those |
| p10 | Syntax errors (`פֿונקציע פֿ( {`) | mapped from swiftc 12 and 6 | 2:16 and 2:12, correct |
| p11 | Fallback contexts (see W04.2) | as §4.2/§4.3 | as designed, including the two documented limits |
| p12 | Two imports of Yiddish-named modules (`״מאָד־א`, `״מאָד־ב`, static libraries built by me), `import struct ״מאָד־א.״קעסטל`, qualified type and qualified calls to a function both modules declare | `_מאָד_א`/`_מאָד_ב` at the import and the qualification; compiles | correct; prints `א ב 1 1`. **With `-I lib` (relative) after `--` it fails**: S1 |
| p12′ | A type I named `״טיפּ` (the keyword word for `Type`) used qualified | §3.4: `Mod.״טיפּ` → `Mod.Type` | that is what happens, as with Swift's own `Mod.Type`. A documented-limit candidate (N6) |
| p13 | RLM inside a name (`א⟨RLM⟩ב`) | refused with its position | `1:9: error: bidi marker U+200F inside a token`, exit 1, nothing written |
| p14 | `«#sourceLocation»(…)` in the source | refused | `2:1: error: #sourceLocation cannot be used in a .gikh file`, exit 1 |
| p15 | `9 \ 3`, `\=`, key path `/״פּ.ז`, `/.ז`, `map(/.self)`, `/` and `\\` in a string, `// … / \ /(` comment, regex `#/[א-ת]+\d/#`, `Regex("a/b")` | division, key paths and interpolation flipped back; text, comment and regex unchanged | exactly; runs (`3 4 7 6 … true`) |
| p16 | Error after a fallback rename and after two module renames on one line | columns of the Mode B tokens | 3:46, 4:32 (`+`), 4:67, all correct |
| p17 | Latin `[1].copy()` and an enum case `none` (typed as written) | messages name what was written | **`no member 'קאָפּירן'`**, **`'Optional<״ע>.קײנס'`**: S2 |
| plug | Scratch copy of hello-package: string changed; deliberate error; a second `.gikh` file with another stem; a second `main.gikh` in `sub/` | output changes; error at `main.gikh:12`; multi-file works; same stem collides (0016) | `געענדערט גיך 1?`; `main.gikh:12:12` (a Mode C byte column via SwiftPM, as designed); `צווייטע טעקע`; `error: Multiple commands produce '…/GikhPlugin/main.swift'` |

## 4. Nothing was bent

- **The lock.** `testlock.py verify` passes, and the seven check scripts match
  `check-scripts-locked.sha256`.
- **Locked tests since the test writer.** Between the test writer's commit `1890416` and
  `e232bbe`, the only files under `Tests/` that changed are:
  - `Tests/tests.lock`;
  - the two app fixtures' `project.yml` and `build.sh`, which are D-0036 items 1 and 2.

  Those diffs only change paths, add `--project-root` and add `EXCLUDED_SOURCE_FILE_NAMES`. No
  `.swift` test file and no golden changed. The spike change (`951edbf`) is `\(`→`/(` in two
  spike files plus the README, as D-0036 item 3 says.
- **No skips.** There is no `.disabled`, `withKnownIssue` or skip in the tests. The W04 suites
  have 49 `@Test` declarations.
- **No special-casing.** There is no special-casing of fixture names or contents in
  `Sources/` or `Plugins/`: a grep for fixture paths, words and names found nothing outside
  comments.
- **Doc edits.** `e232bbe` also edits `docs/b-to-c.md` and `docs/w04-test-plan.md`. These are
  clarifications recorded in D-0038, plus the D-0036 paths. No rule was relaxed.
- **The plugin really runs `gikh`.** See W04.4 and the `plug` row above. The build plugin hands
  `<stem>.swift`, written by `gikh transpile-for-build`, to the compiler. Changing the `.gikh`
  file changes the program.

## 5. D-0037

- `w03-lock-done` is a lightweight tag on `b25682ba417b…`.
- `git show w03-lock-done:scripts/testlock.py | shasum -a 256` gives
  `c90a498af202feb2bb503a49b430848499437bfee76ffa709c2ce0de07c7615b`. That is the hash signed in
  `evidence/W00/review-8-d0028.md`, and it equals the current file.
- `git log w03-lock-done..e232bbe -- scripts/testlock.py` is empty.
- `check.sh` takes `git tag --list 'w*-done' | sort | tail -n 1`, and `w03-lock-done` sorts after
  `w03-done` and before any `w04-done`.

**Sound.** The pinned copy is byte-identical to a reviewed verifier, and nothing edited the
verifier after it. It also fixes the real defect of reading quoted non-ASCII names. The residual
weakness is the one D-0012 accepts: a tag is mutable and any `w*-done` name moves the pin.
Cheap hardening: make `pinned_lock` also check the copy's SHA-256 against a list of
reviewer-signed hashes.

## 6. The open follow-ups

- **Task 0016.** Reproduced: two `main.gikh` files in one target fail the build with
  `error: Multiple commands produce '…/GikhPlugin/main.swift'`. The failure is loud, not silent,
  and no W04 criterion involves two files with one stem, so deferring it is right for W04.
  - It must be fixed before W09: real apps will have same-named files in different folders.
  - The task's frontmatter still says `waypoint = "W04"`. Retarget it (W08 or W09), or the open
    task may block the W04 tag in the task validator's eyes.
- **D-0038.** I agree with items 1–4 and 6–9.
  - **Item 5: I disagree with part of it.** Running swiftc with its working directory set to the
    temporary directory breaks every relative path passed after `--` (S1).
  - **Item 10.** I agree that it needs the user's eye. I would stop at the package or repository
    root.
- **The "known limits" list (implementation report §7) is incomplete.** It lacks:
  - S1, the relative-path breakage;
  - S2, wrong Yiddish words in rewritten messages;
  - N3, a marker after an opening `"""` becomes string text and breaks the build, which W05's
    `fmt` must never produce;
  - N5, through SwiftPM the column is Mode C's byte column (documented in BC §6.1 but not listed
    here);
  - N6, a type whose name is a metatype keyword word is unusable after a dot, as in Swift;
  - N7, English (Latin) keywords and names typed in Mode B pass through silently (`print`,
    `try!`), and nothing flags them yet.

## 7. Findings

**Blocking:** none.

**Should fix:**

- **S1. `gikh compile` resolves relative paths after `--` against its temporary directory.**
  `Sources/gikh/BuildCommands.swift` sets `swiftc.currentDirectoryURL = temporary`. The `-o`
  path and the input are made absolute, but the swiftc arguments are passed through verbatim.
  - Reproducer:
    `cd probes && gikh compile p12_modules.gikh -o out/x -- -I lib -L lib -l_מאָד_א -l_מאָד_ב`
    gives `p12_modules.gikh:1:13: error: no such module '״מאָד־א'`, exit 1.
  - The same command with `-I $PWD/lib -L $PWD/lib` succeeds.
  - Every check passes absolute paths, so none sees this.
  - Fix: run swiftc in the caller's working directory. swiftc writes only `-o` and its own
    temporaries, and W04.4/W04.6 already check that the working directory stays empty.
- **S2. The diagnostic rewriter puts keyword Yiddish into names that were not keywords.**
  `docs/b-to-c.md` §6.3 step 3.2 maps every keyword table row's English to its Yiddish inside
  quotes. Many rows are contextual keywords that are also ordinary API or user names (`copy`,
  `none`, `each`, `left`, `get`, `set`, `optional`, `package`, …).
  - Reproducer (p17): Mode B `«let» א = [1].copy()` gives
    `error: value of type '[Int]' has no member 'קאָפּירן'`.
  - Reproducer: `«case» none` gives `'Optional<״ע>.קײנס'`.
  - The message then names a word that appears nowhere in the source.
  - The code does what the spec says, so the spec should change. Replace a run only when the map
    has a `keyword` entry with that `swiftText`. Or exclude runs that are a `name` entry's
    `swiftText` in the map. Or limit step 3.2 to reserved (non-contextual) keywords.

**Notes:**

- **N1.** W04.4's three paths use two programs: the CLI hello for `swift build` and
  `gikh compile`, and the SwiftUI hello for `xcodebuild`. Xcode needs an `.app`, so this is
  reasonable. Both have Yiddish keywords and ״ and ־ in names.
- **N2.** In W04.4b, as in W01.6, the `-warnings-as-errors` grep is not tied to the app module,
  and the screenshot's content is not checked. I confirmed the flag by hand. Look at the saved
  PNG.
- **N3.** A line that opens a multi-line string cannot end in a PDI: the marker becomes string
  content and swiftc refuses it (p04′). This belongs in W05's `fmt` rules and tests.
- **N4.** D-0038 item 10: a stray `~/gikh-fallbacks.yaml` would apply to every project below it.
- **N5.** Through SwiftPM and Xcode the column is Mode C's byte column. For example, the plugin
  build reported `main.gikh:12:12` where the `.gikh` column is 9. This is as designed (W08
  tooling); W04.5 asks only for the line there.
- **N6.** `Mod.״טיפּ` becomes `Mod.Type`, per §3.4, mirroring Swift.
- **N7.** Latin names and Latin keywords pass through as names (`print`, `try!`, `NSNull`), so
  English in Mode B is not flagged yet. That is the scanner's job (later waypoints).
- **N8.** `gikh compile` echoes the compiler's source excerpt in Mode C (English keywords), as
  BC §6.3 says.
- **N9.** Do not run `testlock.py verify` while a fixture build is in progress. It reports the
  fixture `.build/` as unlocked files until the check's cleanup trap runs.

## 8. Follow-up tasks I recommend

1. Fix S1: `gikh compile` runs swiftc in the caller's working directory. Add a test with a
   relative `-I`.
2. Fix S2: change §6.3 and the rewriter so that only keyword uses recorded in the map, or only
   reserved keywords, are replaced. Add rewriter cases for `copy` and `none`.
3. Task 0016: retarget from W04 to W08 or W09, and fix before the example apps. Use a
   path-derived output name, unique per target.
4. W05: a `fmt` rule and a test that no marker follows an opening `"""` or `#"""` on its line.
5. Run `GIKH_SAVE_EVIDENCE=1 bash scripts/checks/W04.4b.sh` once the GUI hold lifts, and inspect
   `evidence/W04/hello-app.png`.
6. Optional: `pinned_lock` checks the pinned verifier's hash against reviewer-signed hashes.
7. Update the implementation report's known limits with S1, S2, N3, N5, N6 and N7.

VERDICT: AGREE WITH FINDINGS — checks and 17 own probes confirm W04.1–W04.6, with two should-fix defects (S1 relative paths after -- in gikh compile, S2 keyword Yiddish put into non-keyword names in rewritten messages); only the launch and screenshot of W04.4 (W04.4b) remain to be run
