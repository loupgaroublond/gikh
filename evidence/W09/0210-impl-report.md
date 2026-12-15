# Task 0210, implementation: the changes the second review of part 2 requires

Lane t0206-impl (round two), 2026-12-15, in the jj workspace `.worktrees/rev-0206`, on parent
`oyksyxwslqqx`. Decision: D-0160. Tests: the 32 held tests of `evidence/W09/0210-tests-report.md`,
activated as byte-identical copies (`cmp` of all seven: no difference). Run log:
`evidence/W09/0210-impl-run.log`.

Status: done. All four rulings are implemented; nothing failed. What was not checked is in
section 4.

## 1. What changed

### Ruling 1: the build and `gikh fmt` agree on the last letter

`BuildForm.firstWordNotInFinalForm` (`Sources/GikhCore/ModeBFormatter.swift`) no longer has rules
of its own. It runs `fmt`'s own step 2 (`ModeBFormatter.spell`, the compiled spelling and keyword
tables) and refuses the first word that `fmt` would rewrite and that ends in a bare כ מ נ פ צ (or
is a marked entry's word typed with a final letter). So:

- a word `fmt` leaves is never refused: `מיטטיפ`, the recorded variant of a keyword's word that
  `fmt` keeps as a name, now builds (in backticks or bare, as a property, a label, a variable);
- the official form in the message is what `fmt` writes: `טיפּ` for `טיפ`, `קלאַפּ` for `קלאפ`,
  not the word with a final letter.

The function gained a parameter `keywords: KeywordTable = .compiled`; the `marks:` parameter is
now the whole spelling table `fmt` would use (the held `T0210_6` tests pass a generated one).

### Ruling 2: `to-hybrid` says the compound collisions

`toHybridCommand`, Mode A input: the `compoundCollisions` lines are printed after the warnings,
the same lines as `to-yiddish`. Exit status and output unchanged.

### Ruling 3: the files of one `gikh fmt` call are one program

`fmtCommand` formats every file before writing any. `FormattedModeB` now carries the names of
its file by spelling (`names`, internal); `ModeBFormatter.joinedNames(in:)` merges them over all
files of the call and applies the rule of D-0158 item 2 as before (two spellings that come out
alike are two names when both are declared, or both are spellings the build accepts), now with
"declared" and "accepted" meaning anywhere in the call's files. If there is one such pair, no file
of the call is written, exit 1, one error line per place with its own file, plus one closing line
`gikh: fmt: no file was changed: the files of one call are formatted together or not at all`
(only when the call has more than one file). `FormattedModeB.joinedNames` (one file) is now
computed from the same function, so `fmt -`, `to-english` and `to-yiddish` of Mode B behave as
before.

### Ruling 4: a hand-made dictionary entry written like a compound entry is refused

`setup()` in `Sources/gikh/TranspileCommands.swift`: what was a warning is an error; the command
converts nothing and exits 1. The line is
`<dictionary>:<line>: error: "<english>" is written <yiddish>, which holds a compound entry of the lexicon and reads back as "<other english>"`.
This holds for every command that goes through `setup()` with `--project`: `to-yiddish`,
`to-hybrid` (Mode A and Mode B input) and `to-english`.

### Docs

`docs/fmt-and-verify.md` §3.5a (one call, one program; the rule; the limits), §7.1 (the build
check is `fmt`'s step 2), §3.3 and §10 wording; `docs/a-to-b.md` §4.2 step 4a (`to-hybrid` prints
the lines); `docs/lexicon-format.md` §5.2 (the dictionary case is an error). F5 and F6 are not
changed; F5's consequence (`אינ` as a variable's name) is now written as a limit in §3.5a.

## 2. Verified (all on the final tree, foreground runs)

