# Task 0212: the build's last-letter check removed (implementation)

Workspace `.worktrees/rev-0206`, on parent `wqupzpss`. No test file touched.

## Removed

- `Sources/gikh/FormatCommands.swift` `requireBuildForm`: the `else if let word = try BuildForm.firstWordNotInFinalForm(source)` branch.
- `Sources/gikh/TranspileCommands.swift` (`to-hybrid`): the loop over `.gikh` inputs that called `firstWordNotInFinalForm`, and the line `if failed, missing.isEmpty { return 1 }` (dead once the loop was gone: `failed` was then set only by `missing`).
- `Sources/GikhCore/ModeBFormatter.swift` `BuildForm`: `WordNotInFinalForm`, `firstWordNotInFinalForm`, `errorLine(input:word:)`. `rg` finds no remaining use in `Sources/` or `Tests/` (outside fixture copies).
- Comment at `ModeBFormatter.swift` (joinedNames doc): "the build refuses" became "`fmt` would put right".
- Unchanged: `fmt`, `verify`, no-join logic, invisible-character refusal (`firstDifference`), `lexicon --check`.

## Docs

- `docs/fmt-and-verify.md`: build-form definition (no spelling style, D-0162), the §3 paragraph (build keeps `נעצ`/`נעץ` apart, `fmt` refuses to join), the "only used" bullet (`fmt` would put right), §7.1 rewritten to state the ruling.
- `docs/a-to-b.md`: "rewrite or refuse" became "`fmt` rewrites".
- `gikh-design_5.md` line 77 says only that `fmt` gives the final form: no change needed.

## Runs

- `swift build`, `swift build -Xswiftc -warnings-as-errors`: both complete, no warnings.
- `swift test --filter 'T0206|T0210|T0189'`: "Test run with 108 tests in 16 suites passed after 884.922 seconds", no failures.
- Whole `swift test`: see the end of this file.
- `gikh verify Examples`: "verified 47 files: no problems", exit 0. `gikh fmt Examples`: exit 0, `jj diff --stat Examples` empty. `gikh lexicon --check lexicon`: exit 0 (1043 entries, 1100 candidates, no conflicts).
- Mode C: `gikh to-hybrid Examples/<app>/Sources -o dir` for charts, cli, swiftdata, swiftui, viewer, compared with `diff -r` against the output of the tool built before the edit: identical for all five.
- `gikh transpile-for-build` accepts all 47 example `.gikh` files (no failure).
- B to A (`to-english`): all five apps byte-identical to `.mode-a/<app>/Sources`. A to B (`to-yiddish`): cli and swiftui byte-identical to `Examples/<app>/Sources`; charts, swiftdata, viewer differ at one line each (a hand-chosen name that the lexicon translation does not produce: `reading`, `Reading־סטאַטוס`, `open־אױסװאַל` stay English). The tool built before my change gives byte-identical output for those three, so the difference is not from this change (it is not new, and I did not investigate whether it is a known gap).

## Probes

1. Program (after `fmt` of a version with the placeholder `הוז`, then `הוז` typed as `נעצ`):
```
לאָז נעץ = 1
לאָז נעצ = 2
דרוקן(נעץ, נעצ)
```
`gikh compile two.gikh -o two` exit 0; `./two` prints `1 2`. `to-hybrid` exit 0, Mode C keeps two names:
```
let נעץ = 1
let נעצ = 2
print(נעץ, נעצ)
```
`gikh verify two.gikh` reports both uses of `נעצ` (exit 1), as it should.

2. Shapes (`transpile-for-build` exit 0, Mode C keeps the non-final spelling in each): function name `אבהצ`, label and parameter `אבגמ`, backticked `` `אבדנ` ``, interpolation `"v \(אבדנ)"`, and `#אבזכ(1)`. Mode C of the typed file equals Mode C of the final-form file except for those letters. Only `transpile-for-build` was run for this file, not `compile` (the `#` macro name is unknown).

## Not verified / notes

- No GUI checks. Scratch files were kept outside the workspace and the `scratch0212/` directory is removed.

## Whole `swift test`

Last result line: `✘ Test run with 1234 tests in 178 suites failed after 741.540 seconds with 76 issues.`
Exactly 21 tests fail, all in the suites `T0157_1`..`T0157_4` and `T0158_1`..`T0158_3` (red by design). No other suite fails.

## `python3 -I scripts/testlock.py verify`

Prints "lock: 39 problem(s)": 34 lines "file is not locked" (the T0189, T0206, T0210 active suites and support files) and exactly the five known lines "locked file changed without a manifest update": `Tests/Fixtures/W06/corpus/rewrites.gikh.expected`, `W02_0_LexiconLoading`, `W05_2_Markers`, `W06_1_Golden`, `W06_2_RoundTrip`. Nothing new.
