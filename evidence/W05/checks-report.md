# W05 acceptance check scripts — report

Files (all new, in `/Users/yankee/Documents/Projects/gikh/.worktrees/w05-checks/scripts/checks/`): `W05.1.sh` … `W05.6.sh`, `W05.8.sh`. W05.7 is GUI evidence, no script. Nothing under `Sources/`, `Tests/`, `Spikes/` or any existing script was touched.

## Common design
- `GIKH_ROOT` default as W04; every `swift test` / `swift build` uses `--package-path "$ROOT"` and `-Xswiftc -warnings-as-errors` (uniform flags, so the scripts do not invalidate each other's build cache; the plan's W05.2–W05.6 text omits the flag, the extra strictness is mine). `swift test --filter '\.W05_N_'`, count must parse and be > 0 (W03.2 pattern).
- Fixtures in the escape notation are decoded by an inline strict python3 -I decoder (same rules as W05Support.decode: five names, `U+XXXX` 4-6 uppercase hex, any leftover bracket fails), written as raw UTF-8 bytes with no newline translation.
- Every comparison is `cmp` or exact byte/scalar equality. No script removes or normalizes a marker. The only transformation is W05.2/W05.5's plan-mandated (W05.2) or chosen (W05.5) replacement of Hebrew letters U+05D0..05EA by U+05D0, applied identically to both sides before formatting.
- Cleanup: EXIT trap removes the temp dir and any `.build`/`.swiftpm` directory under `Tests/`, `scripts/`, `Spikes/` that did not exist when the script started. Preconditions fail with one-line reasons; loops fail on too few fixtures.