| Check | Result |
|---|---|
| `swift build` | Build complete |
| `swift test` | 1231 tests in 178 suites: 1210 pass, 21 fail, 76 issues; the 21 are all in the seven suites `T0157_1..4`, `T0158_1..3` (red by design). Tail in the run log |
| `--filter '\.T0210_[23456]\|\.T0206_\|\.T0189_'` | 99 tests in 15 suites passed |
| `--filter '\.T0210_1'` | 6 tests passed (212 s) |
| held files | seven `cmp`-identical to `Tests/Fixtures/T0210/held/*.swift.txt` |
| `gikh verify Examples` | `verified 47 files: no problems`, exit 0 |
| `gikh lexicon --check lexicon` | `1043 entries, 1100 candidates, no conflicts`, exit 0 |
| five apps, `.gikh` to Mode A and back | byte-identical to the originals and to the committed `.gikh`; project dictionaries unchanged; log identical to the run with the tool before the change |
| Mode C of each app (`to-hybrid`) | `diff -r` against the output of the tool built from `oyksyxwslqqx`: identical for all five |
| `transpile-for-build` of every example `.gikh` | 47 files, 0 refused |
| `gikh fmt Examples` | exit 0, `jj st` shows no file under `Examples` changed |
| `scripts/testlock.py verify` | 47 problems, all of known kinds: 5 locked files changed without a manifest update (the part-2 proposed lock changes, not mine), 34 unlocked files, 7 new files (the activated copies), the old commit `ab3683480`. No locked file changed by this task |

Hand runs:

- `מיטטיפ` as a stored property, an argument label, a backticked variable and inside an
  interpolation: `fmt` exits 0 with 4 warnings and leaves it; `compile`, `to-hybrid`,
  `transpile-for-build` accept the file; the program prints `1 2`.
- The same file with `טיפ`: `compile` refuses at 1:27 naming `טיפּ`; `verify` names the same.
- `נעצ־קום`, `נעצ_ב`, `נעצ2`, `טיפ־נאמען`, `קלאפ־נעץ`, `אינ` and `` `אינ` `` are refused with
  exactly what `fmt` writes; `נאמען` and `נאמען־נעץ` (a variant not at a last letter) build, as
  before.
- `fmt d d`, `fmt d ./d`, and a file given twice beside the declaring file: exit 1, nothing
  changed. One file given twice alone is formatted.
- Ruling 4 with a real lexicon copy holding a compound entry: all four commands print the error
  at `לעקסיקאן.yaml:3`, exit 1, write nothing. Without the dictionary, `to-hybrid` of the English
  file prints the two collision lines and exits 0.

## 3. Choices for DECISIONS.md

1. **`to-english --project` refuses such a dictionary too.** The held tests pin only `to-yiddish`
   and `to-hybrid`. All three share `setup()`; one rule for one dictionary seemed better than a
   warning in one direction. Cost: Mode B written with such a dictionary before this change cannot
   be read back until the entry is corrected.
2. **The build check refuses only last-letter rewrites, by `fmt`'s own code.** A recorded variant
   that does not end in a bare כ מ נ פ צ (`נאמען`) still builds, as before (D-0127: the build does
   not check spellings). The seven variants ending in bare פ are refused, as the held tests pin.
3. **A group of joined names is reported with each place's own file**; the other name's place is
   written `(<file>:<line>:<column>)` when it is in another file. A closing line says no file was
   changed, only for calls of more than one file.
4. **Files are compared as given**: the same file given twice counts once per mention (harmless:
   same spellings); files of two unrelated programs in one call are one program. Separate calls
   are not seen together; that limit is in §3.5a.
5. **Keyword-variant warnings are no longer printed when the call is refused for a join** (the
   call returns before them). Before, each file printed its own as it was handled.

## 4. Not verified, and limits

- **`gikh fmt` over the wrapper library's `.gikh`: there are none.** `Sources/` and `bibliotek/`
  hold no `.gikh` file (the library is generated Swift), so that check has nothing to run on.
  The only other `.gikh` outside `Examples`, `Tests` and `evidence` are under `Spikes/`; not run.
- **A marked entry in a real build** was not rerun this round (round one did it with a
  regenerated table); `T0210_6` and `T0206_2` cover the function with generated tables.
- No GUI check, no app build (`.app`), as instructed.
- The run log holds the failed-test list and tail of the full run, not the whole output.

## 5. The speed of `T0210_1`

Measured: `transpile-for-build` of a two-line file takes 0.78 s, `to-hybrid` 0.78 to 0.80 s,
`verify` 0.08 s. A sample of the process puts 281 of 286 samples in one line,
`BuildCommands.swift:169`, `CompiledBibliotek.modeCDictionaries(keywords:fallbacks:)`: building
the Mode C dictionaries from the compiled library tables, mostly string comparison with Unicode
normalization (hashing and comparing Yiddish keys). It is a start-up cost paid once per process,
not per file, and this is a debug build. I changed nothing: making it faster means changing how
those tables are built (keys compared by scalars or bytes, or built lazily), which is outside this
task. It would also speed every build-plugin call, one process per `.gikh` file.
