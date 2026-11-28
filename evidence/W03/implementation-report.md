# W03 implementation report (impl-w03)

## Result

All locked W03 tests pass. `swift test -Xswiftc -warnings-as-errors` gives "Test run with 193 tests in 16 suites passed" (`evidence/W03/swift-test.log`). `swift build --build-tests -Xswiftc -warnings-as-errors` reports no warnings.

**W03.7 fails, and the cause is in `lexicon/`, not in the code.** `lexicon/suggested.yaml:392` (אומשיקנדיק, `english: nonsending`) has `keyword: true`. `nonsending` is not one of the 114 spellings in `SwiftKeywords.all`, so `generate` throws `notASwiftKeyword`, as ML §7.2 step 1 requires. That entry is the only error in the real lexicon (checked by removing the flag in a scratch copy and generating again).

## Checks (run one at a time, summary in `evidence/W03/checks-direct.log`)

| Check | Result | Key line |
|---|---|---|
| W03.0 | pass | 12 W03_0_ tests ran and passed |
| W03.1 | pass | 25 W03_1_ tests ran and passed |
| W03.2 | pass | 13 W03_2_ tests ran and passed |
| W03.3 | pass | 12 W03_3_ tests ran and passed |
| W03.4 | pass | 7 W03_4_ tests ran and passed |
| W03.5 | pass | 4 W03_5_ tests ran and passed |
| W03.6 | pass | 8 W03_6_ tests ran and passed |
| W03.7 | **FAIL** | `lexicon/suggested.yaml:392: error: keyword: true on an entry whose english is not a Swift keyword … nonsending` / "gikh lexicon --keyword-table lexicon failed" |
| W02.0–W02.8 | pass | 25 / 13 / 7 / 5 / 12 / 6 / 14 / 14 / 15 tests ran and passed |
| W02.9 | pass | lexicon/ loads cleanly |
| W00.1 | pass | Build complete! |
| W00.7 | pass | 193 tests ran and passed, as expected |
| W01.1, W01.2, W01.3, W01.3b | pass | (names builds, imports, runs) |
| W01.4 | pass | plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged |
| W01.5 | pass | gikh compile produced an executable … nothing left beside the source |
| W01.7 | pass | both builds failed and named the .gikh file and line of the deliberate error |
| W01.6 | pass | xcode-hello built with warnings as errors, stayed running 10s, screenshot taken (the screen was unlocked, so the whole check ran) |
| W01.8 | pass | xcode-yiddish built as ״העלא־אפ.app, stayed running 10s, screenshot taken |

The full `scripts/check.sh` was not run, as you asked.

## Files changed

- `Package.swift`: adds swift-syntax `exact: "604.0.0"`. GikhCore uses the products SwiftSyntax, SwiftParser and SwiftParserDiagnostics. None of them appears in a public signature.
- `Package.resolved`, `Spikes/plugin-hello/Package.resolved`, `Spikes/plugin-error/Package.resolved`: regenerated, adding the swift-syntax 604.0.0 pin (revision 050f1a346fbbac0ca2cfb15a95274f7bd1cf0ccf).
- `Sources/GikhCore/KeywordTable.swift`: the bodies. Lookups go through `[Unicode.Scalar]` keys, never through `String` hashing. `compiled` is a cached table built from `compiledRows`. There is also an internal helper, `row(forYiddishScalars:)`.
- New internal files:
  - `KeywordTableGenerator.swift`: ML §7.2.
  - `ModeBCharacters.swift`: the §3.2 character classes and the §2 positions.
  - `ModeBLexerCore.swift`: the §4 state machine, shared by `lex` and `SlashFlip.toModeC`.
  - `SlashFlipToModeB.swift`: a Mode C reader for `toModeB`.
  - `ModeBRoles.swift`: the swift-syntax parse, diagnostics and the §8.5 role rules.
- `Sources/GikhCore/Generated/CompiledKeywordTable.swift`: 107 lines, pure ASCII (checked), 100 rows.
- `ModeBLexer.swift`, `ModeBParser.swift`: the bodies call the internals. The public API is unchanged.
- `Sources/gikh/LexiconCommand.swift`, `main.swift`: add `gikh lexicon --keyword-table <dir>`.
  - It writes `swiftSource()` to stdout byte for byte and exits 0.
  - Every issue goes to stderr, plus a one-line summary.
  - It exits 1 with nothing on stdout on a load error, a `KeywordTableError`, or a word from `LexiconCheck.missingWords(table.dictionaryEntries)` (the extra test ML §7.3 proposes for W03.7).
  - `--check`, `transpile-for-build`, `compile` and `--version` are unchanged.
