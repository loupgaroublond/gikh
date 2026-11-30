# Task 0091: implementation of the W06 small points (D-0070 items 1–4)

**Implementer:** impl-0091 (claude-opus-5-5). Workspace `.worktrees/t0091-impl`. I did not read or
apply `evidence/W06/0091-prototype.diff` or the tests author's scratch.

## 1. Files changed

- `Sources/gikh/TranspileCommands.swift`: item 1 (unusable `--index-store`).
- `Sources/GikhCore/YAMLFile.swift`: item 2 (`YAMLTopLevel.read(…, emptyListAllowed:)`, `isNull`).
- `Sources/GikhCore/ProjectDictionaryLoader.swift`: item 2 (the project dictionary passes `emptyListAllowed: true`).
- `Sources/GikhCore/AToBConverter.swift`: item 3 (`isAvailabilityPlatform`, early return in `name`).
- `Sources/GikhCore/BToAConverter.swift`: item 4 (`InputPositions`, applied to every converter warning).
- `docs/a-to-b.md`: §4.5 (replaces the `@available` sentence), §5.3 (empty `names:`), §6.4
  (unusable store), §7 (input positions for B→A), §8.3 (pointer to §6.4), §11 item 4 (updated).
- `evidence/W06/0091-implementation-report.md` (this file).

No locked file, test, fixture or check was changed. Nothing in `lexicon/`.

## 2. What the code does

1. **Item 1.** `toEnglishCommand`: when `CompilerIndex.load` throws, it prints one line, then
   carries on with `index = nil`. It prints the line after the setup and before any file is converted.
   - `gikh: to-english: warning: cannot load libIndexStore (<detail>); going on without the index`
   - `gikh: to-english: warning: cannot read the index store <path> (<message>); going on without the index`

   The store is loaded once per run, so the warning appears once per run. The exit status depends
   only on the files.
2. **Item 2.** `YAMLTopLevel.read` takes a new `emptyListAllowed` argument, `false` by default.
   When it is `true` and the list key's value is a *plain* scalar that YAML reads as null, the
   result is no entries. The plain null scalars are: nothing (an empty value, or only a comment
   after the colon), `~`, `null`, `Null`, `NULL`.
   - Only `ProjectDictionaryLoader` passes `true`.
   - A quoted `""`, any other scalar, and a mapping are still `wrongType … list`.
   - The lexicon tiers, fallbacks and `LexiconEditing` are unchanged, so they keep refusing an
     empty `entries:`.
3. **Item 3.** `AToBConverter.Converter.name` returns early, before any warning, dictionary or
   word conversion, for an identifier token whose `keyPathInParent` is either of these:
   - `\PlatformVersionSyntax.platform`. This covers `@available`, `#available`, `#unavailable`,
     `@backDeployed(before:)`, and also `@_originallyDefinedIn`, whose `platforms` is a
     `PlatformVersionItemListSyntax`.
   - `\AvailabilityArgumentSyntax.argument`. These are bare tokens such as `macOS` in
     `@available(macOS, introduced: 27)` and `iOSApplicationExtension`.

   The token is copied as written. Identifiers in other positions are converted as before.
   Nothing changed in B→A or B→C: a Latin-script name in Mode B already comes back unchanged
   with no warning, as the round-trip test shows.
4. **Item 4.** `BToAConverter.InputPositions` lexes the input and B→A's formatted text with fmt's
   own lexer, `ModeBFormatter.lexer`, which has the empty keyword table.
   - It drops `marker` and `whitespace` tokens and pairs the rest one to one.
   - It requires equal counts and equal kinds. If they differ, or the two texts are equal, it maps nothing.
   - A converter warning's position, at or inside a paired formatted token, becomes the same
     scalar distance from its partner's start. `line`, `column`, `offset` and `utf8Offset` are
     all taken from the input token's `range.start`, advanced scalar by scalar.
   - `indexNotUsable` stays 1:1. `keywordVariants` were already input positions and are untouched.

