# W08 check scripts: report

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w08-checks`. Added files only:
`scripts/checks/W08.1.sh`, `W08.2.sh`, `W08.3.sh`, `W08.4.sh`, `scripts/w08-goldens.sh` (the plan specifies it, w08-test-plan §2.2).
All are mode 755, line 2 is `# name: ...`, they work from the repo root or with `GIKH_ROOT=<tree>`, use `mktemp -d` plus an EXIT trap, and remove any `.build`/`.swiftpm` they created under `Tests/`, `scripts/`, `Spikes/`.
Each runs its locked `swift test --filter '\.W08_N_'` suite first (W08.4 has none: plan §5) and then the real `gikh`. Step 1 of W08.1 to W08.3 follows W05.1.sh.

## Per script

### W08.1.sh (criterion W08.1, plan §2.2)
- Preconditions (one-line FAIL):
  - `Tests/Fixtures/W08/apps/<a>/` exists for cli, swiftui, charts, swiftdata and viewer, with all of `config.yaml manifest.yaml macros-and-selectors.yaml selection.yaml lexicon/{canonical,suggested,candidates}.yaml sources.sha256 scan.table.txt scan.yaml scan.diff`;
  - `anchors.txt` exists for cli and swiftui;
  - the NoteTool syntactic fixtures exist;
  - `gikh scan` is implemented (probe: a bare `gikh scan` must not exit >=128 or say unknown command/unimplemented).
- Steps:
  1. `swift test --filter '\.W08_1_'`, with a test count above 0.
  2. Extra beyond the plan: `gikh scan` with no `--built` (syntactic) on a copy of `scan/NoteTool`, with the fixture dictionaries, `--format table` and `--format yaml`, compared with `expected-syntactic.table.txt` and `expected-syntactic.yaml` using `cmp`. Both are locked goldens, so no compiler is involved.
  3. Per app (§2.2 steps 1 to 7):
     1. Mode A source.
     2. SHA-256 pin of `Sources/ Harness/ Support/` against `sources.sha256`.
     3. `xcodegen generate` if there is no `.xcodeproj`, then `xcodebuild -configuration Debug -derivedDataPath <tmp>/dd-<a> build CODE_SIGNING_ALLOWED=NO`. Nothing is launched.
     4. SDK pin: the SDK `SDKSettings.json` Version must equal the pinned manifest's `sdkVersion`. It is checked before the builds and gives `SDK changed: regenerate the W08.1 goldens`.
     5. `gikh scan <tmp>/<a> --built ... --format table|yaml|diff` with the pinned inputs, compared with `cmp` against `scan.table.txt`, `scan.yaml`, `scan.diff`.
     6. Anchors: every `<namespace> <signature>` line of `anchors.txt` must be a (namespace, signature) row of the table output.
     7. The YAML output saved as `sel.yaml` and `--format diff --selection sel.yaml` must print exactly the two header lines `--- <path as given>` and `+++ gikh scan: <a>`.
  4. `gikh to-hybrid` of one committed `.gikh` file exits 0 with non-empty output.
- Never vacuous: it requires 5 apps scanned and 15 app/format outputs compared. A missing app or golden FAILs before any build.
- Pass line: `gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); ...`

### W08.2.sh (criterion W08.2, plan §3.2)
All of it runs on a scratch copy (`cp -R -p`) of `Tests/Fixtures/W08/lexicon/`. The real `lexicon/`, the fixtures and the sources are only read.
- Preconditions: the lexicon fixtures, `scan/manifest.yaml`, `bibliotek/manifest.yaml` (item 4 needs the real manifest), `lexicon/common-words.yaml`, and the fixture canonical's SHA-256 equal to `1657b762...c2`. Probes of the three subcommands run with `--no-such-option` (see Ambiguity 7).
- `--add`:
  - Success on `ReiseApp.TripStore.count צאל`: exit 0, the file equals `add/expected-added.yaml` with `cmp`, and the stdout line names `ReiseApp.TripStore.count`.
  - Six rejections, each exit 1, stdout empty, stderr equal to `gikh: lexicon --add: <message>\n` byte for byte, and the file unchanged: the plan's collision, English-signature collision, collision with dictionary 2, words in neither tier, unqualified, shape.
  - The plan names only the first. The other five are the TL §5.2.2 and TP §3.1 table messages.
  - The same Yiddish signature in another namespace is accepted.
  - Only `לעקסיקאן.yaml` differs from the fixture copy.
