# Spelling pass, part 1 (tasks 0186, 0187): independent review

Reviewer: claude-fable-5-2, in the jj workspace `.worktrees/rev-spell`. I wrote none of the work
under review. Reviewed: the 12 changes `opvlnomo` … `zptrovwo` (`attempt-003..@-`; fork point
`41813718`), against D-0141, D-0142, D-0145, D-0148 items 2 and 9, D-0152 as they stand in the main
checkout's `DECISIONS.md` (read only).

No file under `Tests/`, `scripts/`, `Spikes/` or `lexicon/` was changed by me. Mutations were made
in a scratch copy of the package outside the tree. No GUI check was run. No command was refused by
the permission system.

## Summary

The locked-file changes are spelling only, with one behavioural change (W05.10 part (b)) that is
exactly as wide as D-0152 item 3 and still fails on anything wider. The canonical lexicon holds the
permitted edits and two small things beyond the literal list (finding 5). The word map has no wrong
join. The apps and the library round-trip. The findings below are about what the report says, what
was decided without a record, and one gap in the two-letter rule; none of them is in a locked file.

## Findings, most severe first

### 1. The report undercounts the locked files that still hold old spellings: 193, not "about 60" (medium; the report, not the code)

`respell.py apply Tests scripts Spikes` on a copy of the committed tree changes **195 files**; two
are the new test files (their comments), so **193 other locked files** still hold a mapped old
spelling: 31 under `Tests/Fixtures/W08/`, 124 other fixture files (T0104 5, T0120 8, T0134 14,
T0138 1, T0139 1, T0140 4, T0157 2, W02 1, W03 20, W04 12, W05 23, W06 9, W07 12, W08R 1, W09 10
and `scripts/examples/classify.py`), and 38 files of `Tests/GikhCoreTests/`. The report's section 3
says "about 60". Leaving them is sound (see "The other locked files" below), but the number the
lock decision will cite is wrong by a factor of three.

### 2. A word with two digraphs, one written as a ligature and one as two letters, is neither rewritten nor reported (medium; a gap in the rule, not in a locked file)

Only the all-two-letter spelling is recorded as a variant, and `isTwoLetterSpelling` is consulted
only after the spelling table found the word. 41 official spellings hold two or more ligatures; four
are keywords: `inout` אַרײַנאַרױס, `rethrows` װײַטערװאַרפֿט, `default` געװײנטלעך, `discard` אַװעקװאַרפֿן.
Run by me (`gikh fmt -`, `gikh verify`):

```
װײַטערוואַרפֿט      -> unchanged, no warning; verify reports only the missing bidi markers
ווײַטערװאַרפֿט      -> unchanged, no warning
לאָז א = ב.אױסוואַל  -> unchanged (אױסװאַל is the lexicon word)
ווייַטערוואַרפֿט     -> װײַטערװאַרפֿט   (all two letters: rewritten, as claimed)
```

So such a keyword silently becomes a name. D-0141 says the two-letter spelling is the variant `fmt`
rewrites; it does not say "only when every digraph of the word is in two letters". T0186's test
`everyKeywordWithALigatureIsRewrittenFromItsTwoLetterSpelling` builds only the all-two-letter form,
so it does not see this. Needs a decision and a task (record every combination, or apply the
ligature rule before the table lookup).

### 3. Two things were decided without a record, and the list for the user was not made (medium; process)

- Task 0186's first criterion and D-0141 reading 1 ask for the words with three or more of ו and י
  in a row to be decided per word and listed for the user. The greedy rule was applied to all of
  them and no list was made (the report says so). There are **59** such spellings (1 canonical,
  38 suggested, 20 candidates; e.g. פּריװאַט, געװײנטלעך, אַסאָציִאַטיװיטעט, עקװיװאַלענט, װוּ, געװוּנטשן,
  אומבאַװוּסט, וּוּיד). I read all 59 and all 243 lines of `word-map.tsv`: I found **no wrong
  join** (no ו + ו across a morpheme boundary, no ױ that is vov + yud, no ײ that is yud + khirik-yud;
  ייִ, ויִ and וּ keep their letter). The user has still not been shown the list.
