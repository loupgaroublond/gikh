# Task 0041: implementation report

## What changed

- `Sources/GikhCore/ModeBLexerCore.swift`, `wordEnd(from:)`: the loop that extends a word now
  accepts `$` as well as word scalars (`{ C.isWordScalar($0) || $0 == "$" }`). Before this change a
  word stopped at `$`, so `א$ב` lexed as word `א`, punctuation `$`, and then the `$ב` word, and
  `זיך$ב` had its leading `זיך` converted to `self`. Now the whole run is one `word` token. Its
  text is not a keyword table key, so it is never converted. This matches Swift's lexer, which
  treats `$` as an identifier character after the first one.
- Where a word starts (rule 13) is unchanged: a word starts at a word-start scalar, or at `$`
  followed by a word scalar. `$0` and `$צאל` lex as before, and so do `$א$ב` and `$צאל$` (the
  `$` inside or at the end is now part of the word).
- `ModeBParser.swift` did not need changing. The parse text keeps the identifier whole, and
  swift-syntax reads `a$b` as one identifier.
- `docs/mode-b-lexer.md`: §3.2 (character classes) gets a bullet saying that `$` continues a word
  and starts one only before a word scalar. The rule 13 row of the §4.2 table now says "maximal run
  of word scalars and `$`".

## Evidence (all run in the foreground with `NO_COLOR=1`)

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!` with no warnings.
- `swift test`, last lines:

```
✔ Test sweepOfAllUnicodeScalars() passed after 0.732 seconds.
✔ Suite W02_2_FormatCharacters passed after 0.735 seconds.
✔ Test run with 205 tests in 17 suites passed after 0.735 seconds.
```

- `bash scripts/checks/W04.0.sh`: prints `12 W04_0_ tests ran and passed` and exits 0.

## Choices the docs did not settle

- **`#` + word.** The `#` keyword path uses the same `wordEnd`, so `#אויב$x` is now one
  candidate word, `#אויב$x`. That is not a keyword key, so it lexes as punctuation `#` followed by
  the word `אויב$x`, and no keyword is converted. Swift also lexes the identifier after `#`
  including any `$`, so this agrees with Swift. No locked test covers it.
- **A marker between a word and its `$`** (such as `א<LRM>$ב`) now goes down the same path as a
  marker between two word scalars: `follows` reports `markerInsideToken`. Before, the marker sat
  between two separate tokens and was removed silently. This follows the doc's rule that a marker
  is an error if deleting it would join two tokens. No locked test covers it.

## Tests I think are wrong

None.

VERDICT: FIXED — 205 tests pass