- `scripts/test-counts/W03` = `81`. The full run is 193 tests and the files sum to 1 + 111 + 81 = 193; W00.7 passes.
- Evidence: `evidence/W03/swift-test.log`, `evidence/W03/checks-direct.log`.

Nothing under `Tests/`, `lexicon/`, `docs/`, `DECISIONS.md`, `PROGRESS.md` or `tasks/` was touched, and no existing file under `scripts/` was changed.

## The compiled table and the real lexicon

- **The checked-in file is not what `lexicon/` generates today**, because `lexicon/` cannot generate a table (see above). It is what generation produces from a scratch copy of `lexicon/` with only the `keyword: true` line of the `nonsending` entry removed (stdout compared with `cmp`).
- `nonsending` is in none of the 114 spellings, so its row set does not change however the entry is fixed (keeping or removing the entry, or removing the flag). W03.7 should pass as soon as the entry stops carrying `keyword: true`.
- If you would rather keep an empty table checked in until then, regenerate after the fix. Either way, W03.7 fails until the lexicon changes.

**For the translation agent or the user:**
- **The error:** `suggested.yaml:392 אומשיקנדיק = nonsending, keyword: true`. Two ways out:
  - drop the flag;
  - or add `nonsending` to `SwiftKeywords.all`. It *is* a Swift 6.2 contextual keyword (`nonisolated(nonsending)`) that the design's list omits. This is a design gap, and it needs a lock change, because `theListOfSwiftKeywordsIsPinned` pins 114.

**The table once that is fixed:**
- **Size:** 100 rows of 114 spellings, 32 canonical and 68 suggested.
- **Collisions:** no `duplicateYiddish`, no `sharedYiddish`.
- **14 `noRow` issues**, with the English words that have no Yiddish word:

| Keyword | Missing words |
|---|---|
| `#available` | available |
| `#colorLiteral` | color, Literal |
| `#elseif` | elseif |
| `#endif` | endif |
| `#fileLiteral` | file, Literal |
| `#imageLiteral` | image, Literal |
| `#keyPath` | key, Path |
| `#selector` | selector |
| `#sourceLocation` | source, Location |
| `#unavailable` | unavailable |
| `didSet` | did |
| `willSet` | will |
| `higherThan` | higher, Than |
| `lowerThan` | lower, Than |

  The words to add: available, color, literal, elseif, endif, file, image, key, path, selector, source, location, unavailable, did, will, higher, than, lower.

## Dependencies, fixtures and timings

- **Root package:** `swift package clean`, then `swift build -Xswiftc -warnings-as-errors` takes **20.2 s wall** (76 s user). The SwiftPM log says "Build complete! (17.52 sec)".
- **Spikes/plugin-hello:** `rm -rf .build`, then `swift build --package-path Spikes/plugin-hello` takes **20.8 s wall**. W01.4, which also builds from clean, took 25 s.
- **Spikes/xcode-hello:** `rm -rf .build`, then `build.sh` takes **31.7 s wall**, ending in BUILD SUCCEEDED. W01.6 and W01.8 took 44 s and 48 s, W01.7 took 52 s (two builds).
- **No new tracked or untracked files** appear after any fixture build.
  - The Xcode fixtures need nothing: the resolved file xcodebuild writes goes inside the generated `*.xcodeproj`, which is gitignored.
  - swift-syntax builds without warnings under the fixtures' project-level warnings-as-errors.
  - `Spikes/names` and `compile-hello` do not depend on the root package.
- **Test run time:** the whole `swift test` run takes about 0.5 s.

## Locked tests I consider wrong, or that pinned an ambiguous reading

- None of the locked tests is wrong.
- None pinned an ambiguity, so I made no edits to `docs/mode-b-lexer.md`.