- "An acronym is not joined: each letter stands for itself" (`respelled()` in
  `tools/respell/respell.py`; the candidate וווי״ד stays; written into `docs/lexicon-format.md`
  §3.5 and the header of T0187). No ruling says this; D-0152 records four other points. It needs a
  `DECISIONS.md` entry.

### 4. `gikh-design_5.md`: one change beyond the rulings (low)

Rule 1 now says "recorded in the lexicon" where it said "recorded in the **canonical** lexicon".
Neither D-0141 nor D-0142 says that. Everything else in the diff is what the rulings give: rule 1
(full YIVO pointing, the keyboard as the limit, the ligatures, ײַ = ײ + pasekh, ייִדיש, the two
variants), the phrase before the keyword list, seven words of the list (the six respellings and
`guard` היתר, D-0145), the row "Points" and the new row "Digraphs". The sentence about ייִדיש is
D-0141's reading 1, which the entry itself marks tentative. The placeholder table (`״נאוויגאציע־שטאפל`,
`איז־ליידיק`) is untouched and is labelled "placeholder words".

### 5. The canonical lexicon: the permitted edits, plus two items for the orchestrator to accept (low)

Compared entry by entry (old tier files from `41813718` against the committed ones, by script and
by reading the diff):

- 31 old entries: 24 unchanged byte for byte; 6 respelled exactly as listed (אױב, װעקסל, װאַרפֿן,
  װאַרפֿט, װאַרטן, פּריװאַט), each with `variants: [<old spelling>]` and nothing else; `guard` היטער →
  היתר with no variant.
- 18 new entries: exactly the 18 entries removed from `suggested.yaml` (`available unavailable
  color literal elseif endif file image key path selector source location will did higher lower
  than`), which are the 18 words of C3. 14 words are unchanged; 4 are respelled, each only by the
  ligature rule: אַנדערשאױב, ענדאױב, װעג, װי. Notes: only the sentence " Suggested, for the user to
  review." removed.
- Beyond the literal list: (a) `elseif` has `variants: [אנדערשאויב, אַנדערשאויב, אנדערשאױב]`; the
  first was there, the second is the old spelling, the third (unpointed, with the ligature) is
  neither: `respell.py` derives it from the first. (b) In the note of `file`, the quoted word
  טעקעפּריוואַט became טעקעפּריװאַט (a note, not a word).
- The header comment changed (comment lines). No other line of the file changed.
- No collision: in old and new lexicon alike, no Yiddish word is the official word of two English
  entries, no variant equals another entry's official word, no variant is shared by two entries.
  Every English entry maps to the ligature form of the word it had (apart from `guard` and the two
  point fixes הטטפּור״ל, סופֿאױב). No old variant was lost; every respelled entry records its old
  spelling. `gikh lexicon --check lexicon`: 1043 entries, 1099 candidates, no conflicts.

### 6. Nothing pins `guard` = היתר (low)

Mutation: `yiddish: היתר` → `היטער` in a copy of `lexicon/canonical.yaml`: all 1126 tests give the
same result as before (only the 21 red-by-design ones fail); only check W06.6 fails, because the
compiled text is stale, and regenerating would satisfy it. T0187 does not claim to pin it; D-0145
has no test.

### 7. One name in the viewer's samples still has a two-letter digraph (low)

`Examples/viewer/Samples/בײַשפּיל/בליק/״הױפּט־בליק.gikh:8` and `Examples/viewer/tools/make-samples.py:121`:
`״ווערטיקאַלע־קופּע`. The word is not in the lexicon (the lexicon has װערטיקאַל; the library's name
for `VStack` is `״װע־קופּע`), so `apply` did not see it and `gikh verify` cannot. It is the only
two-letter digraph left in a code token of any `.gikh` file under `Examples/` or of the wrapper
library (scanned by script with strings and comments removed; strings and comments are left on
purpose, D-0152 item 4). No precomposed form (U+FB1D–U+FB4F) is left in any tracked file outside
`docs/w02-test-plan.md`, which describes them.

