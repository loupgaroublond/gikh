# Review of the fix for task 0091 (commit 045b1bb9, D-0070 items 1–4)

**Reviewer:** reviewer-0091 (claude-opus-5-5), independent; read only in the main checkout. All
experiments ran in a scratch clone at 045b1bb9:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-0091/src`. The probe suite I wrote is kept outside
the tree at `…/reviewer-0091/ZZ_Review0091Probe.swift.keep`, with its output in `…/probe.out`. I did
not trust either report and did not read the prototype diff.

## 0. Summary

The code does what D-0070 items 1–4 say. Nothing was bent: no locked file changed, the lock verifies,
and the activated suite is byte-identical to the held copy. The full test run fails only where
expected. Of the four extra choices, (1) and (3) are sound. (2) leaves an inconsistency between the
loader and the writer (should-fix). (4) is silent by construction, but I could not build an input
that makes the pairing fail (should-fix: make the fallback loud). Item 1 holds only for a store that
`gis_store_create` refuses; other unreadable stores still get the old per-file warning (should-fix).

## 1. Was anything bent

| Check | Result |
|---|---|
| Files in 045b1bb9 | `Sources/GikhCore/{AToBConverter,BToAConverter,ProjectDictionaryLoader,YAMLFile}.swift`, `Sources/gikh/TranspileCommands.swift`, `docs/a-to-b.md`, the report. Nothing under `Tests/`, `scripts/`, `Spikes/` or `lexicon/`. |
| `python3 -I scripts/testlock.py verify` (scratch clone at 045b1bb9) | `lock: 702 locked file(s) verified` |
| Active vs held suite | `cmp Tests/GikhCoreTests/W06_11_SmallPoints.swift Tests/Fixtures/W06/small-points/held/W06_11_SmallPoints.swift.txt` gives identical. Both hash to `a74966a5…eaac`, which equals the `tests.lock` entries (lines 330, 545) and `evidence/W06/0091-tests-before-lock.sha256`. |
| Lock-related commits between the tests (88c0141) and the fix | Only other tasks' new files (0104, 0106) and their lock manifests. |
| `scripts/test-counts/W06-0091-small-points` | `8`; locked. |

## 2. Build and full test run (scratch, 045b1bb9)

```
$ swift build --build-tests -Xswiftc -warnings-as-errors        → Build complete! (164.39 sec), exit 0
$ NO_COLOR=1 swift test --skip-build
✘ Test run with 697 tests in 93 suites failed after 18.833 seconds with 51 issues.
✘ Suite W07_10_Autoclosure / W07_10_ConstantRange / W07_10_FormArguments
✘ Suite T0104_OverrideFallback / T0104_EnumCasePatternFallback
✔ Suite W06_11_SmallPoints passed
```

The failing tests, by file, are listed below. There are no others, and no crash.
- **T0104_EnumCasePatternFallback:** aCaseTheFileDeclaresIsTheProgramsOwn, everyRewrittenTokenHasAFallbackEntry, theFixtureGivesTheExpectedModeC, whileCaseAndLetOutsideThePayloadAreRewritten.
- **T0104_OverrideFallback:** anOverrideInAnExtensionUsesTheOnlyEnglishTheCandidatesShare, aSignatureTheFileDeclaresWithoutOverrideIsTheProgramsOwn, everyRewrittenTokenHasAFallbackEntry, membersInsideIfConfigAreRenamedButNestedTypesAndLocalsAreNot, theFixtureGivesTheExpectedModeC.
- **W07_10_ (exactly 5):** anAutoclosureIsNotATrailingClosure, theRunWritesExactlyTheSixWrappers, theSDKsAttributeAloneMakesAnOverloadUnsupported, theUnattributedRangeInitializerIsWrittenAsAForwardingWrapper, aForwardingCallThatDoesNotPassItsOwnParametersIsRefused.

These are the other tasks' tests that were locked ahead of their fixes, as the brief allows. No
failure from any other suite.

**Checks:**

```
$ NO_COLOR=1 scripts/check.sh --only W06        (scratch, tree clean, commit 045b1bb9)
PASS LOCK, PASS LOCK-PINNED, PASS W06.1 … W06.9, PASS LOCK-AFTER
# 12 passed, 0 failed
```

W06.9 on its own: 8 W06_11_ tests pass. F5a and F5b exit 0 with the same files and one warning
line. N4 passes.

## 3. Item by item

### Item 1: an unusable `--index-store`

The `catch` in `toEnglishCommand` now prints one `warning:` line and sets `index = nil`.
- The line comes before any file is converted. I checked this with a missing second input: the
  warning comes first, then `nonexist.gikh:1:1: error: …`.
- It is printed once per run, since the store is loaded once.

**F-1 (should-fix): "an unreadable store" is met only when `gis_store_create` fails.**
`CompilerIndex.load` throws `storeUnreadable` only from `gis_store_create` (`IndexStoreLibrary.swift:88`).
I tried three other unusable stores:
- a regular file;
- a directory with mode 000;
- a directory holding junk `v5/units/x`.

All three "load" as an empty index. Each file then gets the old per-file
`main.gikh:1:1: warning: the index has no up-to-date Mode C for this file; …` and the run exits 0.
To reproduce:

```
G=<bin>/gikh; mkdir noperm; chmod 000 noperm; touch afile
$G to-english p/src/main.gikh -o out --project p --module Store --lexicon Tests/Fixtures/W06/lexicon --index-store noperm
→ p/src/main.gikh:1:1: warning: the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only
  (no "cannot read the index store" line; the same for --index-store afile)
