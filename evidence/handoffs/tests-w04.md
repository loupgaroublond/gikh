# Handoff from tests-w04 (W04 tests, task 0016 tests, task 0111 in progress)

Author: tests-w04 (claude-opus). I stopped at a clean point because of the context limit. A fresh agent can continue from this file alone.

## 1. Task 0111 (check results depend on colour settings): state

**Scratch:** `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0111/`

| Path | What it holds |
|---|---|
| `README.md` | Only a stub: a title and `VERDICT: NOT DONE — in progress`. Write the real findings in it, keeping that line last until done. |
| `repo/` | `git archive 61dee24f` of the main checkout: a throwaway copy, with no `.git` and no `.build`. Use it for the step 4 demonstration. |
| `exp/run.sh` | The experiment harness: `run.sh <label> [env args…] -- <command…>`, run inside a package directory. It removes `.build`, runs the command with output to a file (never a tty), and prints the exit status, the number of lines with ESC, the counts of `-color-diagnostics` / `-no-color-diagnostics`, and the first diagnostic line with ESC shown as `<ESC>`. The `-color-diagnostics` count is muddied, because `-no-color-diagnostics` contains it as a substring; use `grep -o -E -- '(^\| )-(no-)?color-diagnostics'` instead. |
| `exp/pkg/` | A throwaway executable with a type error (`let x: Int = "s"`). Logs are `out-<label>.log` and `pty-*.log`. |
| `exp/tp/` | A throwaway library plus Swift Testing test (`st-*.log`). |
| `exp/xc/` | A throwaway xcodegen command-line tool with the same error (`xc-*.log`). |
| `lockchange/`, `spurious/` | Empty. |

**Environment of my shell:** `TERM=xterm-ghostty`, `COLORTERM=truecolor`, no `NO_COLOR`. This is the hostile environment.

### Findings, all measured with Swift 6.4.2 and Xcode 27.2

1. **`swift build` with its default SwiftBuild backend colours compiler diagnostics whenever `NO_COLOR` is absent from the environment.**
   - It does so even when its output goes to a file, and even with `TERM` unset, `TERM=dumb`, `TERM=xterm-256color`, or `COLORTERM` set or unset.
   - It passes `-color-diagnostics` to swift-frontend and `-fcolor-diagnostics` to clang.
   - With `NO_COLOR` present, it passes `-no-color-diagnostics` and the log has no ESC. This holds for **any value, even empty** (`NO_COLOR=`).
   - `CLICOLOR_FORCE=1` and `FORCE_COLOR=1` change nothing in any combination.
   - So the decision is SwiftBuild's (driven by SwiftPM), from `NO_COLOR` alone; isatty plays no part.
   - The coloured line looks like `…/main.swift:1:14: ESC[1;31merror: ESC[1;39mcannot convert…`, and the snippet lines (`1 | …`) are coloured too.
   - SwiftPM's own lines (`error: Build failed`, `warning: no rule to process file …`, plugin errors) are **not** coloured in a file.