### 8. Smaller points

- `docs/fmt-and-verify.md` and T0186 keep an example from the W05 fixtures in which the two-letter
  וועקסל is the official word and װעקסל its variant. The rule it shows ("the other direction is
  still reported") is real, but the real lexicon can no longer hold such an entry (T0187).
- Between `nxvuuuyo` and `uxvmvxlo` check W06.6 fails (the report says so). Only the head matters
  if the changes land together.
- The workspace's `DECISIONS.md`, `tasks/`, `PROGRESS.md` are older than the main checkout's; the
  main line has since changed `scripts/examples/fallbacks.py` and added `Tests/Fixtures/T0193`
  (D-0140, the held tests of 0193/0194/0197). Neither overlaps a file of this pass; the T0193 held
  files hold no mapped spelling, old or new (read in the main checkout).

## The proposed lock change

### Reproduction of the mechanical part

From a clean export of `b9c3a095` (`uvorsxxr`, whose `Tests/`, `scripts/`, `Spikes/` are byte
identical to the fork point's), I ran the report's command (`respell.py apply` with its 12 paths):
"31 file(s) changed". Compared with the committed tree (`53ce6a56`) by `diff -rq` over `Tests/`,
`scripts/`, `Spikes/`:

- 30 files byte identical to what was committed;
- `Tests/Fixtures/T0156/forms/key-path-rows.tsv` differs only in the two column numbers;
- `scripts/checks/W05.10.sh` differs (not in the command; hand edit);
- three files exist only in the committed tree (the new ones).

`Spikes/` is unchanged. `tools/respell/` is the same at both commits. `apply` replaces whole words
found in `word-map.tsv` and nothing else, so an expectation can change only in the spelling of a
word; I also read the diff of the four test files and of `W08.3.sh` line by line (16 lines, each a
respelled word inside a string or comment; no assertion added, removed or loosened).

### The non-mechanical changes

- **`key-path-rows.tsv`**: line 6 column 49 → 48, line 8 column 61 → 59. On line 6 one word before
  the place lost one scalar (וווּ → װוּ); on line 8 two did (וועג, שוועבצאָל). I ran
  `gikh to-hybrid Tests/Fixtures/T0156/forms/gikh -o <tmp> --fallback-report <tmp>`: its ten
  `key-path` rows equal the file (file name, line, column, class, English, Yiddish), and 48 and 59
  are the scalar columns of the two names in the fixture. Spelling only.
- **`scripts/checks/W05.10.sh` part (b)**: one function `ligatures` and one added condition
  (`and ligatures(text) != got`), plus the header comment. A candidate may now become a keyword's
  text only when the candidate is that text with digraphs in two letters. This demands less than
  before by exactly the cases D-0152 item 3 names. **It still fails on anything wider**, shown in a
  scratch copy:
  - baseline: exit 0, "gikh fmt makes no keyword text out of any spelling variant";
  - mutant "every keyword variant is rewritten" (`isTwoLetterSpelling` returns `variant != official`):
    part (b) fails, "71 turned into a keyword's text" (first: `#אנדערשאויב → #אַנדערשאױב`,
    `#נישטא → #נישטאָ`, `אבי → אַבי`), exit 1;
  - mutant "the exemption ignores points": the same 71, exit 1.
  The same mutants also fail the locked suites W05_9, W05_10_HashKeywordVariants, W06_7, W06_9 and
  two tests of T0186. The Python `ligatures` is the same rule as `writingLigatures` in
  `ModeBFormatter.swift` and `ligaturize` in `tools/respell/spelling.py` (read side by side).
- **The three new files**: see "Tests" below. `scripts/test-counts/T0186-spelling` holds `11`;
  the run has 1126 tests = 1115 + 11.

### Every locked file changed

"Mechanical" = byte identical to my own run of `respell.py apply` on the pre-pass file.

| File | Kind | Verdict |
|---|---|---|
| `Tests/Fixtures/T0145/meaning/gikh/Model.gikh` | mechanical | accept |
| `Tests/Fixtures/T0145/meaning/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0145/other-facts.txt` | mechanical | accept |
| `Tests/Fixtures/T0145/target/Model.gikh` | mechanical | accept |
| `Tests/Fixtures/T0145/target/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0146/client/yiddish.swift` | mechanical | accept |
| `Tests/Fixtures/T0146/expected/kit-manifest.yaml` | mechanical | accept |
| `Tests/Fixtures/T0146/lexicon/suggested.yaml` | mechanical | accept |
| `Tests/Fixtures/T0146/real/yiddish.swift` | mechanical | accept |
| `Tests/Fixtures/T0155/anchors/Sources/views/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0156/forms/gikh/Model.gikh` | mechanical | accept |
| `Tests/Fixtures/T0156/forms/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0156/forms/key-path-rows.tsv` | mechanical + two column numbers | accept (the tool prints these rows) |
| `Tests/Fixtures/T0156/forms/mode-c/Model.swift.txt` | mechanical | accept |
| `Tests/Fixtures/T0156/forms/mode-c/main.swift.txt` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/control/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/defaulted-parameter/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/other-file/gikh/Ext.gikh` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/other-file/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/other-label/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/protocol-extension/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/T0163/meaning/same-file/gikh/main.gikh` | mechanical | accept |
| `Tests/Fixtures/W04/bibliotek-compile/error.gikh` | mechanical | accept |
| `Tests/Fixtures/W04/bibliotek-compile/main.gikh` | mechanical | accept |
| `Tests/Fixtures/W08/audit-build/Sources/קליענט/main.gikh` | mechanical | accept |
| `Tests/Fixtures/W08/audit-build/Sources/״פרוב/Wrap.swift` | mechanical | accept |
| `Tests/GikhCoreTests/T0145_1_ToHybridComputesFacts.swift` | mechanical (3 lines) | accept |
| `Tests/GikhCoreTests/T0145_2_Meaning.swift` | mechanical (1 comment line) | accept |
| `Tests/GikhCoreTests/T0146_1_AnchorRecord.swift` | mechanical (2 lines) | accept |
| `Tests/GikhCoreTests/T0156_1_KeyPathForms.swift` | mechanical (8 lines) | accept |
| `scripts/checks/W08.3.sh` | mechanical (1 line) | accept |
| `scripts/checks/W05.10.sh` | behavioural, D-0152 item 3 | accept (narrow; still fails on wider rewriting) |
| `Tests/GikhCoreTests/T0186_KeywordTwoLetterForms.swift` | new | accept (see finding 2 for what it does not cover) |
| `Tests/GikhCoreTests/T0187_LexiconSpelling.swift` | new | accept (see finding 6) |
| `scripts/test-counts/T0186-spelling` | new | accept (11; total 1126) |

`python3 -I scripts/testlock.py verify`: 35 problems, exit 1: the 32 files above "changed without a
manifest update" and the 3 new ones "not locked". Nothing else is printed (no line about commit
`ab368348`, which is not in this workspace's history).

No expectation was changed so that a test demands less than before, except W05.10 part (b) as
described.

## The respelling

- **Word map**: 243 lines read. Every pair is the greedy ligature rule applied to the old word,
  except היטער → היתר and the two point fixes. No wrong join found (finding 3).
- **Other tiers**: `suggested.yaml` 1012 → 994 entries (the 18 moved), 154 respelled;
  `candidates.yaml` 1099 entries, 186 respelled. By script: every line of every entry other than
  `variants` differs from the old one only by words respelled under the rule; no key added or
  removed except `variants`.
- **Generated files**: `gikh lexicon --keyword-table` and `--spelling-table` print exactly the
  committed files; W06.6 passes (compiled lexicon text current). Keyword rows: 115 before and after,
  the same English set; each Yiddish text is the ligature form of the old one, except `guard`; 13
  rows changed tier to canonical (the compound keywords and `higherThan`, `lowerThan`); no two
  keywords share a text.
- **Library**: `gikh bridge --generate --check`: 15 files identical (871 wrapped, 25 unwrapped);
  `--lexicon-check`: 0 missing; `--verify-dictionary`: equals the manifest, 883 entries; check
  W08.4 passes. `bibliotek/manifest.yaml` (239 lines) and `macros-and-selectors.yaml` (8 lines)
  differ from before only by mapped words.
- **Apps**: `gikh verify Examples`: "verified 47 files: no problems". Round trip, per app, with a
  private copy of `scripts/examples/check-3.sh` in which the comparison of `mode-a.sha256` with the
  evidence copy does not stop the script (it differs for every app, as before the pass; the
  committed check W09x.3 therefore still fails at that line), `GIKH_MODE_A_DIR` = the main
  checkout's `.mode-a`:

  | App | to-english | to-yiddish + fmt |
  |---|---|---|
  | cli | 7 files cmp-identical to the originals, 0 ambiguous, 0 warnings | equals the 7 committed `.gikh` |
  | swiftui | 8 files identical | equals the 8 |
  | charts | 8 files identical | equals the 8 |
  | swiftdata | 10 files identical | equals the 10 |
  | viewer | 9 + 1 (Harness) identical | equals the 10 |

  The three project dictionaries, the viewer's samples, `screens.tsv`, `SCREENS.md` and
  `make-samples.py` differ from before only by mapped words; `Keywords.txt` is the old set with
  each word in its ligature form and היתר for היטער.

## `gikh fmt` (D-0152 item 3)

Inputs of my own through `gikh fmt -`; each output was formatted a second time and came back
unchanged (idempotent in all 33 cases).

| Input | Result |
|---|---|
| `אויב א {}`; the six old canonical keywords on one line | rewritten to the ligature forms |
| `#אויב`, `#אַנדערשאויב`, `#ענדאויב`, `#שליסל־וועג(א)` | rewritten |
| `` `אויב` ``, `` `וואַרטן` `` in backticks | rewritten inside the backticks |
| the words inside `"…"`, `"""…"""`, `// …`, `/* … */` | unchanged |
| names that only contain the letters: `אויבזאַך`, `זאַךאויב`, `אוואויב`, `אווו` | unchanged |
| `ייִדיש`, `רויִק` | unchanged |
| `וווּ` | `װוּ` (the lexicon word of `where`) |
| acronym `וווי״ד` | unchanged |
| precomposed `װ` + U+FB1F …, `וו` + U+FB2E `רטן` | decomposed, then rewritten |
| `#אנדערשאויב` (unpointed) | unchanged, with the keyword-variant warning (rule of task 0085) |
| `היטער א אַנדערש {}` | unchanged, no warning: היטער is now an ordinary name (D-0145: not a variant) |
| `מײַן־אויב` | `מײַן־אױב`: a word of a compound name is rewritten like any recorded variant (as before the pass for other variants) |
| mixed forms (finding 2) | unchanged, unreported |

## Tests

- `swift build`: complete. `swift test`: "1126 tests in 162 suites failed … with 76 issues"; 21
  failing test functions, all 76 issues in `T0157_1…4` and `T0158_1…3`; nothing else is red.
- Mutations in a scratch copy:

  | Mutation | Result |
  |---|---|
  | `isTwoLetterSpelling` always false (the behaviour before) | T0186: 4 of 6 fail (if, every keyword: 48 issues, backticks, verify) |
  | every keyword variant rewritten | T0186: the two "still left and listed" tests fail; W05.10 (b) fails |
  | the exemption ignores points | the same |
  | a candidate alternative back to two letters | T0187 `noSpellingWritesADigraphAsTwoLetters` fails |
  | a suggested word back to two letters | all four lexicon tests fail (the lexicon no longer loads: the word equals its own variant) |
  | `הטטפּור״ל` without its point | `noSpellingHasAnUnpointedPe` fails |
  | a suggested word with בּ | `noSpellingOutsideCanonical…` fails |
  | `variants: [אויב]` removed from canonical | `everyOfficialSpellingWithALigatureRecordsItsTwoLetterSpelling` fails |
  | canonical `guard` back to היטער | **nothing fails** (finding 6) |

  The new tests pin what they claim. What they do not claim and do not pin: mixed forms (finding
  2), `guard` (finding 6).

## The other locked files (question 7)

Leaving the 193 files is sound; I found none that now tests something that no longer exists.

- The Swift suites of W03 to W09 and of tasks 0104, 0120, 0134, 0138–0140 build their own keyword
  and spelling tables or read fixture lexicons with placeholder words (their support files say they
  never call `KeywordTable.compiled`; `grep` finds `.compiled` tables only in `T0121_5`, `T0121_6`
  and the new tests). Their words are data of the fixture, not of the real lexicon.
- The checks that run the real tool on those fixtures were written not to depend on the real
  spellings: W05.2 replaces every Hebrew letter by א on both sides; W05.9, W05.10, W06.7 read the
  words and variants from the compiled tables. They pass (W05.10 run by me; W05.9, W06.7 per the
  lane's result file).
- `Tests/Fixtures/W08/apps` holds pinned copies of the old lexicon; its goldens test `gikh scan`
  against those copies and stay self-consistent.
- `W08R_3_AddKeywordWords` runs the real tool with אויב as "the word of `if`": it is still refused,
  now as a recorded variant rather than as the official word. The claim tested (a keyword's word in
  any of its spellings) holds; the fixture's comment "as the real lexicon has them" is out of date.
- The red-by-design fixtures of T0157 hold placeholder words from their own fixture lexicon; the
  suites that read the real library (`T0157_4`, `T0158_3`) hold no mapped spelling.
- What is lost is only tidiness: the placeholder fixtures of task 0085 show a two-letter official
  word with a ligature variant, the reverse of the real rule (finding 8).

## What I ran and what I only read

Ran: `swift build`, `swift test`; `respell.py apply` on a clean pre-pass export and the byte
comparison; `testlock.py verify`; `gikh lexicon --check`, `--keyword-table`, `--spelling-table`;
`gikh bridge --generate --check`, `--lexicon-check`, `--verify-dictionary`; `gikh verify Examples`;
the round trip of the five apps (private copy of check-3, as described); checks W04.11, W05.10,
W06.6, W08.3, W08.4; `gikh to-hybrid` on the T0156 fixture; 33 inputs through `gikh fmt -`; the
mutations above; scripts of my own over the three tiers, the manifest, the keyword table and all
tracked files.

Only read: the reports, the rulings, the diffs of the documents and of `Sources/GikhCore/`, the
other checks' result lines in `evidence/W09/0186-checks-*.txt`.

Not done: the other W00–W08 checks, the W09 checks apart from the round trip, every GUI check;
the read of about 2,100 spellings against the YIVO standard for a missing וּ or יִ (the report says
it was not done either; task 0187's first criterion is open).

## VERDICT: APPROVE WITH CHANGES

The lock may be updated with the 32 changed and 3 new files exactly as committed; none of them has
to change. Before the lock is updated:

1. Correct section 3 of `evidence/W09/0186-spelling-report.md`: 193 other locked files still hold
   old spellings (31 in `Tests/Fixtures/W08`, 124 other fixtures and one script, 38 test files),
   not "about 60".
2. Record in `DECISIONS.md`: acronyms are not joined; the greedy rule was applied to the 59
   spellings with three or more of ו and י in a row. Give the user that list (task 0186, first
   criterion; D-0141 reading 1).
3. `gikh-design_5.md` rule 1: restore "recorded in the canonical lexicon", or have the user's word
   for "the lexicon".
4. The orchestrator accepts or removes the derived canonical variant אנדערשאױב of `elseif`
   (finding 5).

To be opened as tasks, not blocking the lock: mixed two-letter and ligature spellings (finding 2);
a test that pins `guard` = היתר (finding 6); the sample name `״ווערטיקאַלע־קופּע` (finding 7).