- `--scan`:
  - `(cd scan && gikh lexicon --scan src)` prints the §1.6 text (embedded in the script, since there is no golden file) and exits 1.
  - `--scan scan/src/sub/c.gikh` prints `0 untranslated names (0 distinct) in 0 of 1 files` and exits 0.
- `--suggest` on the fixture:
  - Output equals `expected-output.txt`, `suggested.yaml` and `candidates.yaml` equal the expected files, and `canonical.yaml` keeps the same SHA-256 and the same (mtime_ns, size, inode).
  - `common-words.yaml` and `scan.yaml` are unchanged, and nothing but suggested/candidates differs.
  - A second run prints the four known/no-proposal lines plus the summary, and changes no tier file.
- `--suggest` on a scratch copy of the real `lexicon/`:
  - Default words come from the real `bibliotek/manifest.yaml`. Exit 0, the last line is the summary, the copy's canonical is identical (SHA and stat), and only suggested/candidates differ.
  - The real `lexicon/` is digested before and after.
- Pass line summarises the above.

### W08.3.sh (criterion W08.3, plan §4.2)
- Preconditions: `audit/{config,manifest,macros-and-selectors,expected}`, `audit-build/Package.swift`, `Sources/קליענט/main.gikh`, `Sources/״פרוב/Wrap.swift`, and `gikh audit` implemented. Today it FAILs with `Tests/Fixtures/W08/audit-build/Package.swift does not exist (...written by the test writer at lock time)`.
- Steps:
  1. W08_3_ suite.
  2. Copy the fixture package to `<tmp>/broot/Tests/Fixtures/W08/audit-build` and copy the root `Package.swift`, `Package.resolved`, `Plugins/`, `Sources/` to `<tmp>/broot` (see Ambiguity 3).
  3. `swift build --package-path <copy> --enable-index-store`.
  4. `gikh audit --compiled <copy>/.build --project <copy> --config/--manifest/--macros <audit fixtures> --cache <tmp>/cache` must exit 1, and stdout must equal the expected text byte for byte.
  5. The extended manifest (the `init(fileURLWithPath:)` entry inserted between the `URL` and `path` entries) must exit 0, give the first line `... 3 symbols ...: 2 fallback, 1 wrapped, 0 uncovered`, and have no `uncovered` row.
  6. `--compiled` on an empty directory must exit 2 with a message.
- Expected text: `audit-build/expected.txt` if the test writer supplies it; otherwise derived from `audit/expected.txt` by `fixture` to `audit-build`, `Sources/main.gikh` to `Sources/קליענט/main.gikh`, and re-padding all six padded columns to their new widths. The FIRST column gets wider. Padding is in Unicode scalars, as TL §4.4 says.

### W08.4.sh (criterion W08.4, plan §5)
- Preconditions: `bibliotek/` with its four files, `Sources/GikhCore/Generated/CompiledBibliotek.swift`, and a committed wrapper library directory `Sources/ביבליא*/` with a `.swift` file. The glob avoids the pointed-alef spelling issue (BG writes ביבליאָטעק, TP writes ביבליאטעק).
- Steps:
  1. `gikh bridge --generate --check` in place must exit 0.
  2. A copy at another absolute path (`git ls-files --cached --others --exclude-standard`, or `tar` outside git) run with `LC_ALL=he_IL.UTF-8 LANG=he_IL.UTF-8 TZ=Pacific/Kiritimati` must exit 0 and write nothing into the copy.
  3. Negative control, extra: in the copy, one appended byte in `bibliotek/manifest.yaml` must make `--check` exit non-zero and name `manifest.yaml`. This guards against a vacuous `--check`.
  4. The original tree: a digest of `bibliotek/`, `Generated/` and the wrapper library is identical before and after, and `git status --porcelain -- bibliotek Sources/GikhCore/Generated Sources/ביבליא*` is unchanged. The plan says it should be empty. Mine requires it unchanged, so a tree with uncommitted generated files can still be checked (a note is printed).