## 3. Choices beyond D-0070 (for the orchestrator)

1. **The wording of the F5 line:** `… cannot read the index store <path> (<message>); going on
   without the index` and `… cannot load libIndexStore (<detail>); going on without the index`.
   The check pins only the prefix and `nostore`/`libIndexStore`.
2. **Which values count as an empty `names:`.** The plain null scalars count: empty, `~`,
   `null`, `Null`, `NULL`. A quoted `""` does not count and stays an error. This follows the tests
   report's §4 advice ("only the empty plain scalar or null"). I wrote it into docs §5.3.
3. **The scope of item 3 by syntax position.** The two key paths above include
   `@_originallyDefinedIn` platforms and any `AvailabilityArgumentListSyntax` (`@_specialize`'s
   `availability:` too). The doc names `@_originallyDefinedIn`; the fixture does not test it.
4. **Mapping item 4 by pairing tokens** rather than by aligning scalars, because fmt never
   changes the token structure. When the pairing fails (it should not), positions stay in fmt
   form rather than failing the conversion. The same happens for a position that is not at or
   inside a paired token, which no current warning has.

## 4. Verification (all with NO_COLOR=1; logs in /Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0091/)

```
$ swift build --build-tests -Xswiftc -warnings-as-errors
Building for debugging...
Build complete! (132.26 sec)

$ NO_COLOR=1 swift test --skip-build          (exit 0)
✔ Test run with 675 tests in 88 suites passed after 17.599 seconds.

$ NO_COLOR=1 GIKH_ROOT=$PWD bash scripts/checks/W06.9.sh     (exit 0)
8 W06_11_ tests ran and passed
control: exit 0, 8 warning lines
F5a (--index-store of a path that does not exist): exit 0, the same files, one warning: gikh: to-english: warning: cannot read the index store /private/var/folders/…/nostore (index store path does not exist: /private/var/folders/…/nostore); going on without the index
F5b (no libIndexStore.dylib): exit 0, the same files, one warning: gikh: to-english: warning: cannot load libIndexStore (xcrun --find swift gave no toolchain with lib/libIndexStore.dylib); going on without the index
N4: the empty project dictionary loads; to-yiddish appended the store's entries to it
W06.9: all steps passed

$ python3 -I scripts/testlock.py verify
lock: 668 locked file(s) verified
```

W06 checks (`NO_COLOR=1 scripts/check.sh --only W06`): see §4.1.

### 4.1 W06 checks

```
$ NO_COLOR=1 scripts/check.sh --only W06        (exit 0)
# check.sh 2026-11-30T06:25:18Z commit 1a66d628db53161ab1f99c7e240d8785901155db tree DIRTY
PASS LOCK, PASS LOCK-PINNED
PASS W06.1 … PASS W06.8 (each as at head)
PASS W06.9 to-english with an unusable --index-store warns once and goes on without the index, an empty project dictionary loads and can be appended to, and the W06_11_ small points pass
PASS LOCK-AFTER Tests/ and scripts/ still match after every check ran
# 12 passed, 0 failed
```

No spurious build or test failure occurred. The disk had 18 GB free before the build.

## 5. Doubts

- **Mode C was never compiled.** The availability fix is tested through Mode C *text* only
  (`BToC.transpile` keeps `#available(macOS 27, …)`). No real compile of a Mode C file with
  availability ran here. The attribute name itself (`@available` → `@פאראן` when the lexicon has
  `available`) is outside this task; see the tests report §7 observation 1, which still stands.
- **Hand-written Yiddish platform names are undecided.** A Mode B file that writes one
  (`#פאראן(מעק־אס 27, *)`) is still converted word by word by B→A, as before.
- **Position mapping for a warning on a name that fmt itself respells.** The position is the
  token start, so it is exact. A position inside such a token would be clamped by scalar
  distance; no warning has one today.
- **An empty-but-existing store with a working library** loads an empty index, as before, with
  `indexNotUsable` per file. That is not "unusable" under item 1.

VERDICT: DONE
