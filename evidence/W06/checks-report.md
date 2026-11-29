# W06 check scripts: report

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w06-checks`. Added only `scripts/checks/W06.1.sh` to `W06.6.sh`. Nothing else was touched there. No jj or git write command was run.

## Scripts

All six: line 2 is `# name:`, `GIKH_ROOT` default, EXIT trap that removes the temp dir and any `.build` or `.swiftpm` created under `Tests/`, `scripts/` and `Spikes/`, one-line precondition failures, raw-byte `cmp`, nothing stripped before comparing. The Swift suite runs first (W03.2 pattern, count > 0 required). The CLI part comes after it.

| Script | Criterion, plan section | Checks | Pass line |
|---|---|---|---|
| W06.1 | W06.1, §2 (+§7) | The locked suites `W06_1_` (goldens, fmt form, warnings, store A→B, `projectAdditions`) and `W06_0_` (smaller parts) pass and each ran at least one test. Fixtures must exist. | "A→B goldens (W06_1_) and the smaller parts (W06_0_) pass" |
| W06.2 | W06.2, §3 | `W06_2_` passes. Then the real CLI: copy names, syntax, senses and missing to a temp dir. Write a project dictionary with the two P6 entries. Run `to-yiddish a -o b --project --module Shop --lexicon <fixture>`, `verify b`, then `to-english b -o c ...`. `cmp` each `c/n.swift` with the original. | "A→B→A byte-exact for ..." |
| W06.3 | W06.3, §4 | `W06_3_` passes. Build `gikh`. Make a SwiftPM package that uses GikhPlugin, then `to-yiddish` of the store project, then `swift build`, then locate the store, then `to-english --index-store`. Result must equal `store/main.swift` byte for byte with no warning. Control without the index: exactly 4 warnings at lines 19, 20, 21, 21, and the output differs. | "W06.3 passed ..." |
| W06.4 | W06.4, §5 | `W06_4_` passes. Same package with `let total: Int = box` appended. `swift build` must fail with `main.gikh:22:` in its output. `to-english` with no index: exit 0, output equals `broken/main.swift.expected`, exactly 4 warnings at 19, 20, 21, 21 naming both candidates. | "W06.4 passed ..." |
| W06.5 | W06.5, §6 | `W06_5_` passes. `gikh to-yiddish Tests/Fixtures/W06/corpus/missing.swift --lexicon ...` run from the repo root. Exit 0. stderr holds exactly the 5 untranslated-word lines (path as given) and no line containing "keyword". One `to-yiddish:` summary line ending `untranslated words: widget, frobnicate, http`. stdout contains `Widget`, `frobnicate־צאל`, `http־קעפל`. | "W06.5 passed ..." |
| W06.6 | proposed W06.6, §8 | `gikh lexicon --compiled-lexicon lexicon` output equals `Sources/GikhCore/Generated/CompiledLexiconText.swift` byte for byte. | "compiled lexicon is current" |

Preconditions, each a one-line failure:
- fixture files present
- exactly one `store/*.yaml.expected`
- `Plugins/GikhPlugin` present (W06.3 and W06.4)
- `Tests/GikhCoreTests/W06_N_*.swift` present
- `lexicon/` and the generated file (W06.6)

The package scripts also fail with a clear reason if:
- the build leaves no `v5` directory
- the build leaves more than one `v5` directory
- the store has no units
- the broken Mode A input does not have 22 lines

## Ambiguities in the plan and the reading chosen

1. **Scripts named.** The plan names a script only for W06.2, W06.3, W06.4, W06.5 and W06.6. For W06.1 it names a Swift suite only. I wrote W06.1.sh in the W03.2 pattern. It also runs `W06_0_`, because no other script runs that suite.
2. **Suite first in W06.2 to W06.5.** The plan describes only the CLI part for these. I run the locked Swift suite first, as W05 does. This is stronger than the plan, not weaker.
3. **W06.3 package target.** The plan says one library target `Store` with the plugin. The target also needs `sources: ["main.gikh", "prelude.swift"]` (the W04 hello-package does the same). With the mock plugin a library target holding a plugin-generated `main.swift` builds, and the store is at `p/.build/out/v5`. SwiftPM prints `warning: no rule to process file ... main.gikh` (known W04 warning). Nothing asserts on swift build warnings.
4. **Evidence log.** The plan says "Log everything to `evidence/W06/W06.3.log`". A check must not change the tree, so the script prints everything to standard output and `check.sh` keeps it in `.build/check-logs/W06.3.log`. The orchestrator can copy that log to evidence.
5. **Index store.** The script requires exactly one directory named `v5` within 3 levels of `p/.build`. Zero or several fail with a message.
6. **Control warning pattern.** Columns are not asserted. Only the line numbers (19, 20, 21, 21) are. The file part of the pattern is `.*main\.gikh`, so the path as given is accepted. The Hebrew signature and the word are read from the fixture `.yaml.expected` (the `yiddish:` line), not typed in the script.
7. **Summary line (W06.5).** I read the `to-yiddish:` summary line from stderr, because with a single file the Mode B goes to stdout.
8. **W06.2 extras (my additions).**
   - The project dictionary must be byte-unchanged after `to-yiddish`, because both entries already exist.
   - `to-english` must print no `warning:` line.
   - `to-english` must write exactly the four files.
   - Each `.gikh` must contain a Hebrew letter and an RLM, and must differ from its input.
   - To write the dictionary file, the script takes the Hebrew file name from the fixture `*.yaml.expected` name.
