# Spelling pass, part 1 (tasks 0186, 0187): handover

**Superseded by `evidence/W09/0186-spelling-report.md`** (the second lane finished the brief).

Written by the implementation lane when its context ran out. The pass is **not finished**. No locked
file has been changed yet (`python3 -I scripts/testlock.py verify`: 1226 files verified).

## Done (two commits in the `spell` workspace, on top of `attempt-003`)

1. **`tools/respell/`**: `spelling.py` (the rules: וו→װ, וי→ױ, יי→ײ, ייַ→ײַ, greedy from the left; a
   pointed letter is never the first half of a pair, so ייִ, ויִ and וּ keep their letter), `tiers.py`
   (a line reader of the tier files), `respell.py` (`lexicon`, `apply PATH...`, `audit`) and
   `word-map.tsv` (the 243 old → new spellings it applied; `apply` replaces whole words from it).
2. **Lexicon.** 242 words respelled across the tiers. `respell.py audit` now finds: no two-letter
   digraph in canonical or suggested; one in candidates (`וווי״ד`, an acronym: acronyms are not
   joined, each letter stands for itself); no unpointed פ; no בּ דּ גּ תֿ כֿ. The two known bare פ are
   fixed: `הטטפור״ל` → `הטטפּור״ל`, `סופאויב` → `סופֿאױב`. A bare א before a consonant remains only in
   Hebrew-origin words (אמת, יציאה, אפֿשרדיק, בנימצא, תּוצאה, אמתדיק).
3. **Canonical edits, exactly the permitted ones:** the six respellings, `guard` היטער → היתר, and
   the 18 C3 entries moved from suggested (respelled: אַנדערשאױב, ענדאױב, װעג, װי; the sentence
   "Suggested, for the user to review." dropped from their notes). **One thing beyond the list, for
   the reviewer to accept or reject:** each of the six respelled entries got `variants: [<old
   spelling>]`, because D-0141 says the two-letter spelling becomes the variant `fmt` rewrites, and
   a variant must be recorded in the entry. No other canonical word is touched by rules 1 and 2.
4. **Variants.** Every respelled suggested entry records its old spelling; every suggested entry
   with a ligature records the all-two-letter spelling; existing variants also get their ligature
   form. Nothing was refused as a conflict.
5. **Generated files:** `CompiledKeywordTable.swift`, `CompiledSpellingTable.swift`,
   `CompiledLexiconText.swift`; `gikh bridge --generate` (871 wrapped, 25 unwrapped, as before;
   `--generate --check`: 15 files identical; `--lexicon-check`: 0 missing). The module
   `״אָביעקטיוו־צע` is now `״אָביעקטיװ־צע` (directory, file, `Package.swift`).
6. **Example apps.** The `.gikh` files of all five are `gikh to-yiddish` + `gikh fmt` of the Mode A
   originals (read from the main checkout's `.mode-a/`, each file checked against
   `Examples/<app>/mode-a.sha256`). Strings and comments are therefore unchanged. The three project
   dictionaries are respelled. Viewer: `Samples/` respelled (one file renamed to
   `״הױפּט־בליק.gikh`, with `screens.tsv`, `SCREENS.md`, `tools/make-samples.py`), `Keywords.txt`
   regenerated. `gikh verify Examples`: 47 files, no problems.
7. **The tool.** Nothing in `Sources/` needed changing for the rule itself: `verify` reports a
   two-letter spelling of a lexicon word and `fmt` rewrites it, both from the variants (seen on the
   viewer samples before they were respelled). Precomposed forms were already decomposed by
   `Orthography.normalize`.

## Not done

- **`condition` → צושטאַנד (item 4) is backed out, on purpose.** צושטאַנד is already the suggested
  word of `state`. With the second sense in the lexicon, `to-english` had 8 ambiguous places in
  charts and 1 in swiftui; in charts the app's own type `Condition` became `״צושטאַנד`, the same name
  as SwiftUI's `State` (`@״צושטאַנד`). That is two symbols on one Yiddish name, which goes to the
  user (D8). The lexicon holds the one entry באַדינג as before.
- **Locked tests, fixtures, goldens, `scripts/`:** not touched. `swift test` now: 1115 tests, 122
  issues, 43 distinct failing test functions (`evidence/W09/0186-test-run-1-failed.txt`); before
  the pass 21 were red by design. Plan that was intended: run `respell.py apply` only on the
  fixtures and test files of the tests that fail (not on all of `Tests/`: many fixtures use a
  two-letter word on purpose as a variant, and `apply` prints "LOOK" for lines that hold both
  spellings); fixture lexicons that are copies of the real tier files are replaced by the new
  files; goldens that hold wrapper text come from the regenerated library. `Tests/Fixtures/W08/apps`
  holds pinned copies of the old lexicon and should stay self-contained. Do not re-lock.
- **A new test** that pins: no official spelling with a two-letter digraph (acronyms apart), no
  unpointed non-final פ, no בּ דּ גּ תֿ כֿ outside canonical (task 0187's third criterion).
- **Documents:** `gikh-design_5.md` (spelling rule 1, the keyword list's seven words, the summary
  table row "Points"), `docs/lexicon-format.md` §3.5 and the header comment of
  `lexicon/canonical.yaml` ("pointing only where needed"), the other `docs/*.md`, `README.md`,
  comments in `Sources/GikhCore/*.swift` that quote old spellings.
- **The canonical SHA-256** where it is recorded outside evidence (`scripts/checks/W08.2.sh` pins a
  fixture's hash, not the real file's; nothing else was found).
- **`scripts/check.sh`** was not run. `scripts/examples/check-3.sh` stops for cli, swiftdata and
  viewer on "mode-a.sha256 differs from evidence/W09/<app>/mode-a-sources.sha256"; neither file was
  changed by this pass, so this was so before it. `check-6.sh` passes for cli, swiftui, charts,
  swiftdata; not rerun for viewer after the samples were fixed (`gikh verify` passes).
- **The full read of about 2,100 spellings against the YIVO standard** for a missing וּ or יִ: only
  the mechanical tests above were run.
- **Task 0186's note on the cli's command names (H3)**: not in this lane's brief, not done.
- `evidence/W09/0186-spelling-report.md` is not written; this file stands in for it.

## Open points for the user or the orchestrator

- `gikh fmt` does not rewrite a two-letter spelling of a **keyword** (אויב, וואַרטן, פּריוואַט…): it
  leaves it and `verify` says "write it as … if the keyword is meant" (the rule of task 0085, pinned
  by locked tests). D-0141 says `fmt` rewrites the two-letter form. One of the two has to give.
- UI strings and comments of the example apps still hold two-letter digraphs, because they are the
  Mode A originals' text. Respelling them changes `mode-a.sha256`, the W08 goldens' `sources.sha256`
  and the expected texts of the GUI checks.
- `LEXICON-REVIEW.md`, `QUESTIONS.md`, `PROGRESS.md`, `tasks/`, `DECISIONS.md`, `Spikes/` and
  `evidence/` were left as they are (history, or the orchestrator's files).
