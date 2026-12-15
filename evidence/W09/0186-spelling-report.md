# Spelling pass, part 1 (tasks 0186, 0187): report

Two lanes worked in the jj workspace `.worktrees/spell`, on top of `attempt-003`. The first stopped
at its context limit (`evidence/W09/0186-handover.md`); the second finished the brief. Nothing is
pushed, the `attempt-003` bookmark is not moved, the lock is **not** updated.

## What changed overall

**First lane** (changes `opvlnomo`, `mmznksor`, `uvorsxxr`):

- `tools/respell/`: the rules (`spelling.py`), the tier reader, `respell.py` (`lexicon`, `apply`,
  `audit`) and `word-map.tsv`, the 243 old → new spellings.
- The lexicon: 242 words respelled; the permitted canonical edits (six respellings, `guard` → היתר,
  the 18 C3 words moved in); the old spelling recorded as a variant (in the canonical tier too,
  accepted by D-0152 item 2).
- The compiled tables and the wrapper library regenerated; the module `״אָביעקטיװ־צע` renamed.
- The five example apps' `.gikh` files regenerated from their Mode A originals; the viewer's
  samples and keyword list respelled. Strings and comments are unchanged (D-0152 item 4: later).
- `condition` stays באַדינג (D-0152 item 1).

**Second lane** (changes `zovusnpo`, `wotnwvkt`, `ovxlloxy`, `xtnnqpqy`, `loxknlxr`, `nxvuuuyo`,
`symrklsr`, `uxvmvxlo`, and the one that holds this report):

- **`gikh fmt` rewrites the two-letter spelling of a keyword** (D-0152 item 3), in
  `Sources/GikhCore/ModeBFormatter.swift`. The rule is narrow: a keyword's variant is rewritten
  only when writing its digraphs as ligatures gives the keyword's word (the same greedy rule as
  `tools/respell/spelling.py`). Every other variant of a keyword is still left and reported
  (task 0085), also the other direction (a ligature where the official word has two letters, as in
  the W05 fixtures). After `#` the same holds. `verify` reports the two-letter form with the
  ordinary message `non-official spelling "…"; the official spelling is "…"`. New tests were
  written first and seen red (`evidence/W09/0186-fmt-keyword-tests-red.txt`).
- **The pinning test of task 0187**: `Tests/GikhCoreTests/T0187_LexiconSpelling.swift`.
- **Locked files**: see below.
- **Documents**: `gikh-design_5.md` (spelling rule 1; the seven words of the keyword list; the
  phrase before the list; the summary row "Points" and a new row "Digraphs"; nothing else),
  `docs/lexicon-format.md` (§2.2 and §3.5), `docs/fmt-and-verify.md` (§3.2, §6.2, three
  examples), `docs/a-to-b.md` §7.3, the header comment of `lexicon/canonical.yaml` (comment lines
  only; `CompiledLexiconText.swift` regenerated because it embeds the file), `README.md` (the
  Yiddish line), real-word examples in `docs/b-to-c.md`, `docs/mode-b-lexer.md`,
  `docs/bibliotek-generator.md`, `docs/tooling.md`, `docs/w09-test-plan.md` (by `respell.py
  apply`), and comments in four files of `Sources/GikhCore/`.

## Tests

`swift build`: complete. `swift test` (run at `symrklsr`; the one commit after it changes a comment
in the lexicon and the generated file that embeds it, then `swift build` and W06.6 were run):

```
✘ Test run with 1126 tests in 162 suites failed after 21.728 seconds with 76 issues.
```

1126 = 1115 + 11 new (6 in `T0186_KeywordTwoLetterForms`, 5 in `T0187_LexiconSpelling`).
Exactly 21 test functions fail, all in the seven suites `T0157_*` and `T0158_*` (red by design);
all 76 issues are in those files; no other test is red. Before this lane: 43 failing functions,
122 issues (`evidence/W09/0186-test-run-1-failed.txt`).