2. **`swift build --build-system native`** to a file is never coloured (`-no-color-diagnostics`), even with `CLICOLOR_FORCE=1` or `FORCE_COLOR=1`. Under a pty (`script -q log cmd`) it is coloured. So the native backend decides by isatty.
3. **Under a pty, SwiftPM also writes `ESC[2K` progress-line clears**, even with `NO_COLOR=1`. Every check redirects builds to files or to `$(…)`, so this does not matter for checks.
4. **`swiftc` run directly** (as by `gikh compile`, W04.1, W07.8's `-dump-ast`) was never coloured, whether to a file or under a pty. I tested no environment variable, `NO_COLOR=1`, `TERM=dumb` and `CLICOLOR_FORCE=1`.
5. **`xcodebuild`** always passes `-no-color-diagnostics` and was never coloured, with or without `NO_COLOR`, with `TERM=dumb` or `CLICOLOR_FORCE=1`.
6. **`swift test`** to a file is not coloured, `CLICOLOR_FORCE=1` included. Under a pty, Swift Testing puts `ESC[92m✔ESC[0m` before "Test run with". The checks' `sed 's/.*Test run with …/'` tolerates that prefix anyway. The *build* inside `swift test` uses SwiftBuild, so build errors there are coloured as in finding 1.
7. **`W01.7.sh` line 13 says "NO_COLOR is deliberately not set: it switches swift to a multi-line diagnostic layout without the one-line form". That is not true today.** With `NO_COLOR=1`, `out-NO_COLOR=1.log` line 114 holds the one-line `…/main.swift:1:14: error: …` followed by the snippet. W01.7 strips `\x1b\[[0-9;]*m` before matching, so it works either way.
8. **`scripts/check.sh` does not neutralise colour.** Nothing in it mentions `NO_COLOR`, `TERM` or `CLICOLOR`. It exports `GIKH_ROOT` (line 37) and runs each check as `bash "$file"` through `run_check` (line 168).

### Survey of `scripts/checks/*.sh` at 61dee24f (`repo/scripts`)

**Affected: they match SwiftBuild compiler diagnostics with a pattern that the ESC codes break.**
- **W04.10.sh, line 164:** `re.match(r"^(.*?):(\d+):(\d+): error: ", line)` on the nested-names deliberate-error build. It fails in the hostile environment, which is what task 0016's implementer saw.
- **W04.10.sh, line 225:** `re.search(r"\.swift:\d+:\d+: error:", l)`. This is a *negative* assertion ("Mode C was never compiled"). Colour makes it vacuous, a silent false pass.
- **W07.8.sh, line 346:** the sweep parser `/Sources/%s/main\.swift:(\d+):\d+: error: (.*)` on `control.log` and `sweep.log`, which come from `swift build`. Colour makes both maps empty, so `new` is empty and the "no call becomes ambiguous" assertion passes vacuously. I did not check whether the floors (`SWEEP_MIN_*`, around line 375) catch this; check that.
- **W07.8.sh, lines 275, 291, 327, 665 and 693:** `grep -E '\.swift:[0-9]+:[0-9]+: error:'` on swift build logs. These only feed failure *messages* (`first_error`), so they are cosmetic, but they would print "(no error line)". Line 716 greps `swiftc -dump-ast` output, which is not coloured.

**Not affected, with the reason:**
- `grep 'warning:'` checks (W04.4 line 32, W07.2 line 610, W07.8 lines 284/299/315, W04.10 `other_warnings`): the ESC codes come *before* `warning:`, so the substring still matches. The allowed `no rule to process file` warning is SwiftPM's own line and is not coloured.
- W01.7, W04.4b, W04.5 and W05.6 already strip `\x1b\[[0-9;]*m`. W04.4b and W04.5 also only parse `xcodebuild` (never coloured) and `gikh compile` (`swiftc` through a pipe, never coloured).
- W05.9, W06.2, W06.3 (line 112), W06.4 (line 113), W06.5, W06.7 and W06.8 (line 116) parse **gikh's own** output. gikh prints plain text; `grep -rn 'NO_COLOR|CLICOLOR|isatty|COLORTERM' Sources Plugins` finds nothing.
- The `Test run with N tests` parsing (many checks) works: files carry no colour, and the sed allows a prefix.

### Fix I had decided on, not yet written

**The fix:** `export NO_COLOR=1` in `scripts/check.sh`, plus the same line near the top of the two directly affected checks (`W04.10.sh`, `W07.8.sh`) so that direct runs are covered. Unsetting `CLICOLOR_FORCE` is **not** needed, because the experiments show it has no effect. Suggested comment text:

```
# Task 0111: the SwiftBuild backend of swift build / swift test colours compiler diagnostics
# (-color-diagnostics) whenever NO_COLOR is absent, even into a file, and checks match
# "file:line:col: error:" lines; NO_COLOR (any value) turns it off. xcodebuild and swiftc
# run directly never colour into a file.
export NO_COLOR=1
```

**Placement:**
- In `check.sh`, right after `export GIKH_ROOT="$ROOT"` (line 37).
- In each check, right after `set -u` / `fail()`.

**Alternatives considered:**
- Additionally or instead, strip `\x1b\[[0-9;]*m` in W04.10 and W07.8 before matching. That is more robust against a future toolchain, but it is a bigger edit.
- Optionally, correct W01.7's misleading comment (line 13). That is a comment-only lock change; leave it to the orchestrator.

## 2. What remains for 0111, step by step

1. **Write the copies.** Put full copies of the changed `scripts/check.sh`, `scripts/checks/W04.10.sh` and `scripts/checks/W07.8.sh` (taken from `repo/` at 61dee24f, with the export added) under `t0111/lockchange/scripts/...`. Add a `lockchange.patch` (`diff -u` against `repo/`), and `before.sha256` / `after.sha256` in `shasum -c` format with repo-relative paths.
2. **Demonstrate on the throwaway repository** (`t0111/repo/`, which contains the task 0016 fix). Build `gikh` first if needed: `swift build --product gikh` in `repo/`, which is fine because it is scratch. Then run:
   - `env -u NO_COLOR TERM=xterm-ghostty COLORTERM=truecolor GIKH_ROOT=$PWD bash scripts/checks/W04.10.sh` **with the original** script. Expect a failure at `nested-names: … no 'error:' line at B/y.gikh:4`.
   - Replace the script with the lockchange copy and run the same command. Expect a pass.
   - Ideally also once with `NO_COLOR=1` set and `CLICOLOR_FORCE=1`.

   **The repository copy has no `.git`.** W04.10 does not need git. `check.sh` does: it runs `testlock.py verify`, which may need git or tags. For a "through check.sh" demonstration, use `GIKH_CHECKS_DIR` (skips the lock, see check.sh's header) or just run `bash scripts/check.sh --only W04.10` and record what happens.
3. **Optionally, show W07.8 in both environments.** It is heavy: it builds ביבליאָטעק and the sweep.
4. **Write `README.md`.** Include the findings above with their commands (the harness invocations are in this file), the survey table and the decision. Mention the W01.7 comment, the W07.8 vacuous-pass risk and the DECISIONS entry text needed (the acceptance criterion requires a DECISIONS entry). End with `VERDICT: DONE`.
5. **Machine rules:**
   - launch no apps;
   - stay out of `.worktrees/checks` (a GUI check run uses it);
   - one build at a time;
   - on an unexplained build failure, save the output, command, `date -u` and `pgrep -fl 'swift-build|xcodebuild|swift-frontend'` to `t0111/spurious/`.

## 3. W04 tests, fixtures and checks: knowledge written nowhere else

- **Escaped notation vs raw.**
  - W04 corpus, lexicon and fallbacks fixtures are stored in the `⟨RLM⟩`/`⟨U+XXXX⟩` notation, decoded by `W04.decode` in `Tests/GikhCoreTests/W04Support.swift` (a copy of W03's).
  - The build fixtures (`Tests/Fixtures/W04/builds/**`) are **raw** scalars, because the real `gikh` reads them.
  - I generated every fixture with a Python script that extracts the fenced blocks of `docs/w04-test-plan.md` verbatim and decodes the build ones. That was `$CLAUDE_JOB_DIR/tmp/w04-tests/gen.py`; it may be gone.
  - Agent file tools turn `\u` + 4 hex digits into the literal character. Never write that; use `\u{…}` in Swift and `"\U0000200F"` in YAML.
- **Blank lines in the four build `.gikh` fixtures hold one RLM** (fmt form; the W05 plugin rejects unformatted files). The corpus fixtures keep truly empty lines, because their goldens depend on that.
- **`SourceLocation` is ambiguous** in test files that import both Testing and Foundation; use W02Support's `Loc` alias.
- **Compare Yiddish through fingerprints** (`fp`, hex scalars), never with `String ==` or `Hashable` `==` on types holding Yiddish. Swift's `String ==` uses canonical equivalence, and so do `String`-keyed dictionaries: key by `[UInt32]` scalars.
- **`Package.resolved`'s `originHash` is the SHA-256 of `Package.swift`.** Any manifest edit, even a comment, needs a regenerated `Package.resolved` in the same lock change. Rewriting a path dependency to an absolute path in a copy changes it, and SwiftPM then rewrites `Package.resolved`, which breaks "nothing left beside the sources" checks.
  - **To regenerate:** rsync the workspace (excluding `.build`, `.jj`, `.git`, `.swiftpm`) to a mirror, `swift package resolve --package-path <mirror>/Tests/Fixtures/W04/builds/<pkg>`, and copy `Package.resolved` back. Never resolve in place inside `Tests/`.
- **The temp-copy technique (W04.10).** Make `$WORK/root/` with a symlink to every top-level entry of the repository except `Tests/` and the build state, plus real copies at `$WORK/root/Tests/Fixtures/W04/builds/{fixture,wrapper}`. The relative `path: "../../../../.."` then still reaches the root package, and `Package.resolved` stays valid.
  - `$WORK` must be `pwd -P`-resolved: `/var` vs `/private/var`.
  - Tools report either spelling. Compare with `realpath`, plus a textual suffix check where an alias must be excluded.
- **SwiftPM hands a build-tool plugin NFD paths**, even when the file was created NFC. So any comparison against paths in SwiftPM or plugin output must NFD-normalize both sides.
- **Xcode prints a plugin's thrown error without an `error:` prefix**, as a bare line under "Apply build tool plug-in …", then `** BUILD FAILED **`. W04.10's `check_refused` therefore accepts lines by the message's own words.
- **Xcode quirks.**
  - xcodegen does not rebase a local package's relative path, so the project is generated with `--project` and `--project-root` both `.build/xcode`, and spec paths are relative to that.
  - A command-line `tool` target lets an Xcode fixture be *run* without a GUI.
  - Xcode creates empty `.swiftpm/xcode` directories in local packages. Snapshots count files only.
- **`#fileID` limit (task 0016's real cause).** Two `#sourceLocation(file:)` paths with the same last component in one module draw a warning that no diagnostic group can silence, and that becomes an error under warnings as errors. `swiftc` also refuses two `x.swift` in one module. Hence D-0067: refuse same base names; renaming (D-0066) is withdrawn.
- **The single source of truth across GikhCore and the plugin** is one file kept byte-identical in `Sources/GikhCore/` and `Plugins/GikhPlugin/`. W04.10 `cmp`s the two; the plugin cannot import GikhCore.
- **`gikh fmt` respells names** (for example `ווארצל` → `וואָרצל`, `פון` → `פֿון`) but not string contents. Write raw Mode B, run `fmt` and `verify`, and only then compute expected outputs.

## 4. Suspected wrong or fragile

- **W07.8's sweep can pass vacuously under colour** (§1). Check its floors.
- **W01.7's comment about `NO_COLOR` is wrong** (finding 7).
- **W04.10's line-225 negative assertion** is vacuous under colour until the 0111 change lands.
- **W04.10 takes several minutes** (two SwiftPM and two Xcode builds) and depends on xcodegen and xcodebuild being usable from the command line.
- **The task 0016 implementer saw that the snippet for `y.gikh:4:5` shows Mode B line 4 as `func פֿון־ב() {`**, while the call is on line 5. The check requires line 4 and passes. I did not investigate whether this is an off-by-one between the directive and the snippet source; it may be worth a look.
- **D-0038 item 10:** the plugin searches for `gikh-fallbacks.yaml` up to `/`. A stray file in a parent directory of a temporary copy (or of `$HOME`) would change builds.

HANDOFF: COMPLETE