### w08-goldens.sh
`scripts/w08-goldens.sh [--out DIR] [--replace]`. For each app it takes the same Mode A source and `xcodebuild` as W08.1, copies the then-current `bibliotek/{config,manifest,macros-and-selectors,selection}.yaml` and `lexicon/{canonical,suggested,candidates}.yaml` into `Tests/Fixtures/W08/apps/<a>/`, and writes `sources.sha256` and the three scan outputs. It refuses to overwrite an existing `scan.table.txt` without `--replace`. It never touches `anchors.txt`. Running it is a reviewed lock change (§2.2).

## Ambiguities and the reading chosen
1. **Where the committed `.gikh` apps live is not specified anywhere.**
   - W08.1 looks for `.mode-a/<a>` first (any checkout that has it).
   - Otherwise it uses the first existing `<base>/<a>/Sources` with `.gikh` files, where `<base>` is `$GIKH_APPS_DIR`, `Examples`, `examples`, `Apps` or `apps` (under the root).
   - It copies the app, runs `gikh to-english <app>/<Sources|Harness|Support> -o <tmp>/en-<a>/<dir> --project <app> --module <first target of project.yml>` (a-to-b.md §8.3 and §W09), deletes the copied `.gikh` files and rsyncs the `.swift` in at the same relative paths.
   - It assumes `to-english -o` mirrors the directory layout, and checks the file counts (.swift equals .gikh). The SHA pin (step 2) catches any other mismatch.
   - If the real committed layout or `project.yml` (plugin settings) differ, only the `acquire` function needs changing, in the check and in w08-goldens.sh. They are duplicated on purpose (neither script sources the other).
2. **Format of `sources.sha256`** (not specified): `<hex>  <path relative to the app>\n` for every file under `Sources/`, `Harness/`, `Support/`, sorted bytewise by path, skipping `.DS_Store`, `.build`, `.swiftpm`. Both scripts use the same Python snippet.
3. **The `audit-build` path dependency `../../../..`** breaks if the fixture is copied to a bare `<tmp>/audit-build`. The check keeps the depth `<tmp>/broot/Tests/Fixtures/W08/audit-build` and puts a copy of the root package there. The label is still `audit-build`. This builds the plugin and its dependencies from scratch (slow, like the W04 checks).
4. **Scheme and project name for xcodebuild**: the `project.yml` top-level `name:` is the `.xcodeproj` name and the first key under `targets:` is the scheme. This holds for all five `.mode-a` apps.
5. **`--add` success line** is only checked to be one line naming `ReiseApp.TripStore.count`. TL's `added <namespace>.<english> = <yiddish> to <file>` leaves `<english>` open.
6. **Second `--suggest` run** also prints the summary line `0 suggested, 0 candidates, 3 known, 1 without a proposal` (TL §5.4.3 says it always prints it). The plan lists only the four lines. I check all five.
7. **Probes.** A bare `gikh lexicon --suggest` is a valid command on `./lexicon` (it would write the real tier files). The probes therefore pass `--no-such-option`, which must be a usage error (64) before anything is read or written. `gikh bridge --generate --no-such-option` likewise. `gikh scan` and `gikh audit` are probed bare (they need operands). The implementer must not make unknown options do work. (In my mock the bare probe wrote one byte into my own `lexicon/canonical.yaml`. I restored it from the git diff; `git diff lexicon` is now empty. The probes were then changed.)
8. **"Plan item: git status ... is empty"** is read as "unchanged by the check" (W08.4).
9. **Extras beyond the plan**, each clearly separable: W08.1 syntactic NoteTool CLI check; W08.2 five extra rejection rows and the another-namespace acceptance; W08.4 negative control. The lead may drop them.

