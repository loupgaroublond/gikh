# Task 0189: independent review (spelling pass, part 2)

Reviewer lane rev-0189, 2026-12-15, in the jj workspace `.worktrees/rev-0189`. Under review: the
two commits on top of `8562d619` (`5b9d4854` implementation, `a230999a` tests). I wrote none of
it and changed nothing but this file.

**Result:** the five rulings are carried out and the lock changes are right, but one new path
gives a silently different program (finding 1), so this is approve with changes.

## 1. Findings, most severe first

Every input below was run with the `gikh` built from this workspace, in a scratch directory
outside the repository, unless it says "read".

### F1 (high): a local name written like a compound entry becomes that entry, with no word said

Fixture lexicon (`--lexicon`): `over` איבער, `take` נעמען, `count` מנין, `print` דרוקן and the
compound `takeover` איבער־נעמען. English source, `proj/Sources/Main/main.swift`:

```swift
let takeover = 2
func show() {
    let overTake = 1
    print(takeover, overTake)
}
show()
```

| Step | Result |
|---|---|
| `swiftc` on the English file, run | prints `2 1` |
| `gikh to-yiddish … -o outb --project proj --module Main --lexicon lex` | exit 0; the only warnings are about the word `show`; no project dictionary is written |
| the Mode B file | both names are `איבער־נעמען` (`דרוקן(איבער־נעמען, איבער־נעמען)`) |
| `gikh verify outb` | `verified 1 files: no problems` |
| `gikh compile outb/main.gikh`, run | builds; prints `1 1` |
| the same `to-yiddish` a second time | still no line about the clash |
| `gikh to-english … --project proj --module Main --lexicon lex` | exit 0, `0 ambiguous places`; the file has `let takeover = 1` and `print(takeover, takeover)` |

So A→B gives another program and A→B→A is not exact, and no command says so. The report of
choice 8 looks only at entries of the project dictionary, and a local name gets none.

With global names (`let overTake = 1`, `let takeover = 2`) the first `to-yiddish --project` run
is also silent and exits 0: it adds the dictionary entry for `overTake` itself, after the report
was made. The warning appears from the second run on, and `to-english` then writes `overTake`
for both names.

Two neighbouring cases are already safe, which is why this one stands out:

- Without `--project`, `to-yiddish` warns `needs a project dictionary entry` and exits 1.
- A name that would be written like a compound *keyword* stays English with a warning. In the
  real lexicon `by` is דורך and `cases` is פֿאַלן, so `byCases` would be the new word of
  `fallthrough`; `to-yiddish` prints `"byCases" would be written "דורך־פֿאַלן", the word of the
  keyword "fallthrough"; the name stays English`, and the round trip is exact.