```

The run still goes on without the index, so nothing is converted wrongly. But the warning is per
file, not once, and its reason is wrong: it blames Mode C, not the store. docs/a-to-b.md §6.4 now
promises the one line for "an unreadable store". The fix should do one of two things:
- treat a store path that is not a readable directory as unusable (check before `gis_store_create`);
- or narrow the doc to "a path where no store can be opened".

This behaviour predates the fix, and the tests author's §4 flagged the empty-store case. The wording
of D-0070 makes it a gap rather than a deviation.

### Item 2: an empty `names:`

`YAMLTopLevel.read(…, emptyListAllowed: true)` is passed only by `ProjectDictionaryLoader`. My probe
results:

| Text after `names:` | Load | `appending(storeAdditions, to:)` |
|---|---|---|
| nothing, spaces, tab, ` # c`, no final newline | 0 entries | OK |
| `~`, `null`, `NULL`, `!!null` | 0 entries | **cannotAppend** |
| `[]` (as before the fix) | 0 entries | cannotAppend (documented) |
| `nUll`, `""`, `''`, `{}`, `x`, `!!null ''` | wrongType … list | cannotAppend |
| `names:\r\n` (CRLF) | 0 entries | **cannotAppend** |
| lexicon tier `entries:` empty | wrongType … list (unchanged) | — |

**F-2 (should-fix, choice 2):** accepting `~`/`null` goes beyond "an empty `names:`". That file is
something `to-english --project` reads but `to-yiddish --project` refuses with the message
`'names' must be the last top-level key and not 'names: []'`, which is misleading for `~`. The two
fixes:
- accept only the empty plain scalar, which is what D-0070 and the tests author's advice say;
- or make the writer and its message cover `~`/`null`.

The first is simpler. Also, the comment in `ProjectDictionaryWriter.swift` above
`guard !additions.isEmpty` ("which the loader does not accept as a list") is now false.

**Note N-1 (outside the task):** the writer's `namesIsTheOpenLastKey` splits on the Character
`"\n"`. A CRLF file's `"\r\n"` is one grapheme, so a CRLF dictionary can never be appended to. This
predates the fix.

### Item 3: platform names in availability

There is an early return in `name` for `\PlatformVersionSyntax.platform` and
`\AvailabilityArgumentSyntax.argument`. My own inputs, with the small-points lexicon (which has
every platform word):
- `@available(*, unavailable, renamed: "check")`
- `@available(macOS, obsoleted: 12)`
- `@available(swift, introduced: 5)`
- `@available(watchOS, unavailable, message: "no")`
- `@_originallyDefinedIn(module: "Old", macOS 27)`
- `@_specialize(exported: true, availability: macOS 27, *; where T == Int)`
- `@_spi_available(macOS 27, *)`
- a `func macOS() {}` called inside an `if #available(macOS 27, *)` body
- `"macOS 27 iOS"` in a string

Results:
- Every platform token stays Latin and draws no warning.
- `func macOS` and its call become `מעק־אס`.
- The string is untouched.
- A→B→A is byte-exact, with no B→A warning.
- B→C keeps every platform name.
- `#if canImport(macOS)` and `#if os(macOS) || targetEnvironment(macCatalyst)` keep their existing
  §4.2 behaviour (a compilation-condition warning). D-0070 does not touch it.

**Choice 3 (scope by syntax position):** this is sound. Both key paths occur only in availability
syntax, so the extension to `@_originallyDefinedIn`, `@_specialize(availability:)` and
`@_spi_available` follows D-0070's reason. It was untested, and I have now exercised it.