## Per script
**W05.1** (handover W05.1, plan §2). Locked suite W05_1_; then decodes into one temp tree: fmt/*.gikh (>=20), fmt/*.expected (>=20), w04-corpus/*.expected (>=6), showcase.gikh and showcase.expected, W04/corpus/*.gikh (>=6), W03/{corpus,slashes,strings}/*.gikh (all of them, 1+ per group; 81 files in the current fixtures); runs `gikh fmt <dir>` twice (exit 0 each), SHA-256 snapshots before/after each run. Pass: run 2 changes no file; run 1 changed every one of the decoded fmt inputs.
**W05.2** (plan §3). Suite W05_2_; precondition: generated `CompiledSpellingTable.swift` exists and no variant consists only of U+05D0; then for the 19 fixtures other than `spelling`: letters -> U+05D0 in `.gikh` and `.expected`, `gikh fmt -`, `cmp` with prepared expected.
**W05.3** (plan §4). Suite W05_3_; for the four W04 build fixtures (hello-package, error-compile, hello-app, error-app): copy to temp, `gikh transpile-for-build $W/main.gikh $W/out/main.swift [--fallbacks <fixture>/gikh-fallbacks.yaml]`, `gikh to-yiddish $W/out/main.swift > back.gikh`, `cmp back.gikh main.gikh`; map has >=1 `module` line (all four), >=1 `fallback` line (the two apps). Kind = 5th tab field of lines 3+.
**W05.4** (plan §5). Suite W05_4_; real tool: `gikh verify` on decoded unformatted / misplaced / inside-token / presentation-form: exit 1, each plan line `<path>:L:C: message` present, last line `<m> problems in 1 of 1 files` with m = number of problem lines printed, every problem line starts with the path. Variant: file `RLM RLI לאז <V> = 1 PDI LF` from the first row of the generated table (fails if no rows) -> exit 1 and the line `<file>:1:7: non-official spelling "<V>"; the official spelling is "<O>"`. Pass: decode fmt/*.gikh (N=20), `gikh fmt D`, `gikh verify D` exit 0, last line `verified N files: no problems`. Usage: no argument -> 64; existing `x.txt` -> 64.
**W05.5** (plan §6). Suite W05_5_; `gikh fmt -` on decoded gershayim.gikh and on its letter-replaced form: the ordered sequence of U+05F4/U+0022 scalars is identical (hence counts, 12/12); output differs from input; on the prepared text the output equals the input with only the five markers inserted (the plan's walk).
**W05.6** (plan §7). Suite W05_6_; temp package = W04 hello-package `Package.swift` with its two path dependencies made absolute (repo root, W04 wrapper), its `Package.resolved`, and `Tests/Fixtures/W05/builds/unformatted/main.gikh` (precondition: no marker in it). `swift build` must fail with a line starting `<P>/Sources/hello/main.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt <P>/Sources/hello/main.gikh` (P as given or realpath, same in both places; colours stripped). `transpile-for-build` and `compile`: exit 1, the same line exactly on stderr, no `main.swift`/`main.gikhmap`/executable. Control: W04 hello main.gikh accepted. W04.6-style snapshot of the repository (pruning .git .jj .build, top-level .worktrees) equal before/after.
**W05.8** (plan §9). `gikh lexicon --spelling-table <ROOT>/lexicon` exit 0 and `cmp` with the checked-in file; GENERATED header present.

## Ambiguities and the reading chosen
1. W05.4 `<m>`: the real lexicon may add problems (e.g. a placeholder word that is a real variant), so the plan lines are required to be *contained* and `m` must equal the number of printed problem lines, not a hard-coded number.
2. W05.4 `x.txt` is created (exists) so exit 64 can only come from the extension rule.
3. W05.5 runs on letter-replaced text for the insertion check (the real lexicon may record a variant of `און` etc.); the raw text gets the stronger-than-count ordered-sequence check. Plan says only "same counts and insertion check".
4. W05.1 also includes `showcase.gikh` (an input of showcase.expected) in the decoded corpus, and requires all decoded fmt inputs to change in run 1 (remark.gikh included: its markers are wrong, so it changes).
5. W05.3 relies on the four W04 build fixtures being reproduced exactly by B→C→B although they are build form, not fmt form (FV §8.1): C→B must not apply spelling.
6. W05.6 step 1 requires the line at the *start* of a build-output line (as the plan says); if SwiftPM prefixes plugin diagnostics, the script fails with the lines it saw. `<input>` of the CLI is accepted as given or as realpath (Foundation standardizing may drop /private).
7. W05.8 gives the lexicon as an absolute path (plan: `lexicon` relative to the repo root); same output.

## Implementer must know
- `gikh fmt -` (stdin to stdout, exit 0); `gikh fmt <dir>` rewrites in place, exit 0; `gikh verify <dir|file>` output and summaries exactly as FV §6.5; exit 64 for no argument and for a non-`.gikh` file; `gikh to-yiddish <main.swift>` writes B to stdout; `transpile-for-build ... --fallbacks <yaml>` writes `main.swift` and `main.gikhmap` with `module`/`fallback` kinds; `gikh lexicon --spelling-table <dir>`; build-form error line on stderr for `transpile-for-build` and `compile`, and in `swift build` output via the plugin; `Sources/GikhCore/Generated/CompiledSpellingTable.swift` must exist and be regenerated whenever `lexicon/` changes.
- The scripts need `scripts/check.sh`-style start from any cwd; none of them uses the cwd.

## Validation
- `bash -n`: all seven OK. Each has `# name:` on line 2.
- Against `GIKH_ROOT=/Users/yankee/Documents/Projects/gikh/.worktrees/w05-tests` (skeleton traps): W05.1-W05.6 FAIL with `the W05_N_ tests failed or crashed (swift test exit 1)` (Fatal error: unimplemented: W05); W05.8 FAILS with `Sources/GikhCore/Generated/CompiledSpellingTable.swift is missing or empty`. `find` for `.build`/`.swiftpm` under Tests/scripts/Spikes empty; `git status --porcelain` identical to before (66 lines).
- Mock (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w05-checks/mock/`: fake `swift` and `gikh` on PATH, fixtures copied, `GIKH_ROOT=mock/root`): all seven reach their pass lines (logs `mockN.log`). Negative runs, each FAIL with the shown reason (logs `neg-*.log`):
  - W05.2, one PDI removed from `gikh fmt -` output: `gikh fmt - on fixture backticks differs from its .expected (raw bytes): ...` (proves markers are not stripped before comparing).
  - W05.3, one RLI removed from `to-yiddish` output: `B→C→B of the build fixture hello-package does not reproduce it byte for byte`.
  - W05.1, fmt not idempotent: `the second run changed 2 of 81 files, first fmt-input/code.gikh`.
  - W05.4, a column off by one: `misplaced: the output lacks the line '...misplaced.gikh:3:19: ...'`; empty table: `the compiled spelling table has no rows`.
  - W05.5, one ״ turned into ": `the sequence of U+05F4 and U+0022 scalars changed (input 12 + 12, output 11 + 13)`.
  - W05.6, wrong message word: `no line equals '...:1:1: error: this file is not in gikh fmt form; run: gikh fmt ...'`.
  - W05.8, one byte of the checked-in table changed: `... is out of date: regenerate it ...`.
  - W05.2, a U+05D0-only variant in the table: precondition failure; missing `fmt/` fixtures: `Tests/Fixtures/W05/fmt does not exist` (W05.1, W05.2).
- Not exercised: the real `swift build` plugin path of W05.6 and real swift tests (implementation does not exist).

## SHA-256
```
461c26410a323db09614540990044b137d9823f970c0b57ef2393b68e43bf33b  scripts/checks/W05.1.sh
9dfaff5fd7f202c1dc739b3f4653e6122b82ae752966e2e996a227a9a8535307  scripts/checks/W05.2.sh
c25495759a45c56fef045b57e6f89fb31bb12a19c6aa07ad30b005625cb49d01  scripts/checks/W05.3.sh
abc2eab399075c7737b0e6b0a5ccfa0c90c4aafc8d131b0146c062d67d75c99a  scripts/checks/W05.4.sh
7019af1821cbd94b812f0474feae127bb5b4d03eeed0d3bb2d2ea84bc9fbfa0a  scripts/checks/W05.5.sh
f8cea4abd9b211e8a75d5b6020422dcad72567e52ea583a710c62879500e3fcd  scripts/checks/W05.6.sh
d06ea4a967d3f562cebff26967b7279b1589bf15bcda18f5c4b4581a7e6dd070  scripts/checks/W05.8.sh
```

VERDICT: CHECKS WRITTEN