The ruling says such a name "is reported by the lexicon check". It is not, on the run that writes
it. `gikh lexicon --check` is also silent about a compound whose words are entries of their own
(the real lexicon's `by` + `cases` passes with "no conflicts"); the implementation report says so.

### F2 (medium, a choice to record): `fmt` can join two names that the build keeps apart

Choice 1 keeps final forms out of the build form. A file in build form with the names `נעצ` and
`נעץ` (`לאָז נעצ = 1`, `לאָז נעץ = 2`, `דרוקן(נעצ, נעץ)`):

- `gikh compile` builds it and the program prints `1 2`.
- `gikh verify` reports two `non-official spelling "נעצ"` problems.
- `gikh fmt` exits 0, prints nothing, and writes `נעץ` for both.

The same is already true of recorded spelling variants (D-0035 item 7), but A5 extends it from the
lexicon's variants to every word that ends in כ מ נ פ צ. No test pins the choice either way: the
mutant "the build form applies final forms" survived the whole suite (m28).

### F3 (low): the removal line is printed twice for the word after `#`

`#אוי<U+200B>ב DEBUG` / `#סוף`: `gikh fmt` prints
`t.gikh:1:5: warning: removed the invisible character U+200B from inside a name` twice. The file
is right. `docs/fmt-and-verify.md` says one line per character.

### F4 (low, to be known): deleting can join two tokens, or make a keyword

- `לאָז<U+200B>אבגד = 1` becomes the one name `לאָזאבגד = 1` (one warning, exit 0). By the rule
  "letters of the same word on both sides" this is inside a name, but U+200B is a space to the
  person who pasted it. Before this task it was an error.
- `פֿאַר א אי<U+200B>ן [1] { }` becomes the keyword `אין`. This is what the ruling asks.

### F5 (low): documents

- `docs/mode-b-lexer.md` and `docs/lexicon-format.md` name `open` among the contextual keywords
  that may still share a word. `open` is in the reserved set: a lexicon that shares its word is
  refused (run).
- The "cost" paragraph of `docs/a-to-b.md` §8 does not say that a name outside the project
  dictionary is not reported (F1).
- `gikh-design_5.md` adds "and for acronyms" to the non-final sentence. The user's words name
  convention and words from Hebrew; acronyms are the orchestrator's reading. The other four
  edits say what the rulings say.

### F6 (low): the stated `--lexicon <dir>` gap

Confirmed. With `grep` גרעפ marked `non-final: true` only in the directory given, `to-yiddish
--lexicon` writes `גרעף`; `to-english --lexicon` reads it back as `grep`, so the round trip is
exact and only the mark is not honoured in Mode B. Not a silently different program.

### Not found wrong

- **Final forms.** כ מ נ פ צ at the end of a word of two letters or more take the final letter:
  alone, before a maqaf, before `_` and a digit, after ״, `_`, `$`, in backticks, beside Latin
  letters, in an interpolation. Left alone: פּ פֿ כּ at the end, `מ`, `״מ`, `מ־נ`, the `מ` of
  `נעץ־מ`, `נעצמער`, and every such word in string text, a comment or a regex literal. `אינ` in
  `פֿאַר א אינ [1]` becomes the keyword. `fmt` twice is `fmt` once. `verify` gives the word's
  line and column.
- **The string escape.** A file of 13 strings (plain, raw with one and two `#`, multi-line plain
  and raw, nested interpolation three deep, `\\(`, `\\\(n)`, `//(n)`, `\u{2F}(`, a regex literal
  and comments beside them): A→B→A byte-exact, B→C→B byte-exact, `verify` clean, the English
  program and the program compiled from Mode B print the same 9 lines. The regex and the
  comments come through unchanged.
- **Invisible characters.** U+200B, RLI, PDI and U+FEFF in 28 places each. Deleted only inside
  a word token and between backticks. Kept in strings, comments and regex literals. Still an
  error at a name's edge, between tokens, in a number, in an operator, right after `#` or `$`,
  and beside a `.` (a marker between tokens is re-placed, as before). Every result is a fixed
  point of `fmt` and passes `verify`.
- **The build stays strict.** `transpile-for-build`, `compile` and `to-hybrid` refuse a file with
  U+200B inside a name (exit 1); `verify` exits 1; `to-english` says the removal and goes on.
- **B5.** Refused: a reserved keyword's word on another word in the same tier and across tiers,
  on a second keyword, and for `if` and `open`. A contextual keyword (`get`) may share
  (choice 6). The word as another entry's variant, and a variant of the keyword that is another
  entry's word, are refused by the older "spelling claimed by two entries" rule. A marked entry
  `אינ` beside the keyword `אין` is refused by the non-final clash rule.
- **The real lexicon is clean.** My own scan of `canonical.yaml` and `suggested.yaml` (1043
  entries, 95 keyword entries, contextual ones included): no keyword's word is another entry's
  word or variant; no entry is marked non-final; none ends in a bare non-final letter; one entry
  holds a maqaf, `fallthrough`, in the suggested tier.
- **The lexicon files.** `lexicon/canonical.yaml` is not in the diff. `suggested.yaml` changes
  the one `fallthrough` entry; `candidates.yaml` follows it.
- **Malformed entries** are refused: a maqaf at the start, at the end, doubled, in a variant,
  beside a digit, `_` or ״; the mark on a final or pointed last letter; `non-final: yes`; a
  compound whose first word ends non-final, marked or not.

## 2. The locked changes

`python3 -I scripts/testlock.py verify` prints 12 problems: the five changed files, the six new
ones, and the known line about commit `ab3683480`. Nothing else, so no other locked file was
touched. The six activated suites are `cmp`-identical to `Tests/Fixtures/T0189/held/*.swift.txt`.

| # | Locked test | Verdict | Why |
|---|---|---|---|
| 1 | `W05_2_Markers.aMarkerInsideANameIsRejected` → `aMarkerInsideANameIsRemoved` | accept | Says E1 exactly: result equals `fmt` of the clean text, `removed` is the one marker at 1:8. It keeps the old assertion for the build form (`SpellingTable.none` still throws `markerInsideToken`). Stronger than before. |
| 2 | `W05_2_Markers.aBackslashInterpolationIsRejected` → `aBackslashParenIsLiteralText` | accept | Says B2: `fmt` keeps the bytes, the parse text holds `/(`, one `stringText` token, no `interpolationOpen`. The old test protected only the refusal the ruling reverses. |
| 3 | `W06_2_RoundTrip.rewritesComeBackAsTheSameValuesWrittenDifferently` | accept | Now demands the original bytes for both strings; the regex line is unchanged. The test's name no longer fits the two strings; a nit. |
| 4 | `W06_1_Golden.expectedWarnings["rewrites"]` | accept | The two `\u{2F}` warnings go; the bare-regex warning stays. |
| 5 | `Tests/Fixtures/W06/corpus/rewrites.gikh.expected` | accept | Two replacements, markers untouched; the golden test passes on A→B of the unchanged `rewrites.swift`. |
| 6 | `W02_0_LexiconLoading`, case "yiddish with a maqaf" → "yiddish with a trailing maqaf" | accept | The same error type and offset for the maqaf that joins nothing. Leading, doubled and lone maqafs are pinned by `T0189_2.control_aMalformedCompoundIsRefused` (by exit status only). "A variant with a maqaf" is unchanged. |

Nothing the old tests protected is given up beyond what the rulings reverse. Mutants of each
(m11, m12, m13, m16–m18, m22) are killed. The handover's rule still needs its three parts: the
decision (D-0156 item 7 names these), the manifest update in a commit of its own, and this
sign-off.

## 3. Mutations

Each mutant: one edit in `Sources/`, then `swift test --filter 'T0189|W05_|W06_|W02_'` (345 tests),
then the file restored. `jj diff --stat Sources` is empty at the end. 21 killed, 9 survived.

| # | Ruling | Mutation | Result |
|---|---|---|---|
| m00 | control | `finalForm` never fires | killed (5 tests) |
| m01 | A5 | one-letter names get a final form | killed (9, locked W05 fixtures) |
| m02 | A5 | `fmt` no longer skips a marked word in its official form | **survived**: the text is the same; only a change with equal variant and official is listed |
| m03 | A5 | A→B ignores the mark | killed |
| m04 | A5 | the mark accepted on a word with no bare last letter | **survived** |
| m05 | A5 | no spelling row for a marked entry | killed |
| m06 | A5 | `nonFinalClashes` finds nothing | **survived** |
| m07 | A5 | a keyword typed non-final is reported, not rewritten (choice 3) | **survived**, the whole suite too |
| m08 | A5 | the mark excuses final letters inside the word | killed |
| m09 | A6 | only two-word compounds are joined | **survived** |
| m10 | A6 | shortest first | no result: my mutant crashed the run |
| m11 | A6 | doubled maqaf accepted | killed |
| m12 | A6 | trailing maqaf accepted | killed (the run crashes with index out of range) |
| m13 | A6 | maqaf accepted in a variant | killed (W02 "entry-level rules") |
| m14 | A6 | the compound-name report finds nothing | killed |
| m15 | A6 | reported also when the name is the entry | killed |
| m16 | B2 | the parse text keeps the backslash | killed (7) |
| m17 | B2 | raw strings not mirrored in the lexer | killed (3) |
| m18 | B2 | C→B leaves `/#(` in a raw string | killed (4) |
| m19 | B5 | the reserved set stops before `Any` | killed |
| m20 | B5 | `--check` prints the sharing but exits 0 | killed |
| m21 | B5 | only suggested-tier entries are refused | killed |
| m22 | E1 | the build form repairs too | killed (W05_2 and W05_6) |
| m23 | E1 | only the five markers are deleted | killed (3) |
| m24 | E1 | nothing deleted in a backticked name | **survived** |
| m25 | E1 | `gikh fmt` does not say what it removed | killed |
| m26 | E1 | the removal reported one place late | killed (3) |
| m27 | E1 | `format(_:spellings:keywords:)` repairs with `.none` | **survived**, the whole suite too; no command calls it so, and `compile` still refuses |
| m28 | A5 | the build form applies final forms (choice 1) | **survived**, the whole suite too |
| m29 | E1 | a character at a name's end is deleted too | **survived** |

Survivors worth a test before the suites are locked: m04, m06, m07, m09, m24, m28, m29, and one
for F1.

## 4. The nine choices

| # | Choice | Verdict |
|---|---|---|
| 1 | The build form applies no final forms and deletes nothing | Deleting nothing is the ruling's reading. No final forms follows D-0035 item 7, but see F2: `fmt` joins names the build keeps apart, and no test pins it. Record it as a decision. |
| 2 | Only the last letter of a word is corrected | Fine. `נעץמ` becomes `נעץם`; no text is lost. |
| 3 | A keyword typed non-final is rewritten to the keyword | Consistent with D-0152 item 3. A name typed `אינ` becomes the keyword `אין`, which then fails to compile, not silently. Unpinned (m07). |
| 4 | `non-final` not accepted in `candidates.yaml` | Fine; candidates take no part. |
| 5 | No maqaf in a variant | Fine; pinned by the unchanged W02 case. |
| 6 | B5 covers reserved keywords only, in `--check` only | Matches the ruling's word "reserved". `open`, `borrowing`, `consuming` and `nonisolated` count as reserved here; the documents say otherwise for `open` (F5). The acceptance line on backtick handling is met by keeping it. |
| 7 | E1 repairs names only | Matches "inside a name". Edges and gaps between tokens stay errors, so nothing is deleted there. See F3 and F4. |
| 8 | The compound-name report is a warning | This is where F1 comes from. A warning would do if it came on the run that writes the name and covered every name; today it does neither. |
| 9 | No variant for the old word of `fallthrough` | Fine. `דורכפֿאַלן` in a `.gikh` file is then an unknown name, not a keyword; no example uses it. |

## 5. Regressions

| Check | Result |
|---|---|
| `swift test` (once, before any mutation) | 1165 tests in 167 suites; 21 fail, all in the seven `T0157_*` and `T0158_*` suites |
| `gikh verify Examples` | `verified 47 files: no problems` |
| `gikh lexicon --check lexicon` | `1043 entries, 1100 candidates, no conflicts` |
| Each app's `.gikh` to English against the main checkout's `.mode-a/` | cli 7, swiftui 8, charts 8, swiftdata 10, viewer 9 + 1: all `cmp`-identical, exit 0, no warning |
| That English back to Yiddish, then `fmt` | all 43 `.gikh` files `cmp`-identical; no project dictionary changed or created |

## 6. What I ran and what I only read

- **Ran:** everything in the tables above, with inputs of my own.
- **Read only:** the diffs of `Sources/`, `docs/` and the design document; the two reports; the
  task file; D-0144, D-0146, D-0152, D-0156.
- **Not checked:** the user's words in `QUESTIONS.md` (I used the quotations in D-0144 and
  D-0146); that task 0031 is closed (A7); `scripts/check.sh`; any GUI.
- **One slip, corrected:** after the last mutation run the binary on disk was still the m28
  mutant, and my first run of the build-form probe, `verify Examples` and the app round trips
  used it. I rebuilt from the clean tree and ran all three again; the results above are from the
  clean binary.
- **One command refused** by the permission system: a scratch-directory clean-up
  (`rm -rf *` after a `cd`). I did not work around it and used new directories instead.

## 7. What must change before merge and lock

1. **F1.** A→B must not write, without a word, a name that reads back as a compound entry. Say
   it on the run that writes the name, for every name and not only dictionary entries, and
   decide what happens then (as for a keyword's word: the name stays English; or an error).
   Add a test with a local name and with the first `--project` run.
2. **F2.** Record choice 1 and its consequence in `DECISIONS.md`, and pin it with a test
   whichever way it is decided.
3. **F3.** One removal line per character for the word after `#`, with a test.
4. **F5.** Correct `open` in the two documents and add the limit to `docs/a-to-b.md` §8.
5. Before locking the six suites, add tests for the survivors m04, m06, m07, m09, m24, m29.

The six proposed lock changes are signed off as they stand.

VERDICT: APPROVE WITH CHANGES