9. **W06.5 keyword check.** The plan says to use `grep -c` for "keyword". I compare in Python: no stderr line contains "keyword", and the warning list is exactly the 5 lines.

## What the implementer must know

- `to-yiddish <file-or-dir> [-o dir] [--project dir] [--module M] [--lexicon dir]`
  - A single file without `-o` writes Mode B to stdout and warnings plus the summary to stderr.
  - With `-o`, a file goes to `<dir>/<stem>.gikh`, and a directory goes to `<dir>/<relative>/<stem>.gikh`.
  - It creates or appends `<project>/לעקסיקאן.yaml` (byte-equal to the fixture for the store project) and does not touch it when there are no additions.
- `to-english <gikh-or-dir> -o dir --project --module --lexicon [--index-store dir]` writes `<dir>/<stem>.swift`. Exit 0 even with warnings. With a directory input it writes exactly the swift files and nothing else.
- Warning format: `<path as given>:L:C: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from"`.
- `gikh verify <dir>` exits 0 on the A→B output.
- `gikh lexicon --compiled-lexicon <dir>` prints the generated file to stdout.
- The `gikh` product must build with `-Xswiftc -warnings-as-errors`.
- `--index-store` takes the directory that contains `v5` (`p/.build/out`).

## Validation

- **`bash -n`:** all 6 pass. A scalar dump of all 6 scripts found no format characters (U+200F, U+2067 and similar) and no characters other than Hebrew, § and the arrows in comments. The `\u` hazard was fixed in W06.2 with `chr(0x200F)`, and no script contains `\u` plus four hex digits.
- **Real tree, `GIKH_ROOT=.../w06-tests`**, log in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06-checks/real-tree.log`:

  | Script | Exit | Last line |
  |---|---|---|
  | W06.1 | 1 | "the W06_1_ tests failed or crashed (swift test exit 1)" |
  | W06.2 | 1 | "the W06_2_ tests failed or crashed (swift test exit 1)" |
  | W06.3 | 1 | "the W06_3_ tests failed or crashed (swift test exit 1)" |
  | W06.4 | 1 | "the W06_4_ tests failed or crashed (swift test exit 1)" |
  | W06.5 | 1 | "the W06_5_ tests failed or crashed (swift test exit 1)" |
  | W06.6 | 1 | "Sources/GikhCore/Generated/CompiledLexiconText.swift is missing or empty" |

  After the run, `git status --porcelain` in that tree was unchanged and no `.build` or `.swiftpm` directory was added under `Tests/`, `scripts/` or `Spikes/`.
- **Mock:** a throwaway tree in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06-checks/mock`.
  - It holds a real SwiftPM package with the real GikhPlugin source, a `gikh` executable that execs `mockgikh.py`, the W06 fixtures copied from w06-tests, and one trivial Swift Testing test per suite `W06_0_` to `W06_5_`.
  - `mockgikh.py` emits the expected outputs. For the store project its `transpile-for-build` writes Mode C Swift with Yiddish names that really builds with `swift build` and produces a real index store.
  - The prototype (`evidence/W06/prototype`) was not wrapped.
  - Limit: the mock `to-english` does not read the index. It checks the script logic, not the index reader.
  - All 6 scripts reached their pass line, each exit 0.
- **Forbidden cases on the mock** (log `sab.log`; every case exits 1 with the sensible reason shown there):
  - A failing Swift suite, for each of W06_0_ to W06_5_.
  - W06.2: one byte changed in the round trip; RLM marker removed; `verify` fails; a `to-english` warning; the project dictionary changed.
  - W06.3: wrong name with the index (`crate.load(from:)`); warning with the index; control with only 3 warnings; one candidate missing from a warning; a warning at the wrong line; control output equal to the original; a `to-yiddish` warning; project dictionary differs; non-zero exit.
  - W06.4: only 3 warnings; a candidate missing; a warning at the wrong line; non-zero exit.
  - W06.5: a warning missing; a keyword warning; the summary missing; an English name in the output; non-zero exit.
  - W06.6: generated file differs.

  The W06.4 "package does not build" and `main.gikh:22:` checks ran for real against `swift build` on the mock package. I did not make the type error disappear to test the opposite case separately.

## sha256 of the files added

```
155e358f4196a07ccd3d2c5160c24a36fb165b0dfb75580f29de0627294ab527  scripts/checks/W06.1.sh
fba2dc3a74ee6b102b8eb1c0a9777f4b9ae5b296b9365cfd4dae465f6fa4ea96  scripts/checks/W06.2.sh
7ac1b8b3feb625d3281a3d088800b3a5f333de800fc31cec7e4983fe1ba51832  scripts/checks/W06.3.sh
f1435b9a2e9d99c3b9b2991c26c44134e92ff48d3142338890accdf3d5ef651a  scripts/checks/W06.4.sh
7c4d48747f0399faeaa8aa2d9e4c9b163d0d755224e682f43d948b004f450c89  scripts/checks/W06.5.sh
d296aac60b467226bd32cb942c1b64e67c20579ecce8ad221ce1c6d318aa9227  scripts/checks/W06.6.sh
```

VERDICT: CHECKS WRITTEN