## Checks

`scripts/check.sh` itself was not run: its LOCK lines fail until the re-lock. The check files were
run instead, without the GUI ones; the result lines are in `evidence/W09/0186-checks-w00-w08.txt`
and `evidence/W09/0186-checks-w09.txt`.

- **W00 to W08, non-GUI (85 checks)**, through `GIKH_CHECKS_DIR` (a copy of the check files). First
  run, before the changes to locked files of the checks: 79 pass, 6 fail. W04.11, W05.10 and W08.3
  failed on spelling and pass after the changes listed below. W08.1 failed only because the
  workspace has no `.mode-a/`; it passes with `GIKH_MODE_A_DIR` set to the main checkout's. Two
  still fail, as they must: **W00.3** (the lock: the proposed changes are not locked) and **W00.7**
  (it requires every test to pass; the 21 red-by-design tests fail it, as before the pass. Its
  count, 1126, is right with the new count file). W05.9, W06.7 (the rule of task 0085) pass
  unchanged.
- **W06.6** (the compiled lexicon text) and **W09, non-GUI (49 checks)**, each run with `bash
  scripts/checks/<ID>.sh` from the root (`GIKH_ROOT`, `NO_COLOR=1`, `GIKH_MODE_A_DIR`): 35 pass, 15
  fail: W09a.3, .11; W09b.3, .10, .11, .12; W09c.3, .10, .11; W09d.3, .10, .11; W09e.3, .5, .11.
  Every one of the 15 is recorded as failing with the same reason in logs made before the pass
  (`evidence/W09/*.log` of the main checkout; W09b.11 had 11 lines there and has 10 now). I did not
  run them at the commit before the pass, so "no check went from pass to fail" rests on those
  logs, not on a baseline run of mine. Passing among them: W09.0, W09.0b, W09.1, W09.13 and for
  every app .1, .4, .6, .7, .12 where not named above (the Yiddish apps build with xcodebuild,
  `gikh verify` passes and `gikh fmt` changes nothing).
- Commit `nxvuuuyo` changed the header comment of `lexicon/canonical.yaml` without regenerating
  `CompiledLexiconText.swift`; the next commit (`uxvmvxlo`) does. W06.6 would fail between them.


## Locked files changed (a proposed lock change; not re-locked)

`python3 -I scripts/testlock.py verify` fails, as it must until the change is reviewed and
re-locked: 32 changed files and 3 new ones. Every commit that touches `Tests/` touches nothing
outside `Tests/` (changes `zovusnpo`, `wotnwvkt`, `xtnnqpqy`, `symrklsr`); `scripts/` is in its own
commit (`loxknlxr`).

### 1. Mechanical respelling (30 files)

Whole words replaced from `tools/respell/word-map.tsv`, nothing else. To reproduce, from the tree
before the change (`jj new uvorsxxr` or `git checkout b9c3a095`):

```
python3 -I tools/respell/respell.py apply \
  Tests/Fixtures/T0145 Tests/Fixtures/T0146 Tests/Fixtures/T0155 Tests/Fixtures/T0156 \
  Tests/Fixtures/T0163 Tests/Fixtures/W04/bibliotek-compile Tests/Fixtures/W08/audit-build \
  Tests/GikhCoreTests/T0145_1_ToHybridComputesFacts.swift Tests/GikhCoreTests/T0145_2_Meaning.swift \
  Tests/GikhCoreTests/T0146_1_AnchorRecord.swift Tests/GikhCoreTests/T0156_1_KeyPathForms.swift \
  scripts/checks/W08.3.sh
```

Why each group: the tests and checks that use them run the real tool with the real compiled
tables, so the old spellings no longer lexed as keywords or matched the library.

- Tasks 0145, 0146, 0155, 0156, 0163 (22 fixture files, 4 test files): the 22 test functions that
  were red after the first lane.