Readings I chose where the doc is open and no test decides:
1. **Closing delimiters (§4.3, §4.4: "exactly n `#`").** I read it literally: the quote(s) or `/` followed by n `#` and no further `#`. So `#"a"##` does not close and is `unterminatedString`. Swift's own lexer would close at `"#` and then report the extra `#`. Either way it is an error.
2. **Operator characters and invisible characters.** Default-ignorable scalars are not operator characters, even though §3.2 lists U+FE00–FE0F and U+E0100–E01EF as operator continuations: rule 2 ("checked before word scanning") makes them `forbiddenCharacter` in code.
3. **A marker after the first quote** (`"⟨RLM⟩""`): that marker is string text. It is not a marker inside a `"""` opening, because the marker check covers the `#`s and the first quote (§4.1's list).
4. **A marker between `#`s, or between `#` and a quote, `/` or word** is `markerInsideToken`, as are `.⟨RLM⟩.` and `1.⟨RLM⟩5`, following "a marker is an error exactly when deleting it would join…".
5. **An escape before a line end in a single-line string** does not take the line end, so the string reports `unterminatedString` there. `\` followed by `\r\n` in a multi-line string takes both scalars as text.
6. **`SlashFlip`:**
   - `toModeC` uses the lexer's state machine with markers and every other scalar copied unchecked, and it does track backticks: an unterminated backtick throws.
   - `toModeB` tracks backticks too, for symmetry.
   - Neither ever throws `forbiddenCharacter`, `unexpectedCharacter` or `markerInsideToken`.
7. **Diagnostics** with equal Mode B positions keep swift-syntax's order (a stable sort by source offset).

## The two provisional rules (no locked tests; implemented as documented)

- **R1 (bare regex literals).**
  - In the lexer and `toModeC`, every code `/` that is not `//` or `/*` is a `keyPathSlash` (output `\`).
  - Only `#`ⁿ`/…/#`ⁿ (n ≥ 1) is a regex; it is copied verbatim.
  - `toModeB` treats every Mode C code `/` that is not a comment delimiter or part of a `#`ⁿ`/` opening as an operator character (→ `\`).
  - Example: `f(/.a,/.b)` → `f(\.a,\.b)`.
- **S0 (literal `/(` in string text).**
  - In a Mode B string body, `\` + the literal's `#`s + `(` throws `backslashInterpolation` at the `\`, in both `lex` and `toModeC`.
  - `toModeB` throws `unrepresentableSlashParen` at the `/` for Mode C `/` + n `#` + `(`.
  - `\u{2F}(` passes through unchanged.
  - The five rows the tests skipped give exactly the plan's errors and positions (checked with a scratch probe, not locked): `"ב \(ג)"` → backslashInterpolation 1:4 (lex and toModeC); `#"ב \#(ג)"#` → 1:5; `toModeB("א/(ב)")` → unrepresentableSlashParen 1:3; `toModeB(#"א/#(ב)"#)` → 1:4.

## Notes for W04/W05

- **swift-syntax behaviour (verified with a scratch probe):**
  - An identifier always starts exactly where one `word` token's output starts, so mapping names back is a dictionary lookup on the output offset.
  - The `os` and `macOS` in `#if os(macOS)` come out as `compilationCondition`.
  - The `available` in `@available` is `attribute`, and its platform names are `other`.
  - A Latin `#selector` or `#warning` is `#` punctuation plus a `macro` name: the lexer converts only `#` + word that is a table key.
  - `@Foo.Bar` gives `Foo` as `type` and `Bar` as `attribute`.
  - Statement labels are `other`.
  - `let for = 1` gives one diagnostic, "keyword 'for' cannot be used as an identifier here", at פאר.
- **API awkwardness:**
  - `NameUse` and `KeywordUse` carry no token index. W04 must match them to `lexed.tokens` by `range` (unique per token).
  - `TextRange` clashes with Foundation's `TextRange` in any file that imports both, so you need `import struct GikhCore.TextRange`. Renaming it would be cheap now and expensive later.
  - `KeywordTable` is not Equatable.
- **The compiled table is built lazily** (a `static let`), so a broken generated file would trap on first use, not at build time. W03.7 prevents that.
- **`nonsending` is a Swift 6.2 keyword missing from the 114** (above). W04 will meet it in `nonisolated(nonsending)`.
- **Performance:** the whole W03 suite (27 fixtures lexed and parsed several times over) runs in about 0.4 s.
- **Other files in the tree:** `evidence/W01/` showed new files from another agent while I worked; they had been committed by the time I finished. I did not touch them.
