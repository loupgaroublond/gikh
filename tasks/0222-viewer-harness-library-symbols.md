+++
id = "0222"
title = "Select the viewer harness's library symbols and fix the String range subscript, so Harness/main.gikh builds in Yiddish"
status = "done"
waypoint = "W10"
kind = "feature"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T15:40:00Z
evidence = ["evidence/W10/0222-report.md", "evidence/W10/0222-review.md"]
closed_reason = "D-0174: the harness builds in Yiddish; its one failing case is task 0223"
+++

`gikh compile Examples/viewer/Sources/SyntaxHighlighter.gikh Examples/viewer/Sources/KeywordList.gikh Examples/viewer/Harness/main.gikh` gives 8 errors (docs/w10-test-plan.md §3.4). The harness is the app's own highlighter self-test; W09 promised it builds with `gikh compile` (W09 plan E3, Q15). No change of the viewer's original is needed.

Select in `bibliotek/selection.yaml`: `CommandLine.arguments`, `exit(_:)`, `String(contentsOfFile:encoding:)`, `String(format:_:)`, `FileManager.enumerator(at:includingPropertiesForKeys:)`, `FileManager.DirectoryEnumerator.allObjects`, `zip(_:_:)`, `Sequence.allSatisfy(_:)`, `Range.lowerBound`, `Range.upperBound`, and whatever the next compile shows. Fix the wrapper defect: `String`'s subscript by `Range<String.Index>` resolves to the wrapped `Int` subscript (`subscript 'אינדעקסירונג(_:)' requires the types '״שטריקל.״אינדעקס' and 'Int' be equivalent`). Missing words go to the translator as suggestions or candidates; never into `canonical.yaml`. Regenerate the library and commit as tasks 0158 and 0221 did.

Lane: the one library writer (the selection and the generator have one writer at a time), with the translator for words. Can run in parallel with 0224.

## Acceptance criteria

- W10.3's harness step passes: `Harness/main.gikh` builds with `gikh compile` and prints `ALL PASS` on `Keywords.txt` and the samples (`GIKH_EVIDENCE_OUT/W10/harness.txt`).
- W09.0, W07.1, W07.5 and every W09e check that passed still pass.
- Amended by the orchestrator (2026-12-16): the harness's one remaining failure, the case `#אויב` against
  the respelled keyword list, fails the English original the same way; it is fixed by an edit of the
  original in task 0223. For 0222 it suffices that the harness builds with 0 errors and that case is its
  only failure (`evidence/W10/0222-report.md` §6, §6a).