- `Tests/Fixtures/W04/bibliotek-compile/{main,error}.gikh`: check W04.11.
- `Tests/Fixtures/W08/audit-build/Sources/קליענט/main.gikh`, `…/״פרוב/Wrap.swift` and one line of
  `scripts/checks/W08.3.sh`: check W08.3.

### 2. NOT mechanical (every one)

- `Tests/Fixtures/T0156/forms/key-path-rows.tsv`: besides the respelled words, two column numbers:
  `main.gikh` line 6 column 49 → 48, line 8 column 61 → 59. The words before those places on the
  line are one or two characters shorter with ligatures. A consequence of spelling, not of
  behaviour; the numbers are what `gikh to-hybrid --fallback-report` prints for the fixture.
- `scripts/checks/W05.10.sh`, part (b): **the one behavioural change** (D-0152 item 3). The check
  pinned "no spelling variant turns into a keyword's text under `gikh fmt`"; 28 two-letter
  candidates now do. It now lets a candidate become a keyword's text when the candidate is that
  text with its ligatures in two letters (a function `ligatures` in the embedded script, and one
  condition); the header comment says so. Everything else in the check is as it was.
- New: `Tests/GikhCoreTests/T0186_KeywordTwoLetterForms.swift` (6 tests),
  `Tests/GikhCoreTests/T0187_LexiconSpelling.swift` (5 tests), `scripts/test-counts/T0186-spelling`
  (`11`, so check W00.7's expected count is 1126).

No locked Swift test of task 0085 needed a change: they use fixture tables whose keyword variants
are not two-letter spellings of a ligature word, and the rule was made narrow enough to leave
them as they are. No locked test needed any other kind of change.

### 3. Locked files that still hold old spellings, on purpose

`respell.py apply` would still change words in 193 other locked files: 31 in `Tests/Fixtures/W08`, 124 other fixtures and one script, 38 test files (corrected by the review, finding 1; this said "about 60") (`Tests/Fixtures/`
T0104, T0120, T0134, T0138–T0140, T0157, W02–W09, W08R and the test files beside them; 4,846 of
the words are in `Tests/Fixtures/W08`, pinned copies of the old lexicon). They are not changed:
their tests pass, they carry their own keyword tables or lexicons (placeholder words), and many
use a two-letter word on purpose as a variant. Respelling them is a choice for the orchestrator;
it is not needed for any test or check that was run. The test plans `docs/w02…w08-test-plan.md`
describe those fixtures and are left with them.

## Not verified, not done

- **GUI checks** (W01.6, W01.8, W04.4b, W07.11, W09x.2, .8, .9): not run, by the brief.
- **`scripts/check.sh` as a whole**: not run as itself, because its LOCK lines fail until the
  re-lock. The checks were run through `GIKH_CHECKS_DIR` (a copy of the check files, which skips
  the lock lines).
- **The full read of about 2,100 spellings against the YIVO standard** (task 0187's first
  criterion) for a missing וּ or יִ: only the mechanical tests were run (no two-letter digraph, no
  bare פ, none of בּ דּ גּ תֿ כֿ). A bare א before a consonant remains only in Hebrew-origin words.
- **Words with three or more of ו and י in a row** (D-0141 reading 1: decided per word, listed for
  the user): the greedy rule was applied; no list was made for the user.
- **Strings and comments of the example apps**, the Mode A originals, `mode-a.sha256`, the cli's
  command names (H3): the later lane (D-0152 item 4).
- `LEXICON-REVIEW.md`, `QUESTIONS.md`, `PROGRESS.md`, `tasks/`, `DECISIONS.md`, `Spikes/`, older
  `evidence/`: untouched. The workspace's `DECISIONS.md` is older than the main checkout's.
- The first lane's work was spot-checked, not redone: `respell.py audit` (as the handover says),
  `gikh verify Examples` (47 files, no problems), check W08.4 (the library is what the generator
  makes), the new test that every official spelling with a ligature records its two-letter variant.
