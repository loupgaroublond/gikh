# Tasks 0101 and 0102 (D-0054): implementation report

Implementer: impl-w06. Workspace: `.worktrees/t0089`, base `b69f100`, which includes W07 and task 0088.

Nothing under `Tests/`, `scripts/` or `Spikes/` was changed, and neither was `lexicon/`. No jj or git command that writes was run. No GUI app was launched, and no helper agent was used. Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/` (`t0102-checks/`, `t0102-real/`, `apps-0102/`).

Task 0101's 12 tests pin D-0053 and passed before this change; nothing was needed for them.

## 1. What changed, per file

`git diff --stat`: `LexiconCheck.swift` +20/−2, `TranspileCommands.swift` +7, `docs/a-to-b.md` +18.

### `Sources/GikhCore/LexiconCheck.swift`

`LexiconCheck.respellingMerges(in:spellings:)` now implements the rule; the phase-1 body returned `[]`.

- For each entry of `lexicon.entries`, in order, its word is respelled with `ModeBFormatter.spellWord(_, spellings:)` without keyword words: normalized, then every recorded variant in official spelling. This is `ABSpelling.official`, the spelling A→B writes.
- If an earlier entry has the same respelled word but a different written word (exact scalars), the entry and the first such earlier entry form one `RespellingMerge`: `official` is the respelled word, `first` the earlier entry and `second` this one.
- Entries with the same written word are never a merge.
- Candidates are not looked at (`lexicon.entries` holds none).
- The earlier entries are kept per respelled word, so the check is linear in the number of entries.

`RespellingMerge` and its `message` are unchanged from phase 1.

### `Sources/gikh/TranspileCommands.swift`

In `setup`, right after a `--lexicon` is loaded and before the project dictionary or any input is read, the function is called with `SpellingTable.compiled`.
- Each merge is printed as `<second.location>: error: <message>`, and `setup` returns nil.
- All three commands (`to-yiddish`, `to-english`, `to-hybrid`) then return 1 before reading or writing any file (`guard let setup = setup(options) else { return 1 }`).
- The compiled lexicon (no `--lexicon`) is not checked; it has no merge (§4).

### `docs/a-to-b.md`

- §8.1 states the refusal: when, the rule, the message format, the exit status and what is not checked.
- §11 item 11 records D-0054 and why it is a separate function called only by the commands.

## 2. Tests

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warning.
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors`: exit 0, exactly 527 tests, including the 3 `W06_10_LexiconMergesCheck` tests that waited for this. The last lines:

```
✔ Suite W02_11_OtherInvisibleCharacters passed after 2.696 seconds.
✔ Test run with 527 tests in 61 suites passed after 2.697 seconds.
```

## 3. Check scripts

All were run with `NO_COLOR=1 GIKH_ROOT=<t0089> bash scripts/checks/<n>.sh` on the final code. Logs are in `tmp/t0102-checks/`.

| Script | Exit | Result line |
|---|---|---|
| W06.8 | 0 | `a merging --lexicon is refused before any output, and compounds with a keyword's variant are written officially and read back`. This was the first real run of its pass path: `17 W06_9_/W06_10_ tests ran and passed`; `the merging --lexicon is refused by to-yiddish and to-english (exit 1, every merge named, nothing written)`; `the compound fixture is written in official spelling, passes gikh verify and round-trips byte for byte`. |
| W06.1 | 0 | `A→B goldens (W06_1_) and the smaller parts (W06_0_) pass` |
| W06.2 | 0 | `A→B→A byte-exact for names syntax senses missing (gikh to-yiddish, gikh verify, gikh to-english, cmp)` |
| W06.3 | 0 | `W06.3 passed: the index resolves load(from:) and load(of:) at every use` |
| W06.4 | 0 | `W06.4 passed: output produced and every ambiguous spot warned with file:line and both candidates` |
| W06.5 | 0 | `W06.5 passed: the three missing words stay English and are reported` |
| W06.6 | 0 | `compiled lexicon is current (4677 lines)` |
| W06.7 | 0 | `A↔B never turns a name into a keyword through a spelling change, and asks no entry for operators or names left as written` |

After all runs:
- `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d` is empty;
- `python3 -I scripts/testlock.py verify --tree-only` gives `lock: 476 locked file(s) verified`;
- `git status --porcelain` lists only `LexiconCheck.swift`, `TranspileCommands.swift`, `docs/a-to-b.md` and this report.

## 4. The real lexicon

The check, run with the real `lexicon/` (962 entries; `gikh lexicon --check lexicon`: `962 entries, 1018 candidates, no conflicts`) and the compiled spelling table, returns no merge. Command: `gikh to-yiddish <scratch>/main.swift --lexicon lexicon`, which runs `respellingMerges` in `setup`. It exited 0 with no `error:` line and wrote its output (`tmp/t0102-real/`).

## 5. The five apps, rerun with the new binary

Script: `tmp/apps-0102/run-apps.sh` (the W06 one with this binary). It uses the real compiled lexicon, and the apps' project dictionaries go through `--project` (no `--lexicon`, so the new check is not involved).

| App | Files | Byte-exact back | to-yiddish warnings | to-english warnings | `gikh verify b` | Mode C parse | Project dictionary |
|---|---|---|---|---|---|---|---|
| cli | 7 | 7/7 | 0 | 0 | no problems | 0 errors | none |
| swiftui | 8 | 8/8 | 0 | 0 | no problems | 0 errors | none |
| charts | 8 | 8/8 | 0 | 0 | no problems | 0 errors | unchanged |
| swiftdata | 10 | 10/10 | 0 | 0 | no problems | 0 errors | unchanged |
| viewer | 9 | 9/9 | 0 | 0 | no problems | 0 errors | unchanged |

- **42/42 byte-exact**, no warning at all, no `error:` line, and no keyword-variant or `keywordCollision` line.
- **The Mode B changed since the 0089 run, because of W07, not this task.**
  - cli and swiftui are byte-identical to the 0089 run.
  - charts (2 lines), swiftdata (1) and viewer (6) differ only where the 10 `set`/`Set` names of the earlier reports are now translated by W07's dictionary 2 (for example `Set<״שטאָט>` → `״מענגע<״שטאָט>`).
  - So W07 has closed the last "names left English" of the W06 report: the five apps now have no Latin name.

## 6. Choices D-0054 and the tests did not settle

1. **The check runs only with `--lexicon`.** The compiled lexicon is checked here (§4) rather than on every run, because it cannot change without a rebuild. Alternative: check it on every command (cheap); I left it out because the brief places the call right after a `--lexicon` is loaded.
2. **The check runs before the project dictionary is read.** A merging lexicon is reported even when the project dictionary has its own error; that error would only be reached after the lexicon is fixed.
3. **An entry with `english: nil` is printed without ` = …`**, as `gikh lexicon` describes entries. The tests use entries with English only.

## 7. Anything wrong in a test or the script

Nothing found. The 17 tests, their fixtures and `W06.8.sh` passed as written on the first real run, and none was edited.

VERDICT: DONE — 527 tests pass
