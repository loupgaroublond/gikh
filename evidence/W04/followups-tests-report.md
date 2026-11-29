# W04 follow-up tests (tasks 0072, 0073; D-0039 revised)

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/w04-followups. Only new files (jj st: three `A` lines). Nothing left under Tests/ or Spikes/ (.build, .swiftpm).

## Files
- Tests/GikhCoreTests/W04_7_RewriterKeywordUses.swift (reworked for the revised rule)
- scripts/checks/W04.7.sh (task 0072: gikh compile with relative -o/-I/-L; unchanged)
- scripts/checks/W04.8.sh (the W04_7_ suite with the count check; unchanged, still the clearer split: one thing per script)

## Counts
`swift test list | grep -c W04_7_` = 12 test functions. Full run: 287 tests (275 old + 12), 5 issues in 4 failing tests. `swift build --build-tests -Xswiftc -warnings-as-errors` clean; `swift test -Xswiftc -warnings-as-errors` runs fully; `bash -n` ok on both scripts.

## How the tests are built
Maps come from the real `BToC.transpile` on small Mode B sources (each line wrapped in RLM RLI ... PDI), with the fixture dictionaries plus two extra keyword rows (`copy`, `none`, plain Hebrew; the fixture lexicon has neither). Latin `[1].copy()` and `case none` are typed as written, as in the review's p17. File N has `copy` and `none` as `name` entries only, K has `copy` as a keyword only, B has both, X has neither. `theFilesHaveTheEntriesTheTestsAssume` checks the maps hold those entries, so a wrong fixture shows up there.

## Failing now (the missing behaviour, name entry only, must be left)
- aNameOnlyCopyIsLeft (`[1].copy()` reproducer)
- aNameOnlyNoneInsideALongerQuotedRunIsLeft (`'Optional<״ע>.none'` and `'none' and 'copy'`: 2 issues)
- aNameOnlyWordIsLeftButAnotherKeywordInTheSameMessageIsReplaced (`'copy' is not 'let'`: copy left, let replaced)
- aNameInOneFileDoesNotAffectTheOtherFile (two maps; file A line leaves copy; the file B line, with no copy entry, replaces it, which passes today)

## Passing now (regression guards for the other table rows)
keyword only (also inside a run `Optional<״ע>.copy`), both name and keyword, neither (`copy`, `Type`, `#if`), contextual `get` used as keyword, `#if`/`#endif` used, fallback and module unchanged (via the real `sourcemap` fixture), fallback entry wins over a name entry of the same text, and the map-assumption test.

## Scripts today
W04.7.sh: `…/main.gikh:1:13: error: no such module '״פרוב־יסוד'` then `gikh compile with relative -o, -I and -L exited with status 1 (see the log lines above)`. W04.8.sh: `the W04_7_ tests failed or crashed (swift test exit 1)` (fails today because 4 tests fail). Its count check and W04.7.sh's later steps (listing, TMPDIR) are untested against a fixed build.

## Conflicts with existing locked tests
None. Reasoning through every W04_5_ case against the revised rule: the rule only changes a run that is a keyword's English, that has a `name` entry with that text in the file's map and no `keyword` entry with it. The sourcemap fixture's name entries are Yiddish (`״ב`, `״בליק`, `״שורה`) and none is a keyword's English. So 'body' (fallback), '_פרוב' (module), 'struct' / 'import' / 'var' (keyword entries), and 'Type' / '#if' (neither entry, replaced) behave as before. The no-entry-on-the-line case 'struct' keeps its keyword entry. "another file", "fatal error", "no column" and "source echo" never reach renaming. The ambiguity test (two fallback Yiddish texts), the "map entries win over keyword table" test (module `in`), the several-maps test and rewrite(output:) are unaffected. The W04_5_ suite passes today and should after the fix.

## Assumptions
- A Latin name in Mode B (`copy`, `none`) produces a `name` entry with the same swiftText (the reviewer's p17; the file-assumption test checks it).
- `קאפירן` written in Mode B becomes a `keyword` entry `copy` for `לאז ב = קאפירן א` (checked by the same test).
- Diagnostics use Mode C line 9, past the entries, so columns stay unchanged.

## sha256
45c3382e24c5c97374fc466e9dd124d895a2b0b5e41f32ee00132d7686b0af6c  Tests/GikhCoreTests/W04_7_RewriterKeywordUses.swift
6c3309a405da8c95f58921d9a4cd9580bad40ceb76ea3d6e5a45f297341f79be  scripts/checks/W04.7.sh
b6d493fb34130af6a437b6887d9671ee0844a99b00e090a61e6d2598709b0909  scripts/checks/W04.8.sh

VERDICT: TESTS WRITTEN