**N-2 (note, for task 0115):** the attribute name `@_spi_available` becomes `@_spi_פאראן` in Mode B
and stays so in Mode C, like `@available` becoming `@פאראן`. Mode C with these attributes would not
compile with a lexicon that has `available`. Task 0115 already covers `@available`; add
`@_spi_available` (and `#unavailable`'s own word) there. This is not in D-0070's scope.

### Item 4: B→A warning positions in the input

`InputPositions` lexes both texts with fmt's lexer, drops markers and whitespace, and requires equal
counts and kinds. A position maps to the same scalar distance in the partner token.

I ran 30 inputs through B→A with the compounds tables. For each warning I checked that its whole
`TextPosition` equals the `range.start` of a word token of the input. The inputs covered:
- tabs;
- CRLF;
- a respelled variant before the name (once, and several times on a line);
- presentation forms FB1D, FB1F, FB2A, FB2C and FB2E (these lengthen words);
- FB20, FB29 and FB4F;
- marks out of canonical order;
- RLM, FSI and PDI misplaced in the middle of a line;
- markers inside strings and comments;
- raw, multi-line and regex literals;
- numbers and adjacent operators;
- backticks;
- `#word`;
- a Latin+Hebrew word;
- maqaf compounds with a variant before the warned part.

Every warning was `exact=true` and every pairing succeeded.

**Can the pairing fail?** I tried to make fmt change the token structure by putting a marker between:
- two operator characters (`+`, `?`, `-`/`>`, `=`, dots);
- digits, or a digit and `.5`;
- two words, or inside a Latin word;
- `/` and `/`.

The lexer refuses every one with `markerInsideToken` (and U+200E with `forbiddenCharacter`) before
B→A runs. So fmt never sees such an input. I found no input that makes the pairing fail.

**F-3 (should-fix, choice 4):** the fallback is still silent by construction. If the counts or kinds
ever differ, or a position is not at or inside a paired token, the fmt-form position is returned with
no sign anywhere. Two things could cause that:
- a future change to fmt, `Orthography.normalize` or the lexer;
- a future warning that is placed between tokens.

Only the two inputs of the locked tests would catch it. The fix is cheap: an `assertionFailure` in
the `else` branches (debug and test builds), or a non-locked test that runs `InputPositions` over
every W06 Mode B fixture with markers stripped and requires a full pairing.

**N-3 (note):** positions are now input positions, but the message text still quotes the fmt
spelling. For example, the input `צאל־זאך` warns `… it stays as written in "צאָל־זאך"`. D-0070
item 4 concerns positions only, and docs §7 does not say which spelling the message quotes.

### Choice 1: the F5 wording

The wording is sound. Both lines start `gikh: to-english: warning: ` and name the path or
`libIndexStore`, as the check pins.

## 4. Docs

The docs/a-to-b.md changes match the code:
- §4.5 replaces the `@available` sentence and names `@_originallyDefinedIn`;
- §5.3 covers the empty `names:` (it lists `~`/`null`; see F-2);
- §6.4 and §8.3 cover the unusable store (§6.4 overstates "unreadable"; see F-1);
- §7 says positions are input positions;
- §11 item 4 is updated.

## 5. What I did not check

- A real compile of Mode C with availability (the implementer did not run one either).
- B→A or B→C of a hand-written Yiddish platform name (`#פאראן(מעק־אס 27, *)`). D-0070 leaves this
  undecided, and the implementer's §5 records it.
- `gis_load` partial reads, and a store that has units but no record for the file.
- Whether the T0104_ failures are exactly the "positive cases". I confirmed only that they are
  T0104_ tests in the two suites named above.
- The real lexicon. Every A→B/B→C probe used the small-points or compounds fixture tables.

## 6. Follow-ups for the orchestrator to record

1. F-1: make an unreadable store path (file, unreadable or invalid directory) give the one item-1 line,
   or narrow docs §6.4 and D-0070's wording.
2. F-2: narrow the empty `names:` to the empty plain scalar, or teach the writer and its message
   `~`/`null`. Fix the stale writer comment.
3. F-3: make a failed position pairing loud (debug assertion or a fixture-wide test).
4. N-2: add `@_spi_available` to task 0115.
5. N-1: CRLF project dictionaries cannot be appended to (writer, predates this fix).

## 7. Disk clean-up

I deleted these:
- the scratch clone's `.build` directory;
- the F5 work directory `…/reviewer-0091/f5`;
- then the whole scratch clone `…/reviewer-0091/src`.

The W06.9 check deletes its own temporary directory. What remains under `…/reviewer-0091/` (420 KB)
is the logs (`build.log`, `test.log`, `checks-w06.log`, `probe.out`) and the probe source
`ZZ_Review0091Probe.swift.keep`. No build directory remains.

VERDICT: ACCEPT WITH FOLLOW-UPS