## What the implementer must know
- Goldens live in `Tests/Fixtures/W08/apps/<a>/` (a = cli swiftui charts swiftdata viewer). `scripts/w08-goldens.sh` produces them from `bibliotek/` and `lexicon/` at that moment.
- `Tests/Fixtures/W08/audit-build/` must have `Package.swift` (path dependency `../../../..` on the root package), `Sources/קליענט/main.gikh` (fmt form) and `Sources/״פרוב/Wrap.swift`. `expected.txt` there is optional.
- Needed files: `lexicon/common-words.yaml`, `bibliotek/{config,manifest,selection,macros-and-selectors}.yaml`, `Sources/GikhCore/Generated/CompiledBibliotek.swift`, `Sources/ביבליא*/`.
- Exact invocations:
  - `gikh scan <app> --built <dd> --config --manifest --macros --selection --lexicon <dir> --cache --format table|yaml|diff`
  - `gikh scan <dir> --config ... --format table|yaml` (syntactic)
  - `gikh audit --compiled <.build> --project <dir> --config --manifest --macros --cache`
  - `gikh lexicon --add <ns.sig> <yid> --project --lexicon --manifest --macros`
  - `gikh lexicon --scan <path>`
  - `gikh lexicon --suggest [--from-scan <f>] --lexicon --common-words`
  - `gikh bridge --generate --check`
  - `gikh to-hybrid <file>`
- Exit codes: scan 0; audit 0/1/2; `--add` 0/1; `--scan` 0/1; `--suggest` 0; no index store 2.

## Validation done
- `bash -n` passes on all five files.
- Against `GIKH_ROOT=.../w08-tests` (real fixtures, no implementation): each FAILs with one line and leaves that tree unchanged (git porcelain digest and file count identical; its `.build` pre-existed):
  - W08.1: `no golden Tests/Fixtures/W08/apps/cli/config.yaml (generate with scripts/w08-goldens.sh in a reviewed lock change)`
  - W08.2: `bibliotek/manifest.yaml does not exist (step 4 needs the real manifest: no bibliotek/ directory yet)`
  - W08.3: `Tests/Fixtures/W08/audit-build/Package.swift does not exist (the audit build fixture is written by the test writer at lock time)`
  - W08.4: `no bibliotek/ directory: nothing was generated yet (W07)`
- Mock under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-checks/`: `root/` is a throwaway repo with copies of the fixtures and fake apps. `bin/` holds shims for `swift`, `xcodebuild` and `xcodegen`. `binout/gikh` is a Python mock that wraps `evidence/W08/reference/scanref.py` for scan and audit, derives the lexicon messages from the TL rules, and copies the `suggest` outputs from the fixtures' expected files. `env.sh` sets it up. `w08-goldens.sh` ran against it and produced the goldens, and then all four scripts reached their pass lines (also with `.mode-a` moved away, which exercised the `to-english` path, and with a non-git copy for W08.4).
- Each fails when the mock is made wrong:
  - W08.1: one byte in the table output; one byte appended to a golden (`scan.yaml`); a changed Mode A source (pin message); a missing anchor; a missing app golden directory; no Mode A source for an app.
  - W08.2: `--add` accepting the collision; `--suggest` touching canonical.
  - W08.3: an uncovered row missing from the audit; no index store produced.
  - W08.4: one byte of the regenerated library differing; a locale-dependent generator; one byte changed in the committed generated file.
- Not exercised: the real tool, `xcodebuild` and `xcodegen`, the real SDK-dependent builds, and `he_IL.UTF-8` effects (the locale exists on this machine; the mock ignores it except in the `locale_dep` case). No GUI app was launched. No jj/git command that writes was run in the workspace.

## SHA-256 of the added files (final, after the last edit)
b701ff67c94784698f83ca425039b18dfbf2f5530c2ecaf6179c0c7e8826bc08  scripts/checks/W08.1.sh
113b167d8246807f418ce73d3abfc26f11d7bdc23416762f2f8fa270c313610c  scripts/checks/W08.2.sh
5a04d669bc30fa429dce199bf44ecbecbe6d124fbf60aa4c1bae29216b3df508  scripts/checks/W08.3.sh
64b8cfba305451a317a58118fe7a6c332a61534b02c20f16f8e50dfbc295a9e9  scripts/checks/W08.4.sh
02bf5aa5c9d9ec6942df164710c4dc53f9fae2cd9b9b84b27cde39283952b4f1  scripts/w08-goldens.sh

VERDICT: CHECKS WRITTEN
